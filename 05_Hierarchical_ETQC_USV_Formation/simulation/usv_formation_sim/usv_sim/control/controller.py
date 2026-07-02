"""Engineering baseline formation controller.

This module deliberately implements a simple, replaceable controller:
distributed formation error -> desired inertial velocity -> desired heading
and surge -> saturated surge/yaw inputs.

TODO: replace this baseline with the manuscript's rigorous hierarchical
event-triggered robust backstepping / dynamic-surface controller when the
final theory is fixed.
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from usv_sim.models.usv_3dof import USVParams, saturate_tau
from usv_sim.utils.angles import wrap_to_pi


@dataclass
class ControlOutput:
    """Controller output and diagnostics for one USV."""

    tau: np.ndarray
    psi_d: float
    u_d: float
    r_d: float
    heading_error: float
    v_ref: np.ndarray


class FormationController:
    """Saturated surge-yaw controller for the baseline simulation platform."""

    def __init__(self, cfg: dict, params: USVParams):
        self.k_p = float(cfg.get("k_p", 0.55))
        self.k_u = float(cfg.get("k_u", 1.5))
        self.k_psi = float(cfg.get("k_psi", 1.5))
        self.k_r = float(cfg.get("k_r", 1.2))
        self.k_psi2 = float(cfg.get("k_psi2", 0.8))
        self.u_min = float(cfg.get("u_min", 0.05))
        self.u_max = float(cfg.get("u_max", 2.0))
        self.params = params

    def compute(
        self,
        state: np.ndarray,
        e_p: np.ndarray,
        leader_inertial_velocity: np.ndarray,
        d_hat: np.ndarray,
    ) -> ControlOutput:
        """Compute saturated [tau_u, tau_r] for one follower."""
        _, _, psi, u, v, r = np.asarray(state, dtype=float)
        d_hat_u, d_hat_r = np.asarray(d_hat, dtype=float)

        v_ref = np.asarray(leader_inertial_velocity, dtype=float) - self.k_p * np.asarray(e_p, dtype=float)
        speed = float(np.linalg.norm(v_ref))
        if speed < 1e-9:
            psi_d = float(psi)
            u_d = self.u_min
        else:
            psi_d = float(np.arctan2(v_ref[1], v_ref[0]))
            u_d = float(np.clip(speed, self.u_min, self.u_max))

        e_psi = float(wrap_to_pi(psi - psi_d))
        r_d = -self.k_psi * e_psi

        tau_u = self.params.d_u * u + self.params.m_u * self.k_u * (u_d - u) - d_hat_u
        tau_r = (
            self.params.d_r * r
            + self.params.m_r * (self.k_r * (r_d - r) - self.k_psi2 * e_psi)
            - d_hat_r
        )
        tau = saturate_tau(np.array([tau_u, tau_r], dtype=float), self.params)
        return ControlOutput(tau=tau, psi_d=psi_d, u_d=u_d, r_d=r_d, heading_error=e_psi, v_ref=v_ref)
