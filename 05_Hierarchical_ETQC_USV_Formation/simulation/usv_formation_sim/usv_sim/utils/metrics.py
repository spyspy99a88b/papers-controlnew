"""Metrics for USV formation-control experiments."""

from __future__ import annotations

import numpy as np


def _nanmean(values: np.ndarray) -> float:
    """NaN-safe mean that returns NaN for empty/all-NaN arrays."""
    values = np.asarray(values, dtype=float)
    if values.size == 0 or np.all(np.isnan(values)):
        return float("nan")
    return float(np.nanmean(values))


def _nanpercentile(values: np.ndarray, q: float) -> float:
    """NaN-safe percentile that returns NaN for empty/all-NaN arrays."""
    values = np.asarray(values, dtype=float)
    if values.size == 0 or np.all(np.isnan(values)):
        return float("nan")
    return float(np.nanpercentile(values, q))


def _nanrmse(values: np.ndarray) -> float:
    """NaN-safe root mean square."""
    values = np.asarray(values, dtype=float)
    if values.size == 0 or np.all(np.isnan(values)):
        return float("nan")
    return float(np.sqrt(np.nanmean(values**2)))


def compute_metrics(result: dict, config: dict) -> dict:
    """Compute formation, communication, control, and packet metrics."""
    t = result["t"]
    dt = float(config["simulation"]["dt"])
    T = float(t[-1])
    errors = result["formation_errors"]
    error_norms = np.linalg.norm(errors, axis=2)
    controls = result["controls"]

    tail_window = min(50.0, T)
    tail_mask = t[:-1] >= (T - tail_window)

    e_rms = float(np.sqrt(np.mean(error_norms**2)))
    e_ss = float(np.mean(error_norms[tail_mask])) if np.any(tail_mask) else float(np.mean(error_norms))
    e_max = float(np.max(error_norms))
    j_tau = float(np.sum(controls[:, :, 0] ** 2 + controls[:, :, 1] ** 2) * dt)
    tau_u_lim = float(config["usv"].get("tau_u_limit", 80.0))
    tau_r_lim = float(config["usv"].get("tau_r_limit", 30.0))
    tau_u_sat = np.abs(controls[:, :, 0]) >= tau_u_lim * 0.999
    tau_r_sat = np.abs(controls[:, :, 1]) >= tau_r_lim * 0.999
    control_sat = tau_u_sat | tau_r_sat

    node_counts = result["node_event_counts"]
    edge_counts = result["edge_sent_counts"]
    n_checks = int(result["n_event_checks"])
    n_nodes = len(node_counts)
    n_edges = len(edge_counts)
    node_periodic = max(1, n_nodes * n_checks)
    edge_periodic = max(1, n_edges * n_checks)
    node_triggered = int(sum(node_counts.values()))
    edge_triggered = int(sum(edge_counts.values()))
    node_csr = float(1.0 - node_triggered / node_periodic)
    edge_csr = float(1.0 - edge_triggered / edge_periodic)
    ait = {str(node): float(T / count) if count else float("inf") for node, count in node_counts.items()}

    metrics = {
        "E_RMS": e_rms,
        "E_ss": e_ss,
        "E_max": e_max,
        "CSR_node": node_csr,
        "CSR_edge": edge_csr,
        "J_tau": j_tau,
        "tau_u_saturation_ratio": float(np.mean(tau_u_sat)),
        "tau_r_saturation_ratio": float(np.mean(tau_r_sat)),
        "control_saturation_ratio": float(np.mean(control_sat)),
        "AIT": ait,
        "node_triggered": {str(k): int(v) for k, v in node_counts.items()},
        "edge_triggered": {str(k): int(v) for k, v in edge_counts.items()},
        "packet": result["packet_stats"],
    }

    net_log = result.get("network_log", {})
    buffer_age_values = net_log.get("buffer_age_values")
    if buffer_age_values is not None:
        metrics.update(
            {
                "mean_buffer_age": _nanmean(buffer_age_values),
                "p95_buffer_age": _nanpercentile(buffer_age_values, 95),
                "max_buffer_age": float(np.nanmax(buffer_age_values))
                if np.asarray(buffer_age_values).size and not np.all(np.isnan(buffer_age_values))
                else float("nan"),
            }
        )

    diag = result.get("prediction_diagnostic", {})
    if diag:
        metrics.update(
            {
                "neighbor_est_zoh_pos_rmse": _nanrmse(diag.get("err_zoh_pos", np.array([]))),
                "neighbor_est_pred_pos_rmse": _nanrmse(diag.get("err_pred_pos", np.array([]))),
                "neighbor_est_zoh_pos_p95": _nanpercentile(diag.get("err_zoh_pos", np.array([])), 95),
                "neighbor_est_pred_pos_p95": _nanpercentile(diag.get("err_pred_pos", np.array([])), 95),
                "neighbor_est_zoh_heading_rmse": _nanrmse(diag.get("err_zoh_heading", np.array([]))),
                "neighbor_est_pred_heading_rmse": _nanrmse(diag.get("err_pred_heading", np.array([]))),
                "neighbor_est_zoh_vel_rmse": _nanrmse(diag.get("err_zoh_vel", np.array([]))),
                "neighbor_est_pred_vel_rmse": _nanrmse(diag.get("err_pred_vel", np.array([]))),
            }
        )
    return metrics
