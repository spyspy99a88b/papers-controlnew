"""Virtual leader trajectories for formation tracking scenarios."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from usv_sim.utils.angles import wrap_to_pi


@dataclass
class LeaderState:
    """Container for leader state and velocity signals."""

    eta: np.ndarray
    state6: np.ndarray
    inertial_velocity: np.ndarray


def leader_state(t: float, trajectory: str = "s_curve") -> LeaderState:
    """Return eta0, a packet-compatible state vector, and inertial velocity."""
    if trajectory == "s_curve":
        x = 0.25 * t
        y = 10.0 * np.sin(0.02 * t)
        dx = 0.25
        dy = 0.2 * np.cos(0.02 * t)
        ddx = 0.0
        ddy = -0.004 * np.sin(0.02 * t)
    elif trajectory == "circle":
        x = 40.0 * np.sin(0.015 * t)
        y = 40.0 * np.cos(0.015 * t)
        dx = 0.6 * np.cos(0.015 * t)
        dy = -0.6 * np.sin(0.015 * t)
        ddx = -0.009 * np.sin(0.015 * t)
        ddy = -0.009 * np.cos(0.015 * t)
    else:
        raise ValueError(f"Unknown leader trajectory: {trajectory}")

    psi = float(np.arctan2(dy, dx))
    speed_sq = dx * dx + dy * dy
    yaw_rate = 0.0 if speed_sq < 1e-12 else (dx * ddy - dy * ddx) / speed_sq
    surge = float(np.sqrt(speed_sq))
    eta = np.array([x, y, psi], dtype=float)
    state6 = np.array([x, y, psi, surge, 0.0, yaw_rate], dtype=float)
    state6[2] = wrap_to_pi(state6[2])
    return LeaderState(eta=eta, state6=state6, inertial_velocity=np.array([dx, dy], dtype=float))
