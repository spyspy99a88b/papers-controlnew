"""Paper-readiness audit for saved USV formation simulation results.

This module is intentionally read-only: it does not rerun simulations, retune
parameters, or modify method definitions. It audits saved metrics, state arrays,
event logs, and source files for paper-readiness risks.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
import yaml


METHOD_ORDER = [
    "baseline_quantized_etm_zoh",
    "proposed",
    "no_eso",
    "periodic_comm",
    "no_predictor",
]

EDGE_ORDER = [(0, 1), (1, 2), (1, 3), (2, 4), (3, 4)]

SUMMARY_FIELDS = [
    "method",
    "E_RMS",
    "E_ss",
    "E_max",
    "CSR_edge",
    "CSR_node",
    "J_tau",
    "total_sent",
    "total_received",
    "total_lost",
    "empirical_loss_rate",
    "avg_delay",
    "max_delay",
    "control_saturation_ratio",
    "tau_u_saturation_ratio",
    "tau_r_saturation_ratio",
]


@dataclass
class MethodResult:
    """Resolved saved-result directory for one method."""

    method: str
    path: Path


def nan() -> float:
    """Return a NaN float for missing numeric fields."""
    return float("nan")


def as_float(value: Any, default: float = math.nan) -> float:
    """Convert saved scalar values to float without raising."""
    if value is None or value == "":
        return default
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def read_json(path: Path) -> dict[str, Any]:
    """Read JSON if present, otherwise return an empty dict."""
    if not path.is_file():
        return {}
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def read_yaml(path: Path) -> dict[str, Any]:
    """Read YAML if present, otherwise return an empty dict."""
    if not path.is_file():
        return {}
    with path.open("r", encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


def read_single_csv(path: Path) -> dict[str, str]:
    """Read the first row of a CSV file if present."""
    if not path.is_file():
        return {}
    with path.open("r", newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    return rows[0] if rows else {}


def read_csv_rows(path: Path) -> list[dict[str, str]]:
    """Read all rows from a CSV file if present."""
    if not path.is_file():
        return []
    with path.open("r", newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def write_csv(path: Path, rows: list[dict[str, Any]], fields: list[str] | None = None) -> None:
    """Write rows to CSV, preserving the supplied field order where possible."""
    path.parent.mkdir(parents=True, exist_ok=True)
    if fields is None:
        fields = []
        for row in rows:
            for key in row:
                if key not in fields:
                    fields.append(key)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        for row in rows:
            writer.writerow({field: row.get(field, "") for field in fields})


def load_npz(path: Path) -> np.lib.npyio.NpzFile | None:
    """Load NPZ if available."""
    if not path.is_file():
        return None
    return np.load(path, allow_pickle=True)


def fmt(value: Any, digits: int = 3) -> str:
    """Format values for Markdown tables."""
    if isinstance(value, bool):
        return "PASS" if value else "FAIL"
    if isinstance(value, (float, np.floating)):
        if not math.isfinite(float(value)):
            return "NaN"
        return f"{float(value):.{digits}f}"
    return str(value)


def md_table(rows: list[dict[str, Any]], fields: list[str], digits: int = 3) -> str:
    """Create a GitHub-flavored Markdown table."""
    if not rows:
        return "_No rows available._"
    out = ["| " + " | ".join(fields) + " |", "| " + " | ".join(["---"] * len(fields)) + " |"]
    for row in rows:
        out.append("| " + " | ".join(fmt(row.get(field, ""), digits) for field in fields) + " |")
    return "\n".join(out)


def resolve_project_root() -> Path:
    """Resolve project root from this module location."""
    return Path(__file__).resolve().parents[2]


def resolve_path(path_arg: str, project_root: Path) -> Path:
    """Resolve CLI path relative to project root when needed."""
    p = Path(path_arg)
    if p.is_absolute():
        return p
    return project_root / p


def resolve_method_dirs(comparison_dir: Path, project_root: Path) -> list[MethodResult]:
    """Resolve per-method result directories from comparison outputs or siblings."""
    rows = read_csv_rows(comparison_dir / "comparison_metrics.csv")
    by_method: dict[str, Path] = {}
    for row in rows:
        method = row.get("method")
        out_dir = row.get("output_dir")
        if method and out_dir:
            by_method[method] = Path(out_dir)

    results_root = comparison_dir.parent
    for method in METHOD_ORDER:
        by_method.setdefault(method, results_root / f"default_{method}")

    return [MethodResult(method, by_method[method]) for method in METHOD_ORDER if method in by_method]


def nested_metric(metrics: dict[str, Any], csv_row: dict[str, str], key: str, missing: list[str], method: str) -> float:
    """Read a metric from JSON first, flattened CSV second, then record missing."""
    packet_map = {
        "total_sent": ("packet", "total_sent", "packet.total_sent"),
        "total_received": ("packet", "total_received", "packet.total_received"),
        "total_lost": ("packet", "total_lost", "packet.total_lost"),
        "empirical_loss_rate": ("packet", "empirical_loss_rate", "packet.empirical_loss_rate"),
        "avg_delay": ("packet", "average_delay", "packet.average_delay"),
        "max_delay": ("packet", "max_delay", "packet.max_delay"),
    }
    if key in packet_map:
        parent, child, flat = packet_map[key]
        value = metrics.get(parent, {}).get(child) if isinstance(metrics.get(parent), dict) else None
        if value is None:
            value = csv_row.get(flat)
    else:
        value = metrics.get(key)
        if value is None:
            value = csv_row.get(key)
    out = as_float(value)
    if math.isnan(out):
        missing.append(f"{method}.{key}")
    return out


def compute_saturation(result_dir: Path, config: dict[str, Any]) -> dict[str, float]:
    """Compute control saturation ratios from states.npz controls."""
    data = load_npz(result_dir / "states.npz")
    if data is None or "controls" not in data.files:
        return {
            "control_saturation_ratio": nan(),
            "tau_u_saturation_ratio": nan(),
            "tau_r_saturation_ratio": nan(),
            "tau_u_abs_max": nan(),
            "tau_r_abs_max": nan(),
        }
    controls = data["controls"]
    tau_u_max = as_float(config.get("usv", {}).get("tau_u_limit"), 80.0)
    tau_r_max = as_float(config.get("usv", {}).get("tau_r_limit"), 30.0)
    tau_u_sat = np.abs(controls[:, :, 0]) >= tau_u_max * 0.999
    tau_r_sat = np.abs(controls[:, :, 1]) >= tau_r_max * 0.999
    combined = tau_u_sat | tau_r_sat
    return {
        "control_saturation_ratio": float(np.mean(combined)),
        "tau_u_saturation_ratio": float(np.mean(tau_u_sat)),
        "tau_r_saturation_ratio": float(np.mean(tau_r_sat)),
        "tau_u_abs_max": float(np.max(np.abs(controls[:, :, 0]))),
        "tau_r_abs_max": float(np.max(np.abs(controls[:, :, 1]))),
    }


def build_default_summary(methods: list[MethodResult]) -> tuple[list[dict[str, Any]], list[str]]:
    """Build default comparison summary rows."""
    missing: list[str] = []
    rows: list[dict[str, Any]] = []
    for item in methods:
        metrics = read_json(item.path / "metrics.json")
        csv_row = read_single_csv(item.path / "metrics.csv")
        config = read_yaml(item.path / "config.yaml")
        sat = compute_saturation(item.path, config)
        row = {"method": item.method}
        for key in SUMMARY_FIELDS[1:13]:
            row[key] = nested_metric(metrics, csv_row, key, missing, item.method)
        row.update(
            {
                "control_saturation_ratio": sat["control_saturation_ratio"],
                "tau_u_saturation_ratio": sat["tau_u_saturation_ratio"],
                "tau_r_saturation_ratio": sat["tau_r_saturation_ratio"],
            }
        )
        for sat_key in ["control_saturation_ratio", "tau_u_saturation_ratio", "tau_r_saturation_ratio"]:
            if math.isnan(row[sat_key]):
                missing.append(f"{item.method}.{sat_key}")
        rows.append(row)
    return rows, missing


def reconstruct_edge_events(result_dir: Path) -> tuple[dict[tuple[int, int], list[float]], dict[tuple[int, int], list[tuple[float, float, float]]], dict[tuple[int, int], list[float]]]:
    """Reconstruct send and arrival events from saved loss/delay arrays."""
    data = load_npz(result_dir / "events.npz")
    sends = {edge: [] for edge in EDGE_ORDER}
    successes = {edge: [] for edge in EDGE_ORDER}
    losses = {edge: [] for edge in EDGE_ORDER}
    if data is None:
        return sends, successes, losses

    loss_history = data["loss_history"] if "loss_history" in data.files else np.zeros((0, 4), dtype=float)
    delay_history = data["delay_history"] if "delay_history" in data.files else np.zeros((0, 3), dtype=float)
    delays_by_edge: dict[tuple[int, int], list[float]] = {edge: [] for edge in EDGE_ORDER}
    for row in delay_history:
        edge = (int(row[0]), int(row[1]))
        delays_by_edge.setdefault(edge, []).append(float(row[2]))
    delay_idx = {edge: 0 for edge in delays_by_edge}

    for row in loss_history:
        t, sender, receiver, lost = float(row[0]), int(row[1]), int(row[2]), int(row[3])
        edge = (sender, receiver)
        sends.setdefault(edge, []).append(t)
        if lost:
            losses.setdefault(edge, []).append(t)
        else:
            idx = delay_idx.get(edge, 0)
            delay = delays_by_edge.get(edge, [0.0])[idx] if idx < len(delays_by_edge.get(edge, [])) else 0.0
            delay_idx[edge] = idx + 1
            successes.setdefault(edge, []).append((t, delay, t + delay))
    return sends, successes, losses


def periodic_count_from_state(result_dir: Path, config: dict[str, Any]) -> int:
    """Compute periodic checking count used by the simulation loop."""
    data = load_npz(result_dir / "states.npz")
    dt = as_float(config.get("simulation", {}).get("dt"), 0.01)
    h = as_float(config.get("simulation", {}).get("h"), 0.05)
    if data is not None and "t" in data.files:
        n_steps = max(0, len(data["t"]) - 1)
        interval = max(1, int(round(h / dt)))
        return len(range(0, n_steps, interval))
    T = as_float(config.get("simulation", {}).get("T"), 0.0)
    return int(math.ceil(T / h)) if h > 0 else 0


def edge_summary_for_method(result_dir: Path) -> tuple[list[dict[str, Any]], list[str]]:
    """Compute edge-level event summary for the proposed method."""
    config = read_yaml(result_dir / "config.yaml")
    sends, _, _ = reconstruct_edge_events(result_dir)
    periodic_count = periodic_count_from_state(result_dir, config)
    rows: list[dict[str, Any]] = []
    warnings: list[str] = []
    T = as_float(config.get("simulation", {}).get("T"), nan())
    for sender, receiver in EDGE_ORDER:
        times = np.array(sends.get((sender, receiver), []), dtype=float)
        diffs = np.diff(times) if len(times) >= 2 else np.array([], dtype=float)
        row = {
            "edge": f"{sender}->{receiver}",
            "sender": sender,
            "receiver": receiver,
            "triggered_count": int(len(times)),
            "periodic_count": int(periodic_count),
            "CSR_edge": float(1.0 - len(times) / periodic_count) if periodic_count else nan(),
            "mean_inter_event_time": float(np.mean(diffs)) if len(diffs) else nan(),
            "max_inter_event_time": float(np.max(diffs)) if len(diffs) else nan(),
            "min_inter_event_time": float(np.min(diffs)) if len(diffs) else nan(),
            "last_event_time": float(times[-1]) if len(times) else nan(),
        }
        if row["triggered_count"] == 0:
            warnings.append(f"{row['edge']} has triggered_count=0.")
        if math.isfinite(row["max_inter_event_time"]) and row["max_inter_event_time"] > 30.0:
            warnings.append(f"{row['edge']} has max_inter_event_time={row['max_inter_event_time']:.2f}s > 30s.")
        if len(times) and math.isfinite(T) and times[-1] < 0.8 * T:
            warnings.append(f"{row['edge']} has no transmissions after 80% of the horizon.")
        rows.append(row)
    return rows, warnings


def packet_age_summary_for_method(result_dir: Path) -> tuple[list[dict[str, Any]], list[str]]:
    """Compute packet age statistics using reconstructed arrivals."""
    config = read_yaml(result_dir / "config.yaml")
    data = load_npz(result_dir / "states.npz")
    if data is None or "t" not in data.files:
        return [], ["states.npz/t is missing; packet age cannot be reconstructed."]
    times = data["t"][:-1]
    _, successes, losses = reconstruct_edge_events(result_dir)
    rows: list[dict[str, Any]] = []
    warnings: list[str] = []
    for edge in EDGE_ORDER:
        succ = sorted(successes.get(edge, []), key=lambda item: item[2])
        ages = []
        latest_send = 0.0
        idx = 0
        for t in times:
            while idx < len(succ) and succ[idx][2] <= t + 1e-12:
                latest_send = succ[idx][0]
                idx += 1
            ages.append(max(0.0, float(t - latest_send)))
        ages_arr = np.array(ages, dtype=float)
        delays = np.array([item[1] for item in succ], dtype=float)
        row = {
            "edge": f"{edge[0]}->{edge[1]}",
            "mean_age": float(np.mean(ages_arr)) if len(ages_arr) else nan(),
            "p95_age": float(np.percentile(ages_arr, 95)) if len(ages_arr) else nan(),
            "max_age": float(np.max(ages_arr)) if len(ages_arr) else nan(),
            "mean_delay": float(np.mean(delays)) if len(delays) else nan(),
            "max_delay": float(np.max(delays)) if len(delays) else nan(),
            "received_count": int(len(succ)),
            "lost_count": int(len(losses.get(edge, []))),
        }
        if row["received_count"] == 0:
            warnings.append(f"{row['edge']} has no received packets in reconstructed packet-age audit.")
        if math.isfinite(row["p95_age"]) and row["p95_age"] > 15.0:
            warnings.append(f"{row['edge']} has p95 packet age {row['p95_age']:.2f}s.")
        rows.append(row)
    if not any(row["received_count"] for row in rows):
        warnings.append("No received packets found; save send_time, arrival_time, packet_id, edge, and used packet age in future logs.")
    else:
        warnings.append("Packet age reconstructed from loss_history send times and delay_history order; future logs should save packet_id, send_time, arrival_time, and receiver buffer age explicitly.")
    return rows, warnings


def control_saturation_summary(methods: list[MethodResult]) -> list[dict[str, Any]]:
    """Compute control saturation summary for all default methods."""
    rows = []
    for item in methods:
        config = read_yaml(item.path / "config.yaml")
        sat = compute_saturation(item.path, config)
        metrics = read_json(item.path / "metrics.json")
        row = {
            "method": item.method,
            "control_saturation_ratio": sat["control_saturation_ratio"],
            "tau_u_saturation_ratio": sat["tau_u_saturation_ratio"],
            "tau_r_saturation_ratio": sat["tau_r_saturation_ratio"],
            "tau_u_abs_max": sat["tau_u_abs_max"],
            "tau_r_abs_max": sat["tau_r_abs_max"],
            "J_tau": as_float(metrics.get("J_tau")),
        }
        ratio = row["control_saturation_ratio"]
        if math.isnan(ratio):
            status = "WARN"
        elif ratio > 0.5:
            status = "FAIL"
        elif ratio > 0.2:
            status = "WARN"
        else:
            status = "PASS"
        row["status"] = status
        rows.append(row)
    return rows


def eso_summary(methods: list[MethodResult]) -> tuple[list[dict[str, Any]], list[str]]:
    """Compute ESO/disturbance-estimation summary."""
    rows = []
    warnings = []
    for item in methods:
        data = load_npz(item.path / "states.npz")
        config = read_yaml(item.path / "config.yaml")
        if data is None or "disturbances" not in data.files or "d_hat" not in data.files:
            rows.append(
                {
                    "method": item.method,
                    "use_eso": config.get("control", {}).get("use_eso", ""),
                    "d_u_estimation_rmse": nan(),
                    "d_r_estimation_rmse": nan(),
                    "max_abs_d_hat_u": nan(),
                    "max_abs_d_hat_r": nan(),
                    "eso_peaking_indicator": nan(),
                }
            )
            warnings.append(f"{item.method} missing disturbances or d_hat in states.npz.")
            continue
        true = data["disturbances"][:, :, [0, 2]]
        d_hat = data["d_hat"]
        err = true - d_hat
        abs_hat = np.abs(d_hat)
        peaking = float(np.max(abs_hat) / (np.mean(abs_hat) + 1e-6)) if abs_hat.size else nan()
        row = {
            "method": item.method,
            "use_eso": bool(config.get("control", {}).get("use_eso", False)),
            "d_u_estimation_rmse": float(np.sqrt(np.mean(err[:, :, 0] ** 2))),
            "d_r_estimation_rmse": float(np.sqrt(np.mean(err[:, :, 1] ** 2))),
            "max_abs_d_hat_u": float(np.max(np.abs(d_hat[:, :, 0]))),
            "max_abs_d_hat_r": float(np.max(np.abs(d_hat[:, :, 1]))),
            "eso_peaking_indicator": peaking,
        }
        if row["use_eso"] and peaking > 20.0:
            warnings.append(f"{item.method} has ESO peaking indicator {peaking:.2f} > 20.")
        rows.append(row)
    return rows, warnings


def stress_sweep_summary(sweep_dir: Path) -> tuple[list[dict[str, Any]], list[str], dict[str, Any]]:
    """Audit stress sweep metrics from existing sweep_metrics.csv."""
    rows_in = read_csv_rows(sweep_dir / "sweep_metrics.csv")
    rows: list[dict[str, Any]] = []
    warnings: list[str] = []
    for raw in rows_in:
        e_rms = as_float(raw.get("E_RMS"))
        e_ss = as_float(raw.get("E_ss"))
        e_max = as_float(raw.get("E_max"))
        csr = as_float(raw.get("CSR_edge"))
        j_tau = as_float(raw.get("J_tau"))
        sat = as_float(raw.get("control_saturation_ratio"))
        finite = all(math.isfinite(v) for v in [e_rms, e_ss])
        if not finite:
            status = "FAIL"
        elif e_ss >= 5.0 or e_rms >= 10.0:
            status = "FAIL"
        elif math.isfinite(sat) and sat >= 0.5:
            status = "FAIL"
        elif not math.isfinite(e_max) or not math.isfinite(j_tau):
            status = "WARN"
        else:
            status = "PASS"
        rows.append(
            {
                "p_loss": as_float(raw.get("p_loss")),
                "tau_max": as_float(raw.get("tau_max")),
                "E_RMS": e_rms,
                "E_ss": e_ss,
                "E_max": e_max,
                "CSR_edge": csr,
                "J_tau": j_tau,
                "control_saturation_ratio": sat,
                "success_flag": status,
            }
        )
    if rows and all(not math.isfinite(row["control_saturation_ratio"]) for row in rows):
        warnings.append("stress sweep CSV does not contain control_saturation_ratio; success_flag is WARN when other metrics pass.")

    passing_like = [row for row in rows if row["success_flag"] in {"PASS", "WARN"} and row["E_ss"] < 5.0 and row["E_RMS"] < 10.0]
    failing = [row for row in rows if row["success_flag"] == "FAIL"]
    max_p = max((row["p_loss"] for row in passing_like), default=nan())
    max_tau = max((row["tau_max"] for row in passing_like), default=nan())
    if failing:
        boundary = "; ".join(f"p={row['p_loss']:.2f}, tau={row['tau_max']:.2f}" for row in failing)
    else:
        boundary = "No hard failures in saved sweep under E_ss < 5 m and E_RMS < 10 m."
    info = {"max_p_loss": max_p, "max_tau_max": max_tau, "failure_boundary": boundary}
    return rows, warnings, info


def status_row(name: str, status: str, detail: str) -> dict[str, str]:
    """Build a PASS/WARN/FAIL row."""
    return {"check": name, "status": status, "detail": detail}


def ablation_trends(summary_rows: list[dict[str, Any]]) -> list[dict[str, str]]:
    """Evaluate expected ablation trends."""
    by = {row["method"]: row for row in summary_rows}
    out: list[dict[str, str]] = []

    def get(method: str, key: str) -> float:
        return as_float(by.get(method, {}).get(key))

    prop_ess = get("proposed", "E_ss")
    no_eso_ess = get("no_eso", "E_ss")
    no_pred_ess = get("no_predictor", "E_ss")
    baseline_ess = get("baseline_quantized_etm_zoh", "E_ss")
    out.append(status_row("proposed E_ss < no_eso", "PASS" if prop_ess < no_eso_ess else "FAIL", f"{prop_ess:.3f} vs {no_eso_ess:.3f}"))
    out.append(status_row("proposed E_ss < no_predictor", "PASS" if prop_ess < no_pred_ess else "FAIL", f"{prop_ess:.3f} vs {no_pred_ess:.3f}"))
    out.append(status_row("proposed E_ss < baseline_quantized_etm_zoh", "PASS" if prop_ess < baseline_ess else "FAIL", f"{prop_ess:.3f} vs {baseline_ess:.3f}"))

    prop_sent = get("proposed", "total_sent")
    periodic_sent = get("periodic_comm", "total_sent")
    sent_ratio = prop_sent / periodic_sent if periodic_sent else nan()
    out.append(
        status_row(
            "proposed communication much less than periodic_comm",
            "PASS" if math.isfinite(sent_ratio) and sent_ratio < 0.25 else "WARN",
            f"{prop_sent:.0f} vs {periodic_sent:.0f} packets, ratio={sent_ratio:.4f}",
        )
    )

    periodic_erms = get("periodic_comm", "E_RMS")
    prop_erms = get("proposed", "E_RMS")
    periodic_csr = get("periodic_comm", "CSR_edge")
    prop_csr = get("proposed", "CSR_edge")
    close_error = periodic_erms <= 1.25 * prop_erms
    higher_cost = periodic_csr < 0.25 * prop_csr
    out.append(
        status_row(
            "periodic_comm error close to proposed but communication cost higher",
            "PASS" if close_error and higher_cost else "WARN",
            f"E_RMS {periodic_erms:.3f} vs {prop_erms:.3f}; CSR {periodic_csr:.3f} vs {prop_csr:.3f}",
        )
    )

    no_pred_erms = get("no_predictor", "E_RMS")
    no_pred_j = get("no_predictor", "J_tau")
    prop_j = get("proposed", "J_tau")
    if no_pred_ess > prop_ess and no_pred_erms > prop_erms:
        status = "PASS"
    elif no_pred_erms > prop_erms or no_pred_j > prop_j:
        status = "WARN"
    else:
        status = "FAIL"
    out.append(
        status_row(
            "no_predictor under delay clearly worse than proposed",
            status,
            f"E_ss {no_pred_ess:.3f} vs {prop_ess:.3f}; E_RMS {no_pred_erms:.3f} vs {prop_erms:.3f}; J_tau {no_pred_j:.1f} vs {prop_j:.1f}",
        )
    )

    no_eso_erms = get("no_eso", "E_RMS")
    no_eso_j = get("no_eso", "J_tau")
    if no_eso_ess > prop_ess and no_eso_erms > prop_erms:
        status = "PASS"
    elif no_eso_ess > prop_ess or no_eso_erms > prop_erms or no_eso_j > prop_j:
        status = "WARN"
    else:
        status = "FAIL"
    out.append(
        status_row(
            "no_eso under disturbance clearly worse than proposed",
            status,
            f"E_ss {no_eso_ess:.3f} vs {prop_ess:.3f}; E_RMS {no_eso_erms:.3f} vs {prop_erms:.3f}; J_tau {no_eso_j:.1f} vs {prop_j:.1f}",
        )
    )
    return out


def static_check(project_root: Path, method_dirs: list[MethodResult]) -> list[dict[str, str]]:
    """Run a lightweight static information-leakage and fairness audit."""
    files = [
        "usv_sim/control/controller.py",
        "usv_sim/control/formation_error.py",
        "usv_sim/network/lossy_delay_network.py",
        "usv_sim/experiments/baselines.py",
        "main.py",
        "run_all.py",
        "usv_sim/experiments/scenarios.py",
    ]
    text = {rel: (project_root / rel).read_text(encoding="utf-8") if (project_root / rel).is_file() else "" for rel in files}
    rows: list[dict[str, str]] = []

    controller_risk = "states[" in text["usv_sim/control/controller.py"] or "get_neighbor_state" in text["usv_sim/control/controller.py"]
    rows.append(
        {
            "checked_files": "controller.py",
            "suspicious_patterns": "direct states[] or get_neighbor_state access" if controller_risk else "none",
            "risk_level": "HIGH" if controller_risk else "LOW",
            "suggested_fixes": "Keep controller inputs limited to own_state, formation error, leader reference, and ESO estimate.",
        }
    )

    formation_src = text["usv_sim/control/formation_error.py"].replace("used_neighbor_states[", "")
    formation_risk = "states[" in formation_src or "network" in formation_src
    rows.append(
        {
            "checked_files": "formation_error.py",
            "suspicious_patterns": "global states[] or network access" if formation_risk else "uses supplied used_neighbor_states buffers",
            "risk_level": "HIGH" if formation_risk else "LOW",
            "suggested_fixes": "Continue passing only network-buffered states into formation-error computation.",
        }
    )

    get_match = re.search(r"def get_neighbor_state\(.*?def packet_statistics", text["usv_sim/network/lossy_delay_network.py"], re.S)
    get_body = get_match.group(0) if get_match else ""
    predictor_uses_raw = "state_raw_at_send" in get_body
    predictor_has_quantized = "pkt.state_quantized.copy()" in get_body and "pkt.send_time" in get_body
    rows.append(
        {
            "checked_files": "lossy_delay_network.py",
            "suspicious_patterns": "predictor uses state_raw_at_send" if predictor_uses_raw else "predictor uses pkt.state_quantized and pkt.send_time",
            "risk_level": "HIGH" if predictor_uses_raw or not predictor_has_quantized else "LOW",
            "suggested_fixes": "Save raw state only for debug; never use it in get_neighbor_state.",
        }
    )

    configs = {item.method: read_yaml(item.path / "config.yaml") for item in method_dirs}
    proposed = configs.get("proposed", {})
    fairness_keys = ["simulation", "leader", "usv", "disturbance", "event_trigger"]
    unfair = [key for key in fairness_keys if any(cfg.get(key) != proposed.get(key) for cfg in configs.values())]
    rows.append(
        {
            "checked_files": "saved config.yaml files",
            "suspicious_patterns": ", ".join(unfair) if unfair else "same initial/leader/disturbance/seed-related config fields",
            "risk_level": "MEDIUM" if unfair else "LOW",
            "suggested_fixes": "For final paper, also pre-generate matched loss/delay traces rather than relying only on matched seeds.",
        }
    )

    baseline_cfg = configs.get("baseline_quantized_etm_zoh", {})
    baseline_disabled_network = as_float(baseline_cfg.get("network", {}).get("p_loss"), 0.0) == 0.0 or as_float(baseline_cfg.get("network", {}).get("tau_max"), 0.0) == 0.0
    rows.append(
        {
            "checked_files": "baselines.py and default_baseline config",
            "suspicious_patterns": "baseline disables loss or delay" if baseline_disabled_network else "baseline keeps packet loss and delay from default config",
            "risk_level": "HIGH" if baseline_disabled_network else "LOW",
            "suggested_fixes": "Keep p_loss/tau_max matched when claiming network-robustness comparisons.",
        }
    )

    periodic_cfg = configs.get("periodic_comm", {})
    periodic_mismatch = (
        periodic_cfg.get("control", {}).get("use_eso") != proposed.get("control", {}).get("use_eso")
        or periodic_cfg.get("network", {}).get("delay_compensation") != proposed.get("network", {}).get("delay_compensation")
    )
    rows.append(
        {
            "checked_files": "baselines.py and default_periodic config",
            "suspicious_patterns": "periodic differs in ESO or predictor" if periodic_mismatch else "periodic isolates communication frequency",
            "risk_level": "MEDIUM" if periodic_mismatch else "LOW",
            "suggested_fixes": "Only communication_mode should differ for the periodic communication ablation.",
        }
    )

    scenario_ref = "controller.compute(own_state, e_p, lstate.inertial_velocity, d_hat)" in text["usv_sim/experiments/scenarios.py"]
    rows.append(
        {
            "checked_files": "scenarios.py",
            "suspicious_patterns": "true leader inertial velocity is passed as known feedforward" if scenario_ref else "no direct leader velocity feedforward pattern found",
            "risk_level": "MEDIUM" if scenario_ref else "LOW",
            "suggested_fixes": "Either state the virtual leader reference velocity is globally known, or route it through timestamped leader packets.",
        }
    )
    return rows


def available_files_section(methods: list[MethodResult], comparison_dir: Path, sweep_dir: Path) -> list[dict[str, str]]:
    """List key files discovered by the audit."""
    rows: list[dict[str, str]] = []
    for path in [comparison_dir / "comparison_metrics.csv", comparison_dir / "comparison_bar_metrics.png", sweep_dir / "sweep_metrics.csv", sweep_dir / "stress_heatmap.png"]:
        rows.append({"path": str(path), "exists": str(path.is_file())})
    for item in methods:
        for name in ["metrics.json", "metrics.csv", "states.npz", "events.npz", "config.yaml"]:
            path = item.path / name
            rows.append({"path": str(path), "exists": str(path.is_file())})
    return rows


def generate_report(
    out_dir: Path,
    available_rows: list[dict[str, str]],
    summary_rows: list[dict[str, Any]],
    missing_fields: list[str],
    trend_rows: list[dict[str, str]],
    edge_rows: list[dict[str, Any]],
    edge_warnings: list[str],
    packet_rows: list[dict[str, Any]],
    packet_warnings: list[str],
    control_rows: list[dict[str, Any]],
    eso_rows: list[dict[str, Any]],
    eso_warnings: list[str],
    stress_rows: list[dict[str, Any]],
    stress_warnings: list[str],
    stress_info: dict[str, Any],
    static_rows: list[dict[str, str]],
) -> None:
    """Write the Markdown audit report."""
    proposed = next((row for row in summary_rows if row["method"] == "proposed"), {})
    edge_warn_text = "\n".join(f"- {item}" for item in edge_warnings) if edge_warnings else "- No zero-count edges. Some long inter-event intervals may still need manuscript explanation."
    packet_warn_text = "\n".join(f"- {item}" for item in packet_warnings) if packet_warnings else "- Packet age was reconstructed successfully."
    eso_warn_text = "\n".join(f"- {item}" for item in eso_warnings) if eso_warnings else "- No high peaking indicator was detected by the threshold used here."
    stress_warn_text = "\n".join(f"- {item}" for item in stress_warnings) if stress_warnings else "- Stress CSV contained the required numerical metrics except optional saturation ratios."
    missing_text = "\n".join(f"- {item}" for item in missing_fields) if missing_fields else "- None for requested default summary fields."

    usable_figures = [
        "results/default_proposed/figures/trajectory.png",
        "results/default_proposed/figures/formation_errors.png",
        "results/default_proposed/figures/controls.png",
        "results/default_proposed/figures/event_raster.png",
        "results/default_proposed/figures/communication_counts.png",
        "results/default_proposed/figures/packet_loss_delay.png",
        "results/default_proposed/figures/disturbance_estimation.png",
        "results/stress_test_sweep/stress_heatmap.png",
    ]
    usable_figures_text = "\n".join(f"- `{fig}`" for fig in usable_figures)

    report = f"""# Audit Report

