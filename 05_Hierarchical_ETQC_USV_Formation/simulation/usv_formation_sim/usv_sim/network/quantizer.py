"""Uniform quantizers for networked USV states and optional inputs."""

from __future__ import annotations

import numpy as np

from usv_sim.utils.angles import wrap_to_pi


class UniformQuantizer:
    """Component-wise uniform quantizer."""

    def __init__(self, cfg: dict):
        self.use_state_quantization = bool(cfg.get("use_state_quantization", True))
        self.use_input_quantization = bool(cfg.get("use_input_quantization", False))
        self.state_steps = np.array(
            [
                cfg.get("delta_x", 0.05),
                cfg.get("delta_y", 0.05),
                cfg.get("delta_psi", 0.01),
                cfg.get("delta_u", 0.02),
                cfg.get("delta_v", 0.02),
                cfg.get("delta_r", 0.005),
            ],
            dtype=float,
        )
        self.input_steps = np.array([cfg.get("delta_tau_u", 0.5), cfg.get("delta_tau_r", 0.1)], dtype=float)

    @staticmethod
    def quantize(x: np.ndarray, steps: np.ndarray) -> np.ndarray:
        """Apply q(x)=Delta*round(x/Delta) component-wise."""
        return steps * np.round(np.asarray(x, dtype=float) / steps)

    def quantize_state(self, state: np.ndarray) -> np.ndarray:
        """Quantize [x, y, psi, u, v, r]."""
        state = np.asarray(state, dtype=float).copy()
        if self.use_state_quantization:
            state = self.quantize(state, self.state_steps)
        state[2] = wrap_to_pi(state[2])
        return state

    def quantize_control(self, tau: np.ndarray) -> np.ndarray:
        """Optionally quantize [tau_u, tau_r]."""
        tau = np.asarray(tau, dtype=float).copy()
        if self.use_input_quantization:
            tau = self.quantize(tau, self.input_steps)
        return tau
