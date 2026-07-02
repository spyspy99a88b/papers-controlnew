"""Simplified ESO/DOB module for surge and yaw lumped disturbances."""

from __future__ import annotations

import numpy as np

from usv_sim.models.usv_3dof import USVParams


class SimpleESO:
    """Per-agent second-order ESO for surge and yaw channels."""

    def __init__(self, n_agents: int, cfg: dict, params: USVParams, enabled: bool):
        self.n_agents = int(n_agents)
        self.enabled = bool(enabled)
        self.params = params
        self.l1_u = float(cfg.get("l1_u", 8.0))
        self.l2_u = float(cfg.get("l2_u", 20.0))
        self.l1_r = float(cfg.get("l1_r", 8.0))
        self.l2_r = float(cfg.get("l2_r", 20.0))
        self.hat_u = np.zeros(self.n_agents)
        self.hat_d_u = np.zeros(self.n_agents)
        self.hat_r = np.zeros(self.n_agents)
        self.hat_d_r = np.zeros(self.n_agents)

    def initialize(self, states: np.ndarray) -> None:
        """Initialize velocity observer states from measured states."""
        self.hat_u[:] = states[:, 3]
        self.hat_r[:] = states[:, 5]

    def disturbance_estimate(self, idx: int) -> np.ndarray:
        """Return [hat_d_u, hat_d_r] for zero-based agent idx."""
        if not self.enabled:
            return np.zeros(2, dtype=float)
        return np.array([self.hat_d_u[idx], self.hat_d_r[idx]], dtype=float)

    def update(self, idx: int, state: np.ndarray, tau: np.ndarray, dt: float) -> None:
        """Euler update for one agent's ESO."""
        if not self.enabled:
            return
        _, _, _, u, v, r = np.asarray(state, dtype=float)
        tau_u, tau_r = np.asarray(tau, dtype=float)

        err_u = u - self.hat_u[idx]
        dot_hat_u = (
            (tau_u - self.params.d_u * u + self.params.m_v * v * r + self.hat_d_u[idx]) / self.params.m_u
            + self.l1_u * err_u
        )
        dot_hat_d_u = self.l2_u * err_u

        err_r = r - self.hat_r[idx]
        dot_hat_r = (
            (
                tau_r
                - self.params.d_r * r
                + (self.params.m_u - self.params.m_v) * u * v
                + self.hat_d_r[idx]
            )
            / self.params.m_r
            + self.l1_r * err_r
        )
        dot_hat_d_r = self.l2_r * err_r

        self.hat_u[idx] += dt * dot_hat_u
        self.hat_d_u[idx] += dt * dot_hat_d_u
        self.hat_r[idx] += dt * dot_hat_r
        self.hat_d_r[idx] += dt * dot_hat_d_r

    def estimates(self) -> np.ndarray:
        """Return all estimates as columns [hat_d_u, hat_d_r]."""
        if not self.enabled:
            return np.zeros((self.n_agents, 2), dtype=float)
        return np.column_stack([self.hat_d_u, self.hat_d_r])
