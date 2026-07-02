"""Lossy delayed network with timestamped receive buffers and prediction."""

from __future__ import annotations

from dataclasses import dataclass, field
from collections import defaultdict
import hashlib

import numpy as np

from usv_sim.utils.angles import wrap_to_pi


@dataclass
class Packet:
    """Network packet stored in delay queues and receive buffers."""

    packet_id: int
    sender_id: int
    receiver_id: int
    send_time: float
    arrival_time: float
    delay: float
    state_quantized: np.ndarray
    state_raw_at_send: np.ndarray | None = None
    is_lost: bool = False
    is_delivered: bool = False
    latest_buffer_update_time: float = np.nan
    used_by_controller_times: list[float] = field(default_factory=list)


class LossyDelayNetwork:
    """Directed packet network with bounded consecutive packet losses."""

    def __init__(self, edges: list[tuple[int, int]], cfg: dict, quantizer, rng: np.random.Generator):
        self.edges = list(edges)
        self.outgoing = defaultdict(list)
        self.incoming = defaultdict(list)
        for sender, receiver in self.edges:
            self.outgoing[sender].append(receiver)
            self.incoming[receiver].append(sender)

        self.p_loss = float(cfg.get("p_loss", 0.15))
        self.tau_max = float(cfg.get("tau_max", 0.3))
        self.max_consecutive_losses = int(cfg.get("max_consecutive_losses", 4))
        self.delay_compensation_age_cap = float(cfg.get("prediction_age_cap", 5.0))
        self.use_edge_deterministic_rng = bool(cfg.get("use_edge_deterministic_rng", False))
        self.trace_seed = int(cfg.get("trace_seed", 0))
        self.quantizer = quantizer
        self.rng = rng

        self.latest: dict[tuple[int, int], Packet] = {}
        self.delay_queues: dict[int, list[Packet]] = defaultdict(list)
        self.packet_id_counter = 0
        self.packet_log: list[Packet] = []
        self.consecutive_losses = defaultdict(int)
        self.total_generated = defaultdict(int)
        self.total_sent = defaultdict(int)
        self.total_received = defaultdict(int)
        self.total_lost = defaultdict(int)
        self.total_used = defaultdict(int)
        self.delay_history = defaultdict(list)
        self.send_time_history = defaultdict(list)
        self.arrival_time_history = defaultdict(list)
        self.packet_id_history = defaultdict(list)
        self.consecutive_loss_count_history = defaultdict(list)
        self.loss_history = []

    def _next_packet_id(self) -> int:
        """Return a unique packet id for this simulation run."""
        packet_id = self.packet_id_counter
        self.packet_id_counter += 1
        return packet_id

    def _edge_random(self, edge: tuple[int, int], generated_index: int, salt: str) -> float:
        """Deterministic edge-local pseudo-random sample in [0, 1)."""
        payload = f"{self.trace_seed}|{edge[0]}|{edge[1]}|{generated_index}|{salt}".encode("utf-8")
        digest = hashlib.blake2b(payload, digest_size=8).digest()
        value = int.from_bytes(digest, "little") / float(2**64)
        return min(max(value, 0.0), np.nextafter(1.0, 0.0))

    def _sample_success_delay(self, edge: tuple[int, int], generated_index: int, force_success: bool) -> tuple[bool, float]:
        """Sample packet success and delay."""
        if force_success:
            return True, 0.0
        bounded_success = self.consecutive_losses[edge] >= self.max_consecutive_losses
        if self.use_edge_deterministic_rng:
            success = bounded_success or (self._edge_random(edge, generated_index, "loss") >= self.p_loss)
            delay = self._edge_random(edge, generated_index, "delay") * self.tau_max if success else np.nan
        else:
            success = bounded_success or (self.rng.random() >= self.p_loss)
            delay = float(self.rng.uniform(0.0, self.tau_max)) if success else np.nan
        return bool(success), float(delay)

    def initialize_buffers(self, initial_states: dict[int, np.ndarray]) -> None:
        """Initialize every receiver buffer with a zero-delay quantized packet."""
        for sender, receiver in self.edges:
            q_state = self.quantizer.quantize_state(initial_states[sender])
            pkt = Packet(
                packet_id=self._next_packet_id(),
                sender_id=sender,
                receiver_id=receiver,
                send_time=0.0,
                arrival_time=0.0,
                delay=0.0,
                state_quantized=q_state,
                state_raw_at_send=initial_states[sender].copy(),
                is_lost=False,
                is_delivered=True,
                latest_buffer_update_time=0.0,
            )
            self.latest[(receiver, sender)] = pkt
            self.packet_log.append(pkt)

    def send(self, sender_id: int, state: np.ndarray, current_time: float, force_success: bool = False) -> None:
        """Send one packet from sender_id to all outgoing receivers."""
        for receiver_id in self.outgoing.get(sender_id, []):
            edge = (sender_id, receiver_id)
            generated_index = self.total_generated[edge]
            self.total_generated[edge] += 1
            self.total_sent[edge] += 1
            self.send_time_history[edge].append(float(current_time))

            success, delay = self._sample_success_delay(edge, generated_index, force_success)
            packet_id = self._next_packet_id()
            q_state = self.quantizer.quantize_state(state)
            self.packet_id_history[edge].append(packet_id)

            if success:
                self.consecutive_losses[edge] = 0
                pkt = Packet(
                    packet_id=packet_id,
                    sender_id=sender_id,
                    receiver_id=receiver_id,
                    send_time=float(current_time),
                    arrival_time=float(current_time + delay),
                    delay=float(delay),
                    state_quantized=q_state,
                    state_raw_at_send=np.asarray(state, dtype=float).copy(),
                    is_lost=False,
                    is_delivered=False,
                )
                self.delay_queues[receiver_id].append(pkt)
                self.packet_log.append(pkt)
                self.delay_history[edge].append(delay)
                self.arrival_time_history[edge].append(float(current_time + delay))
                self.loss_history.append((float(current_time), sender_id, receiver_id, 0))
            else:
                self.consecutive_losses[edge] += 1
                self.total_lost[edge] += 1
                pkt = Packet(
                    packet_id=packet_id,
                    sender_id=sender_id,
                    receiver_id=receiver_id,
                    send_time=float(current_time),
                    arrival_time=np.nan,
                    delay=np.nan,
                    state_quantized=q_state,
                    state_raw_at_send=np.asarray(state, dtype=float).copy(),
                    is_lost=True,
                    is_delivered=False,
                )
                self.packet_log.append(pkt)
                self.loss_history.append((float(current_time), sender_id, receiver_id, 1))
            self.consecutive_loss_count_history[edge].append(int(self.consecutive_losses[edge]))

    def deliver(self, current_time: float) -> None:
        """Move arrived packets from delay queues into latest receive buffers."""
        for receiver_id, queue in list(self.delay_queues.items()):
            pending = []
            for pkt in queue:
                if pkt.arrival_time <= current_time + 1e-12:
                    pkt.is_delivered = True
                    pkt.latest_buffer_update_time = float(current_time)
                    self.latest[(receiver_id, pkt.sender_id)] = pkt
                    self.total_received[(pkt.sender_id, receiver_id)] += 1
                else:
                    pending.append(pkt)
            self.delay_queues[receiver_id] = pending

    def get_neighbor_state(
        self,
        receiver_id: int,
        sender_id: int,
        current_time: float,
        mode: str = "zoh",
        record_use: bool = True,
        age_cap: float | None = None,
    ) -> np.ndarray:
        """Return stale ZOH or timestamp-predicted state for receiver_id."""
        key = (receiver_id, sender_id)
        if key not in self.latest:
            raise KeyError(f"No packet available for receiver {receiver_id} from sender {sender_id}.")
        pkt = self.latest[key]
        if record_use:
            pkt.used_by_controller_times.append(float(current_time))
            self.total_used[(sender_id, receiver_id)] += 1
        state = pkt.state_quantized.copy()
        if mode == "zoh":
            return state
        if mode not in {"predictor", "predictor_capped"}:
            raise ValueError(f"Unknown delay compensation mode: {mode}")

        x, y, psi, u, v, r = state
        delta_t = max(0.0, float(current_time - pkt.send_time))
        if mode == "predictor_capped":
            cap = self.delay_compensation_age_cap if age_cap is None else float(age_cap)
            delta_t = min(delta_t, cap)
        x_pred = x + (u * np.cos(psi) - v * np.sin(psi)) * delta_t
        y_pred = y + (u * np.sin(psi) + v * np.cos(psi)) * delta_t
        psi_pred = wrap_to_pi(psi + r * delta_t)
        return np.array([x_pred, y_pred, psi_pred, u, v, r], dtype=float)

    def buffer_age_array(self, current_time: float) -> np.ndarray:
        """Return buffer age for each edge in self.edges."""
        ages = np.full(len(self.edges), np.nan, dtype=float)
        for idx, (sender, receiver) in enumerate(self.edges):
            pkt = self.latest.get((receiver, sender))
            if pkt is not None:
                ages[idx] = max(0.0, float(current_time - pkt.send_time))
        return ages

    def packet_statistics(self) -> dict:
        """Return aggregate edge-level packet statistics."""
        sent = int(sum(self.total_sent.values()))
        received = int(sum(self.total_received.values()))
        lost = int(sum(self.total_lost.values()))
        delays = [delay for values in self.delay_history.values() for delay in values]
        return {
            "total_sent": sent,
            "total_received": received,
            "total_lost": lost,
            "empirical_loss_rate": float(lost / sent) if sent else 0.0,
            "average_delay": float(np.mean(delays)) if delays else 0.0,
            "max_delay": float(np.max(delays)) if delays else 0.0,
        }

    def edge_counts(self) -> dict[str, int]:
        """Return sent-packet counts keyed as 'sender->receiver'."""
        return {f"{s}->{r}": int(self.total_sent[(s, r)]) for s, r in self.edges}

    def delay_array(self) -> np.ndarray:
        """Return delay samples as rows [sender, receiver, delay]."""
        rows = []
        for (sender, receiver), delays in self.delay_history.items():
            rows.extend((sender, receiver, delay) for delay in delays)
        return np.asarray(rows, dtype=float) if rows else np.zeros((0, 3), dtype=float)

    def loss_array(self) -> np.ndarray:
        """Return loss samples as rows [time, sender, receiver, lost_flag]."""
        return np.asarray(self.loss_history, dtype=float) if self.loss_history else np.zeros((0, 4), dtype=float)

    def network_log_arrays(self, buffer_age_time: np.ndarray, buffer_age_values: np.ndarray) -> dict[str, np.ndarray]:
        """Return arrays suitable for saving to network_log.npz."""
        n_packets = len(self.packet_log)
        state_q = np.full((n_packets, 6), np.nan, dtype=float)
        state_raw = np.full((n_packets, 6), np.nan, dtype=float)
        used_counts = np.zeros(n_packets, dtype=int)
        latest_buffer_update_time = np.full(n_packets, np.nan, dtype=float)
        for idx, pkt in enumerate(self.packet_log):
            state_q[idx] = pkt.state_quantized
            if pkt.state_raw_at_send is not None:
                state_raw[idx] = pkt.state_raw_at_send
            used_counts[idx] = len(pkt.used_by_controller_times)
            latest_buffer_update_time[idx] = pkt.latest_buffer_update_time

        edge_senders = np.asarray([edge[0] for edge in self.edges], dtype=int)
        edge_receivers = np.asarray([edge[1] for edge in self.edges], dtype=int)
        edge_totals = {
            "edge_total_generated": np.asarray([self.total_generated[edge] for edge in self.edges], dtype=int),
            "edge_total_sent": np.asarray([self.total_sent[edge] for edge in self.edges], dtype=int),
            "edge_total_lost": np.asarray([self.total_lost[edge] for edge in self.edges], dtype=int),
            "edge_total_delivered": np.asarray([self.total_received[edge] for edge in self.edges], dtype=int),
            "edge_total_used": np.asarray([self.total_used[edge] for edge in self.edges], dtype=int),
        }
        return {
            "edge_senders": edge_senders,
            "edge_receivers": edge_receivers,
            "packet_ids": np.asarray([pkt.packet_id for pkt in self.packet_log], dtype=int),
            "packet_sender": np.asarray([pkt.sender_id for pkt in self.packet_log], dtype=int),
            "packet_receiver": np.asarray([pkt.receiver_id for pkt in self.packet_log], dtype=int),
            "packet_send_time": np.asarray([pkt.send_time for pkt in self.packet_log], dtype=float),
            "packet_arrival_time": np.asarray([pkt.arrival_time for pkt in self.packet_log], dtype=float),
            "packet_delay": np.asarray([pkt.delay for pkt in self.packet_log], dtype=float),
            "packet_is_lost": np.asarray([pkt.is_lost for pkt in self.packet_log], dtype=bool),
            "packet_is_delivered": np.asarray([pkt.is_delivered for pkt in self.packet_log], dtype=bool),
            "packet_state_quantized": state_q,
            "packet_state_raw_at_send": state_raw,
            "packet_used_count": used_counts,
            "packet_latest_buffer_update_time": latest_buffer_update_time,
            "buffer_age_time": np.asarray(buffer_age_time, dtype=float),
            "buffer_age_values": np.asarray(buffer_age_values, dtype=float),
            **edge_totals,
        }
