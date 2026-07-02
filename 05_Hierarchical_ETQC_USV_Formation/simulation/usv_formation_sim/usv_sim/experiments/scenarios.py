"""Simulation scenarios and experiment execution."""

from __future__ import annotations

from copy import deepcopy
from pathlib import Path

import numpy as np

from usv_sim.control.controller import FormationController
from usv_sim.control.eso import SimpleESO
from usv_sim.control.formation_error import (
    compute_formation_error,
    default_offsets,
    default_topology,
    desired_positions,
)
from usv_sim.experiments.baselines import apply_method
from usv_sim.models.leader import leader_state
from usv_sim.models.usv_3dof import USVParams, disturbance_vector, rk4_step
from usv_sim.network.event_trigger import PeriodicEventTrigger
from usv_sim.network.lossy_delay_network import LossyDelayNetwork
from usv_sim.network.quantizer import UniformQuantizer
from usv_sim.utils.angles import wrap_to_pi
from usv_sim.utils.logger import ensure_dir, save_metrics, save_yaml
from usv_sim.utils.metrics import compute_metrics
from usv_sim.utils.plotting import plot_all


def initial_follower_states() -> np.ndarray:
    """Return initial states for the four follower USVs."""
    deg = np.pi / 180.0
    return np.array(
        [
            [0.0, -12.0, 20.0 * deg, 0.2, 0.0, 0.0],
            [-18.0, 16.0, -25.0 * deg, 0.2, 0.0, 0.0],
            [-12.0, -18.0, 35.0 * deg, 0.2, 0.0, 0.0],
            [-30.0, 8.0, -15.0 * deg, 0.2, 0.0, 0.0],
        ],
        dtype=float,
    )


def make_node_state_map(leader_packet_state: np.ndarray, follower_states: np.ndarray) -> dict[int, np.ndarray]:
    """Return node-id to packet state mapping."""
    states = {0: leader_packet_state.copy()}
    for idx in range(follower_states.shape[0]):
        states[idx + 1] = follower_states[idx].copy()
    return states


def true_sender_state(sender_id: int, leader_packet_state: np.ndarray, follower_states: np.ndarray) -> np.ndarray:
    """Return true packet-compatible sender state for offline diagnostics."""
    if sender_id == 0:
        return leader_packet_state.copy()
    return follower_states[sender_id - 1].copy()


