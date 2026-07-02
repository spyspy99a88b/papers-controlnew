"""Three-degree-of-freedom underactuated USV model."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from usv_sim.utils.angles import wrap_to_pi


@dataclass(frozen=True)
class USVParams:
    """Physical and actuator parameters for the horizontal-plane USV model."""

    m_u: float = 25.8
    m_v: float = 33.8
    m_r: float = 2.76
    d_u: float = 12.0
    d_v: float = 17.0
    d_r: float = 0.5
    tau_u_limit: float = 80.0
    tau_r_limit: float = 30.0

    @classmethod
    def from_config(cls, cfg: dict) -> "USVParams":
        """Build parameters from a configuration mapping."""
        return cls(**{k: float(v) for k, v in cfg.items()})


def saturate_tau(tau: np.ndarray, params: USVParams) -> np.ndarray:
    """Saturate surge force and yaw moment."""
    tau = np.asarray(tau, dtype=float).copy()
    tau[0] = np.clip(tau[0], -params.tau_u_limit, params.tau_u_limit)
    tau[1] = np.clip(tau[1], -params.tau_r_limit, params.tau_r_limit)
    return tau


def disturbance_vector(t: float, agent_index: int, scale: float) -> np.ndarray:
    """Bounded deterministic disturbance for one follower, using 1-based index."""
    i = float(agent_index)
    return scale * np.array(
        [
            1.2 * np.sin(0.04 * t + i) + 0.4 * np.cos(0.15 * t),
            0.8 * np.cos(0.03 * t + i) + 0.3 * np.sin(0.12 * t),
            0.3 * np.sin(0.06 * t + i) + 0.1 * np.cos(0.20 * t),
        ],
        dtype=float,
    )


def usv_derivative(state: np.ndarray, tau: np.ndarray, disturbance: np.ndarray, params: USVParams) -> np.ndarray:
    """Compute the 3-DOF USV state derivative."""
    x, y, psi, u, v, r = np.asarray(state, dtype=float)
    tau_u, tau_r = saturate_tau(tau, params)
    d_wu, d_wv, d_wr = disturbance

    dx = u * np.cos(psi) - v * np.sin(psi)
    dy = u * np.sin(psi) + v * np.cos(psi)
    dpsi = r

    du = (tau_u - params.d_u * u + params.m_v * v * r + d_wu) / params.m_u
    dv = (-params.d_v * v - params.m_u * u * r + d_wv) / params.m_v
    dr = (tau_r - params.d_r * r + (params.m_u - params.m_v) * u * v + d_wr) / params.m_r
    return np.array([dx, dy, dpsi, du, dv, dr], dtype=float)


def rk4_step(state: np.ndarray, tau: np.ndarray, disturbance: np.ndarray, dt: float, params: USVParams) -> np.ndarray:
    """Advance one USV state by one RK4 step."""
    k1 = usv_derivative(state, tau, disturbance, params)
    k2 = usv_derivative(state + 0.5 * dt * k1, tau, disturbance, params)
    k3 = usv_derivative(state + 0.5 * dt * k2, tau, disturbance, params)
    k4 = usv_derivative(state + dt * k3, tau, disturbance, params)
    nxt = state + (dt / 6.0) * (k1 + 2.0 * k2 + 2.0 * k3 + k4)
    nxt[2] = wrap_to_pi(nxt[2])
    if not np.all(np.isfinite(nxt)):
        raise FloatingPointError("USV integration produced NaN or Inf.")
    return nxt