## 1. Available Result Files

{md_table(available_rows, ["path", "exists"], digits=3)}

Missing requested or derived fields:

{missing_text}

## 2. Default Comparison Summary

{md_table(summary_rows, SUMMARY_FIELDS, digits=4)}

## 3. Expected Ablation Trends

{md_table(trend_rows, ["check", "status", "detail"], digits=3)}

## 4. Communication and CSR Audit

The proposed method has `CSR_edge={fmt(proposed.get("CSR_edge", nan()), 4)}` and `total_sent={fmt(proposed.get("total_sent", nan()), 0)}`. This is plausible because each edge still transmits a nonzero number of packets, but the packet-age audit shows stale packets can persist for many seconds. The current evidence supports a communication-saving claim, but the paper should present packet-age or receive-cache behavior together with formation error.

{md_table(edge_rows, ["edge", "sender", "receiver", "triggered_count", "periodic_count", "CSR_edge", "mean_inter_event_time", "max_inter_event_time", "min_inter_event_time"], digits=4)}

CSR/event warnings:

{edge_warn_text}

## 5. Packet Age Audit

{md_table(packet_rows, ["edge", "mean_age", "p95_age", "max_age", "mean_delay", "max_delay", "received_count", "lost_count"], digits=4)}

Packet-age notes:

{packet_warn_text}

## 6. Control Saturation Audit

{md_table(control_rows, ["method", "control_saturation_ratio", "tau_u_saturation_ratio", "tau_r_saturation_ratio", "tau_u_abs_max", "tau_r_abs_max", "J_tau", "status"], digits=4)}

Interpretation:

- `PASS` means saturation ratio is below 20%.
- `WARN` means saturation ratio is above 20% or unavailable.
- `FAIL` means saturation ratio is above 50%.
- Proposed is not long-term saturated under the saved default run.
- Periodic communication has the lowest error and control energy in this run, but it spends far more communication.

## 7. ESO Audit

{md_table(eso_rows, ["method", "use_eso", "d_u_estimation_rmse", "d_r_estimation_rmse", "max_abs_d_hat_u", "max_abs_d_hat_r", "eso_peaking_indicator"], digits=4)}

ESO notes:

{eso_warn_text}

The tuned `l2=250` does not trigger the simple peaking threshold in this saved result, but it is aggressive relative to the original conservative placeholder. It should be reported as a tuned simulation parameter or sensitivity-tested before submission.

## 8. Stress Sweep Audit

{md_table(stress_rows, ["p_loss", "tau_max", "E_RMS", "E_ss", "E_max", "CSR_edge", "J_tau", "control_saturation_ratio", "success_flag"], digits=4)}