def run_simulation(config: dict) -> dict:
    """Run one method/configuration and return raw simulation arrays."""
    cfg = deepcopy(config)
    sim_cfg = cfg["simulation"]
    net_cfg = cfg["network"]
    T = float(sim_cfg["T"])
    dt = float(sim_cfg["dt"])
    h = float(sim_cfg["h"])
    seed = int(sim_cfg.get("seed", 20260702))
    rng = np.random.default_rng(seed)

    n_agents = 4
    n_steps = int(round(T / dt))
    check_interval = max(1, int(round(h / dt)))
    times = np.linspace(0.0, n_steps * dt, n_steps + 1)
    n_event_checks = n_steps // check_interval + 1

    offsets = default_offsets()
    A, b, edges = default_topology()
    params = USVParams.from_config(cfg["usv"])
    quantizer = UniformQuantizer(cfg["quantization"])
    network = LossyDelayNetwork(edges, net_cfg, quantizer, rng)
    trigger = PeriodicEventTrigger(
        node_ids=[0, 1, 2, 3, 4],
        sigma=float(cfg["event_trigger"]["sigma"]),
        epsilon=float(cfg["event_trigger"]["epsilon"]),
        mode=net_cfg["communication_mode"],
    )
    controller = FormationController(cfg["control"], params)
    eso = SimpleESO(n_agents, cfg["eso"], params, enabled=bool(cfg["control"].get("use_eso", False)))

    states = np.zeros((n_steps + 1, n_agents, 6), dtype=float)
    leader_states = np.zeros((n_steps + 1, 6), dtype=float)
    leader_vel = np.zeros((n_steps + 1, 2), dtype=float)
    controls = np.zeros((n_steps, n_agents, 2), dtype=float)
    formation_errors = np.zeros((n_steps, n_agents, 2), dtype=float)
    desired_pos_log = np.zeros((n_steps + 1, n_agents, 2), dtype=float)
    heading_errors = np.zeros((n_steps, n_agents), dtype=float)
    psi_d_log = np.zeros((n_steps, n_agents), dtype=float)
    disturbances = np.zeros((n_steps, n_agents, 3), dtype=float)
    d_hat_log = np.zeros((n_steps, n_agents, 2), dtype=float)
    n_edges = len(edges)
    buffer_age_log = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_zoh_pos = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_pred_pos = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_zoh_heading = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_pred_heading = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_zoh_vel = np.full((n_steps, n_edges), np.nan, dtype=float)
    diag_pred_vel = np.full((n_steps, n_edges), np.nan, dtype=float)

    states[0] = initial_follower_states()
    l0 = leader_state(0.0, cfg["leader"]["trajectory"])
    leader_states[0] = l0.state6
    leader_vel[0] = l0.inertial_velocity
    desired_pos_log[0] = desired_positions(l0.eta, offsets)
    eso.initialize(states[0])
    network.initialize_buffers(make_node_state_map(l0.state6, states[0]))

    mode = net_cfg["communication_mode"]
    delay_mode = net_cfg["delay_compensation"]
    disturbance_scale = float(cfg.get("disturbance", {}).get("scale", 1.0))

    for k in range(n_steps):
        t = times[k]
        lstate = leader_state(t, cfg["leader"]["trajectory"])
        leader_states[k] = lstate.state6
        leader_vel[k] = lstate.inertial_velocity
        desired_pos_log[k] = desired_positions(lstate.eta, offsets)

        if k % check_interval == 0:
            node_states = make_node_state_map(lstate.state6, states[k])
            for node_id, node_state in node_states.items():
                force = k == 0
                if trigger.check(node_id, node_state, t, force=force):
                    network.send(node_id, node_state, t, force_success=force)

        network.deliver(t)
        buffer_age_log[k] = network.buffer_age_array(t)

        for edge_idx, (sender_id, receiver_id) in enumerate(edges):
            sender_true = true_sender_state(sender_id, lstate.state6, states[k])
            try:
                zoh_state = network.get_neighbor_state(receiver_id, sender_id, t, "zoh", record_use=False)
                pred_state = network.get_neighbor_state(receiver_id, sender_id, t, "predictor", record_use=False)
            except KeyError:
                continue
            diag_zoh_pos[k, edge_idx] = np.linalg.norm(sender_true[:2] - zoh_state[:2])
            diag_pred_pos[k, edge_idx] = np.linalg.norm(sender_true[:2] - pred_state[:2])
            diag_zoh_heading[k, edge_idx] = abs(float(wrap_to_pi(sender_true[2] - zoh_state[2])))
            diag_pred_heading[k, edge_idx] = abs(float(wrap_to_pi(sender_true[2] - pred_state[2])))
            diag_zoh_vel[k, edge_idx] = np.linalg.norm(sender_true[3:6] - zoh_state[3:6])
            diag_pred_vel[k, edge_idx] = np.linalg.norm(sender_true[3:6] - pred_state[3:6])

        for agent_idx in range(n_agents):
            agent_id = agent_idx + 1
            own_state = states[k, agent_idx]
            own_pos = own_state[:2]

            used_neighbors: dict[int, np.ndarray] = {}
            for sender_id in network.incoming.get(agent_id, []):
                if sender_id == 0:
                    continue
                if mode == "ideal_continuous":
                    used_neighbors[sender_id] = states[k, sender_id - 1]
                else:
                    used_neighbors[sender_id] = network.get_neighbor_state(agent_id, sender_id, t, delay_mode)

            if b[agent_idx] > 0.0:
                if mode == "ideal_continuous":
                    used_leader = lstate.state6
                else:
                    used_leader = network.get_neighbor_state(agent_id, 0, t, delay_mode)
                psi_ref = float(used_leader[2])
            else:
                used_leader = None
                psi_ref = float(lstate.eta[2])

            e_p = compute_formation_error(
                agent_id,
                own_pos,
                used_neighbors,
                used_leader,
                psi_ref,
                offsets,
                A,
                b,
            )
            formation_errors[k, agent_idx] = e_p

            d_hat = eso.disturbance_estimate(agent_idx)
            out = controller.compute(own_state, e_p, lstate.inertial_velocity, d_hat)
            tau = quantizer.quantize_control(out.tau)
            controls[k, agent_idx] = tau
            heading_errors[k, agent_idx] = out.heading_error
            psi_d_log[k, agent_idx] = out.psi_d
            d_hat_log[k, agent_idx] = d_hat

            dist = disturbance_vector(t, agent_id, disturbance_scale)
            disturbances[k, agent_idx] = dist
            states[k + 1, agent_idx] = rk4_step(own_state, tau, dist, dt, params)
            eso.update(agent_idx, own_state, tau, dt)

        if not np.all(np.isfinite(states[k + 1])):
            raise FloatingPointError(f"NaN/Inf detected at t={t:.3f}s")

    lfinal = leader_state(times[-1], cfg["leader"]["trajectory"])
    leader_states[-1] = lfinal.state6
    leader_vel[-1] = lfinal.inertial_velocity
    desired_pos_log[-1] = desired_positions(lfinal.eta, offsets)

    event_times = {str(k): v for k, v in trigger.event_times.items()}
    result = {
        "t": times,
        "states": states,
        "leader_states": leader_states,
        "leader_vel": leader_vel,
        "desired_positions": desired_pos_log,
        "offsets": offsets,
        "controls": controls,
        "formation_errors": formation_errors,
        "heading_errors": heading_errors,
        "psi_d": psi_d_log,
        "disturbances": disturbances,
        "d_hat": d_hat_log,
        "event_times": event_times,
        "node_event_counts": trigger.counts(),
        "edge_sent_counts": network.edge_counts(),
        "n_event_checks": n_event_checks,
        "packet_stats": network.packet_statistics(),
        "delay_history": network.delay_array(),
        "loss_history": network.loss_array(),
        "network_log": network.network_log_arrays(times[:-1], buffer_age_log),
        "prediction_diagnostic": {
            "edge_senders": np.asarray([edge[0] for edge in edges], dtype=int),
            "edge_receivers": np.asarray([edge[1] for edge in edges], dtype=int),
            "time": times[:-1],
            "err_zoh_pos": diag_zoh_pos,
            "err_pred_pos": diag_pred_pos,
            "err_zoh_heading": diag_zoh_heading,
            "err_pred_heading": diag_pred_heading,
            "err_zoh_vel": diag_zoh_vel,
            "err_pred_vel": diag_pred_vel,
        },
        "config": cfg,
    }
    return result


