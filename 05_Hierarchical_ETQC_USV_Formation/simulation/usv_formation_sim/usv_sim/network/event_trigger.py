"""Periodic event-triggered communication mechanism."""

from __future__ import annotations

import numpy as np


class PeriodicEventTrigger:
    """Check event-triggered transmissions only at t=k h."""

    def __init__(self, node_ids: list[int], sigma: float, epsilon: float, mode: str):
        self.node_ids = list(node_ids)
        self.sigma = float(sigma)
        self.epsilon = float(epsilon)
        self.mode = mode
        self.last_sent = {node_id: None for node_id in self.node_ids}
        self.event_times = {node_id: [] for node_id in self.node_ids}

    def check(self, node_id: int, state: np.ndarray, t: float, force: bool = False) -> bool:
        """Return True if node_id should transmit at the current checking instant."""
        state = np.asarray(state, dtype=float)
        if self.mode == "ideal_continuous":
            return False
        if force or self.last_sent[node_id] is None:
            triggered = True
        elif self.mode == "periodic":
            triggered = True
        elif self.mode == "event_triggered":
            diff = state - self.last_sent[node_id]
            lhs = float(diff @ diff)
            rhs = self.sigma * float(state @ state) + self.epsilon
            triggered = lhs >= rhs
        else:
            raise ValueError(f"Unknown communication mode: {self.mode}")

        if triggered:
            self.last_sent[node_id] = state.copy()
            self.event_times[node_id].append(float(t))
        return triggered

    def counts(self) -> dict[int, int]:
        """Return node-level event counts."""
        return {node_id: len(times) for node_id, times in self.event_times.items()}