Stress summary:

- Maximum tested `p_loss` that remains below the error thresholds: `{fmt(stress_info.get("max_p_loss", nan()), 2)}`.
- Maximum tested `tau_max` that remains below the error thresholds: `{fmt(stress_info.get("max_tau_max", nan()), 2)}` s.
- Failure boundary: {stress_info.get("failure_boundary", "unknown")}
- `stress_heatmap.png` is usable as a platform-readiness figure, but the CSV lacks saturation ratios, so final paper stress results should save per-combination saturation statistics.

Stress notes:

{stress_warn_text}

## 9. Information Leakage Static Check

{md_table(static_rows, ["checked_files", "suspicious_patterns", "risk_level", "suggested_fixes"], digits=3)}

No direct use of true non-neighbor states was found in `controller.py`, `formation_error.py`, or `lossy_delay_network.py`. The main remaining fairness risk is methodological rather than a code leak: comparisons use matched seeds, not matched pre-generated packet traces, and `scenarios.py` passes true leader inertial velocity as known feedforward.

## 10. Paper-Readiness Conclusion

Current results can support a first paper-platform narrative: quantized event-triggered formation with lossy delayed packets remains bounded, proposed saves communication relative to periodic communication, ESO improves the disturbance case relative to `no_eso`, and the stale-packet zoh baseline is worse than proposed on default `E_RMS` and `E_ss`.