def save_result_arrays(result: dict, output_dir: Path) -> None:
    """Save raw simulation outputs to states.npz and events.npz."""
    np.savez_compressed(
        output_dir / "states.npz",
        t=result["t"],
        states=result["states"],
        leader_states=result["leader_states"],
        leader_vel=result["leader_vel"],
        desired_positions=result["desired_positions"],
        controls=result["controls"],
        formation_errors=result["formation_errors"],
        heading_errors=result["heading_errors"],
        psi_d=result["psi_d"],
        disturbances=result["disturbances"],
        d_hat=result["d_hat"],
    )
    np.savez_compressed(
        output_dir / "events.npz",
        delay_history=result["delay_history"],
        loss_history=result["loss_history"],
        node_event_counts=np.array(list(result["node_event_counts"].items()), dtype=object),
        edge_sent_counts=np.array(list(result["edge_sent_counts"].items()), dtype=object),
    )
    np.savez_compressed(output_dir / "network_log.npz", **result["network_log"])
    np.savez_compressed(output_dir / "prediction_diagnostic.npz", **result["prediction_diagnostic"])


def run_experiment(
    base_config: dict,
    method: str,
    project_root: str | Path,
    experiment_name: str | None = None,
    make_plots: bool = True,
) -> tuple[dict, dict, Path]:
    """Apply a method preset, run the simulation, and save outputs."""
    cfg = apply_method(base_config, method)
    name = experiment_name or f"{cfg.get('experiment_name', 'experiment')}_{cfg['method']}"
    output_dir = ensure_dir(Path(project_root) / "results" / name)
    result = run_simulation(cfg)
    metrics = compute_metrics(result, cfg)
    save_yaml(cfg, output_dir / "config.yaml")
    save_metrics(metrics, output_dir)
    save_result_arrays(result, output_dir)
    if make_plots:
        plot_all(result, metrics, cfg, output_dir)
    return result, metrics, output_dir
