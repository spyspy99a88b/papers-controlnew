"""Method presets and aliases for proposed/baseline experiments."""

from __future__ import annotations

from copy import deepcopy


METHOD_PRESETS = {
    "debug_ideal": {
        "network": {
            "communication_mode": "ideal_continuous",
            "delay_compensation": "zoh",
            "p_loss": 0.0,
            "tau_max": 0.0,
        },
        "quantization": {"use_state_quantization": False, "use_input_quantization": False},
        "control": {"use_eso": False},
        "disturbance": {"scale": 0.0},
    },
    "baseline_quantized_etm_zoh": {
        "network": {"communication_mode": "event_triggered", "delay_compensation": "zoh"},
        "quantization": {"use_state_quantization": True},
        "control": {"use_eso": False},
    },
    "proposed": {
        "network": {"communication_mode": "event_triggered", "delay_compensation": "predictor"},
        "quantization": {"use_state_quantization": True},
        "control": {"use_eso": True},
    },
    "no_eso": {
        "network": {"communication_mode": "event_triggered", "delay_compensation": "predictor"},
        "quantization": {"use_state_quantization": True},
        "control": {"use_eso": False},
    },
    "periodic_comm": {
        "network": {"communication_mode": "periodic", "delay_compensation": "predictor"},
        "quantization": {"use_state_quantization": True},
        "control": {"use_eso": True},
    },
    "no_predictor": {
        "network": {"communication_mode": "event_triggered", "delay_compensation": "zoh"},
        "quantization": {"use_state_quantization": True},
        "control": {"use_eso": True},
    },
}

ALIASES = {
    "M0_debug_ideal": "debug_ideal",
    "M1_baseline_quantized_etm_zoh": "baseline_quantized_etm_zoh",
    "M2_proposed": "proposed",
    "M3_no_eso": "no_eso",
    "M4_periodic_comm": "periodic_comm",
    "M5_no_predictor": "no_predictor",
}

RUN_ALL_METHODS = [
    "baseline_quantized_etm_zoh",
    "proposed",
    "no_eso",
    "periodic_comm",
    "no_predictor",
]


def canonical_method(method: str) -> str:
    """Resolve method aliases."""
    method = ALIASES.get(method, method)
    if method not in METHOD_PRESETS:
        raise ValueError(f"Unknown method '{method}'. Available: {sorted(METHOD_PRESETS)}")
    return method


def deep_update(base: dict, patch: dict) -> dict:
    """Recursively update a dictionary."""
    out = deepcopy(base)
    for key, value in patch.items():
        if isinstance(value, dict) and isinstance(out.get(key), dict):
            out[key] = deep_update(out[key], value)
        else:
            out[key] = deepcopy(value)
    return out


def apply_method(base_config: dict, method: str) -> dict:
    """Return a config copy with the selected method preset applied."""
    method = canonical_method(method)
    cfg = deep_update(base_config, METHOD_PRESETS[method])
    cfg["method"] = method
    return cfg