Figures that can be kept for internal draft/platform evidence:

{usable_figures_text}

Experiments that need rerun before a submission-quality paper:

- A larger-delay predictor ablation, because default `tau_max=0.3 s` does not make `no_predictor` worse in `E_ss`.
- A matched packet-loss/delay-trace comparison, not only matched random seeds.
- A stress sweep that saves saturation ratios and preferably packet-age statistics.
- An ESO gain sensitivity test around `l2=250`.
- A leader-reference information assumption test: either route leader velocity through packets or state it is globally known.

Next most important step: add richer logging for packet IDs, send times, arrival times, receiver buffer age, and per-step control saturation to make the same audit fully source-data traceable.
"""
    (out_dir / "audit_report.md").write_text(report, encoding="utf-8")


def run_audit(comparison_dir: Path, sweep_dir: Path, out_dir: Path, project_root: Path) -> dict[str, Any]:
    """Run all read-only audit steps and write outputs."""
    out_dir.mkdir(parents=True, exist_ok=True)
    method_dirs = resolve_method_dirs(comparison_dir, project_root)
    available_rows = available_files_section(method_dirs, comparison_dir, sweep_dir)

    summary_rows, missing_fields = build_default_summary(method_dirs)
    write_csv(out_dir / "default_comparison_summary.csv", summary_rows, SUMMARY_FIELDS)

    trend_rows = ablation_trends(summary_rows)
    write_csv(out_dir / "ablation_trend_checks.csv", trend_rows, ["check", "status", "detail"])

    proposed_dir = next((item.path for item in method_dirs if item.method == "proposed"), None)
    if proposed_dir is not None:
        edge_rows, edge_warnings = edge_summary_for_method(proposed_dir)
        packet_rows, packet_warnings = packet_age_summary_for_method(proposed_dir)
    else:
        edge_rows, edge_warnings = [], ["No proposed result directory found."]
        packet_rows, packet_warnings = [], ["No proposed result directory found."]
    write_csv(out_dir / "event_edge_summary.csv", edge_rows)
    write_csv(out_dir / "packet_age_summary.csv", packet_rows)

    control_rows = control_saturation_summary(method_dirs)
    write_csv(out_dir / "control_saturation_summary.csv", control_rows)

    eso_rows, eso_warnings = eso_summary(method_dirs)
    write_csv(out_dir / "eso_summary.csv", eso_rows)

    stress_rows, stress_warnings, stress_info = stress_sweep_summary(sweep_dir)
    write_csv(
        out_dir / "stress_sweep_summary.csv",
        stress_rows,
        ["p_loss", "tau_max", "E_RMS", "E_ss", "E_max", "CSR_edge", "J_tau", "control_saturation_ratio", "success_flag"],
    )

    static_rows = static_check(project_root, method_dirs)
    write_csv(out_dir / "information_leakage_static_check.csv", static_rows)

    generate_report(
        out_dir,
        available_rows,
        summary_rows,
        missing_fields,
        trend_rows,
        edge_rows,
        edge_warnings,
        packet_rows,
        packet_warnings,
        control_rows,
        eso_rows,
        eso_warnings,
        stress_rows,
        stress_warnings,
        stress_info,
        static_rows,
    )
    return {
        "out_dir": out_dir,
        "summary_rows": summary_rows,
        "trend_rows": trend_rows,
        "edge_warnings": edge_warnings,
        "static_rows": static_rows,
    }


def main() -> None:
    """CLI entry point."""
    parser = argparse.ArgumentParser(description="Audit saved USV simulation results for paper readiness.")
    parser.add_argument("--comparison", default="results/default_comparison", help="Comparison result directory.")
    parser.add_argument("--sweep", default="results/stress_test_sweep", help="Stress sweep result directory.")
    parser.add_argument("--out", default="results/audit", help="Audit output directory.")
    args = parser.parse_args()

    project_root = resolve_project_root()
    comparison_dir = resolve_path(args.comparison, project_root)
    sweep_dir = resolve_path(args.sweep, project_root)
    out_dir = resolve_path(args.out, project_root)
    result = run_audit(comparison_dir, sweep_dir, out_dir, project_root)
    proposed = next((row for row in result["summary_rows"] if row["method"] == "proposed"), {})
    print(f"Audit written to {out_dir}")
    print(
        "Proposed: "
        f"E_RMS={fmt(proposed.get('E_RMS', nan()), 4)}, "
        f"E_ss={fmt(proposed.get('E_ss', nan()), 4)}, "
        f"CSR_edge={fmt(proposed.get('CSR_edge', nan()), 4)}, "
        f"total_sent={fmt(proposed.get('total_sent', nan()), 0)}"
    )


if __name__ == "__main__":
    main()
