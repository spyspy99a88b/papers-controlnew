"""Angle utilities used across the USV simulation package."""

from __future__ import annotations

import numpy as np


def wrap_to_pi(angle):
    """Wrap an angle or angle array to the interval [-pi, pi)."""
    return (np.asarray(angle) + np.pi) % (2.0 * np.pi) - np.pi


def rot2(psi: float) -> np.ndarray:
    """Return the 2-D rotation matrix R(psi)."""
    c = float(np.cos(psi))
    s = float(np.sin(psi))
    return np.array([[c, -s], [s, c]], dtype=float)
