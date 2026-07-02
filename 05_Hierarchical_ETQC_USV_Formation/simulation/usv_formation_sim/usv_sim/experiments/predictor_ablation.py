"""Dedicated ZOH vs timestamp-predictor ablation study."""

from __future__ import annotations

import argparse
import csv
from collections import defaultdict
from copy import deepcopy
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np

from usv_sim.experiments.baselines import apply_method
from usv_sim.experiments.scenarios import run_simulation, save_result_arrays
from usv_sim.utils.logger import ensure_dir, save_metrics, save_yaml, load_yaml
from usv_sim.utils.metrics import compute_metrics


METHODS = ["zoh", "predictor", "predictor_capped"]
SEED_LIST = [0, 1, 2]
P_LOSS_LIST = [0.15, 0.30]
TAU_MAX_LIST = [0.1, 0.3, 0.5, 1.0, 1.5, 2.0]
SIGMA_LIST = [0.01, 0.03]
AGE_CAP = 5.0

METRIC_FIELDS = [
    "method",
    "seed",
    "p_loss",
    "tau_max",
    "sigma",
    "E_RMS",
    "E_ss",
    "E_max",
    "J_tau",
    "CSR_edge",
    "CSR_node",
    "total_sent",
    "total_received",
    "empirical_loss_rate",
    "avg_delay",
    "max_delay",
    "mean_buffer_age",
    "p95_buffer_age",
    "max_buffer_age",
    "neighbor_est_zoh_pos_rmse",
    "neighbor_est_pred_pos_rmse",
    "neighbor_est_zoh_pos_p95",
    "neighbor_est_pred_pos_p95",
    "neighbor_est_zoh_heading_rmse",
    "neighbor_est_pred_heading_rmse",
    "tau_u_saturation_ratio",
    "tau_r_saturation_ratio",
    "control_saturation_ratio",
    "success_flag",
]

AGG_FIELDS = [
    "E_RMS",
    "E_ss",
    "J_tau",
    "CSR_edge",
    "mean_buffer_age",
    "p95_buffer_age",
    "neighbor_est_zoh_pos_rmse",
    "neighbor_est_pred_pos_rmse",
    "neighbor_est_zoh_pos_p95",
    "neighbor_est_pred_pos_p95",
    "neighbor_est_zoh_heading_rmse",
    "neighbor_est_pred_heading_rmse",
    "control_saturation_ratio",
]

mpl.rcParams.update(
    {
        "font.family": "sans-serif",
        "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans", "sans-serif"],
        "font.size": 8,
        "axes.spines.right": False,
        "axes.spines.top": False,
        "legend.frameon": False,
        "figure.dpi": 120,
        "savefig.dpi": 300,
    }
)

COLORS = {"zoh": "#4C78A8", "predictor": "#54A24B", "predictor_capped": "#E45756"}
LABELS = {"zoh": "ZOH", "predictor": "Predictor", "predictor_capped": "Capped predictor"}


def fmt_tag(value: float, scale: int = 100) -> str:
    """Format a float as a compact integer tag."""
    return f"{int(round(value * scale)):03d}"


def run_name(seed: int, p_loss: float, tau_max: float, sigma: float, method: str) -> str:
    """Return a stable raw-run directory name."""
    return f"seed_{seed}_p{fmt_tag(p_loss)}_tau{fmt_tag(tau_max)}_sigma{fmt_tag(sigma, 1000)}_{method}"


def make_config(base_config: dict, seed: int, p_loss: float, tau_max: float, sigma: float, method: str) -> dict:
    """Build one ablation config without changing the controller law."""
    cfg = apply_method(deepcopy(base_config), "proposed")
    cfg["method"] = method
    cfg["simulation"]["seed"] = int(seed)
    cfg["network"]["p_loss"] = float(p_loss)
    cfg["network"]["tau_max"] = float(tau_max)
    cfg["network"]["use_edge_deterministic_rng"] = True
    cfg["network"]["trace_seed"] = int(seed)
    cfg["network"]["prediction_age_cap"] = AGE_CAP
    cfg["event_trigger"]["sigma"] = float(sigma)
    cfg["leader"]["leader_velocity_mode"] = cfg.get("leader", {}).get("leader_velocity_mode", "global_reference")
    if method == "zoh":
        cfg["network"]["delay_compensation"] = "zoh"
    elif method == "predictor":
        cfg["network"]["delay_compensation"] = "predictor"
    elif method == "predictor_capped":
        cfg["network"]["delay_compensation"] = "predictor_capped"
    else:
        raise ValueError(f"Unknown predictor ablation method: {method}")
    return cfg


def finite_result(result: dict) -> bool:
    """Return True if all core numeric arrays are finite."""
    keys = ["states", "controls", "formation_errors", "disturbances", "d_hat"]
    return all(np.all(np.isfinite(result[key])) for key in keys if key in result)


def success_flag(result: dict, metrics: dict) -> str:
    """Return PASS/FAIL for one run."""
    ok = (
        finite_result(result)
        and metrics["E_ss"] < 5.0
        and metrics["E_RMS"] < 10.0
        and metrics.get("control_saturation_ratio", 1.0) < 0.5
    )
    return "PASS" if ok else "FAIL"


def row_from_metrics(method: str, seed: int, p_loss: float, tau_max: float, sigma: float, metrics: dict, flag: str) -> dict:
    """Flatten one metrics dict into the ablation CSV row."""
    packet = metrics.get("packet", {})
    return {
        "method": method,
        "seed": seed,
        "p_loss": p_loss,
        "tau_max": tau_max,
        "sigma": sigma,
        "E_RMS": metrics.get("E_RMS", np.nan),
        "E_ss": metrics.get("E_ss", np.nan),
        "E_max": metrics.get("E_max", np.nan),
        "J_tau": metrics.get("J_tau", np.nan),
        "CSR_edge": metrics.get("CSR_edge", np.nan),
        "CSR_node": metrics.get("CSR_node", np.nan),
        "total_sent": packet.get("total_sent", np.nan),
        "total_received": packet.get("total_received", np.nan),
        "empirical_loss_rate": packet.get("empirical_loss_rate", np.nan),
        "avg_delay": packet.get("average_delay", np.nan),
        "max_delay": packet.get("max_delay", np.nan),
        "mean_buffer_age": metrics.get("mean_buffer_age", np.nan),
        "p95_buffer_age": metrics.get("p95_buffer_age", np.nan),
        "max_buffer_age": metrics.get("max_buffer_age", np.nan),
        "neighbor_est_zoh_pos_rmse": metrics.get("neighbor_est_zoh_pos_rmse", np.nan),
        "neighbor_est_pred_pos_rmse": metrics.get("neighbor_est_pred_pos_rmse", np.nan),
        "neighbor_est_zoh_pos_p95": metrics.get("neighbor_est_zoh_pos_p95", np.nan),
        "neighbor_est_pred_pos_p95": metrics.get("neighbor_est_pred_pos_p95", np.nan),
        "neighbor_est_zoh_heading_rmse": metrics.get("neighbor_est_zoh_heading_rmse", np.nan),
        "neighbor_est_pred_heading_rmse": metrics.get("neighbor_est_pred_heading_rmse", np.nan),
        "tau_u_saturation_ratio": metrics.get("tau_u_saturation_ratio", np.nan),
        "tau_r_saturation_ratio": metrics.get("tau_r_saturation_ratio", np.nan),
        "control_saturation_ratio": metrics.get("control_saturation_ratio", np.nan),
        "success_flag": flag,
    }


def write_csv(path: Path, rows: list[dict], fields: list[str]) -> None:
    """Write rows to CSV."""
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def aggregate_rows(rows: list[dict]) -> list[dict]:
    """Aggregate mean/std by method, p_loss, tau_max, and sigma."""
    grouped: dict[tuple, list[dict]] = defaultdict(list)
    for row in rows:
        grouped[(row["method"], row["p_loss"], row["tau_max"], row["sigma"])].append(row)
    out = []
    for (method, p_loss, tau_max, sigma), items in sorted(grouped.items(), key=lambda x: (x[0][3], x[0][1], x[0][2], x[0][0])):
        agg = {"method": method, "p_loss": p_loss, "tau_max": tau_max, "sigma": sigma, "n": len(items)}
        for field in AGG_FIELDS:
            values = np.asarray([float(item[field]) for item in items], dtype=float)
            agg[f"{field}_mean"] = float(np.nanmean(values))
            agg[f"{field}_std"] = float(np.nanstd(values, ddof=1)) if len(values) > 1 else 0.0
        out.append(agg)
    return out


def mean_rows(rows: list[dict], sigma: float, p_loss: float, method: str) -> list[dict]:
    """Return mean rows by tau_max for a given sigma, p_loss, method."""
    out = []
    for tau in TAU_MAX_LIST:
        vals = [row for row in rows if row["sigma"] == sigma and row["p_loss"] == p_loss and row["method"] == method and row["tau_max"] == tau]
        if vals:
            out.append({"tau_max": tau, **{field: float(np.nanmean([v[field] for v in vals])) for field in AGG_FIELDS if field in vals[0]}})
    return out


def save_fig(fig, path: Path) -> None:
    """Save and close a matplotlib figure."""
    fig.savefig(path, bbox_inches="tight")
    plt.close(fig)


def plot_metric_vs_tau(rows: list[dict], sigma: float, metric: str, path: Path) -> None:
    """Plot one formation metric against tau_max for a fixed sigma."""
    fig, axes = plt.subplots(1, 2, figsize=(7.2, 3.1), sharey=True)
    for ax, p_loss in zip(axes, P_LOSS_LIST):
        for method in METHODS:
            data = mean_rows(rows, sigma, p_loss, method)
            ax.plot(
                [item["tau_max"] for item in data],
                [item[metric] for item in data],
                marker="o",
                lw=1.2,
                color=COLORS[method],
                label=LABELS[method],
            )
        ax.set_title(f"p_loss={p_loss:.2f}, sigma={sigma:.2f}")
        ax.set_xlabel("tau_max (s)")
        ax.grid(True, alpha=0.25)
    axes[0].set_ylabel(metric)
    axes[1].legend(loc="best")
    save_fig(fig, path)


def plot_neighbor_estimation(rows: list[dict], path: Path) -> None:
    """Plot ZOH and predictor neighbor-position RMSE versus delay."""
    fig, axes = plt.subplots(1, 2, figsize=(7.2, 3.1), sharey=True)
    for ax, sigma in zip(axes, SIGMA_LIST):
        for p_loss, ls in zip(P_LOSS_LIST, ["-", "--"]):
            data = [row for row in rows if row["method"] == "predictor" and row["sigma"] == sigma and row["p_loss"] == p_loss]
            tau_vals = sorted({row["tau_max"] for row in data})
            zoh = [np.nanmean([row["neighbor_est_zoh_pos_rmse"] for row in data if row["tau_max"] == tau]) for tau in tau_vals]
            pred = [np.nanmean([row["neighbor_est_pred_pos_rmse"] for row in data if row["tau_max"] == tau]) for tau in tau_vals]
            ax.plot(tau_vals, zoh, ls=ls, marker="o", color="#4C78A8", label=f"ZOH p={p_loss:.2f}")
            ax.plot(tau_vals, pred, ls=ls, marker="s", color="#54A24B", label=f"Pred p={p_loss:.2f}")
        ax.set_title(f"sigma={sigma:.2f}")
        ax.set_xlabel("tau_max (s)")
        ax.grid(True, alpha=0.25)
    axes[0].set_ylabel("Position-estimation RMSE (m)")
    axes[1].legend(fontsize=6)
    save_fig(fig, path)


def plot_buffer_age(rows: list[dict], path: Path) -> None:
    """Plot mean and p95 buffer age versus delay."""
    fig, axes = plt.subplots(1, 2, figsize=(7.2, 3.1), sharey=True)
    for ax, sigma in zip(axes, SIGMA_LIST):
        for p_loss, ls in zip(P_LOSS_LIST, ["-", "--"]):
            data = [row for row in rows if row["method"] == "predictor" and row["sigma"] == sigma and row["p_loss"] == p_loss]
            tau_vals = sorted({row["tau_max"] for row in data})
            mean_age = [np.nanmean([row["mean_buffer_age"] for row in data if row["tau_max"] == tau]) for tau in tau_vals]
            p95_age = [np.nanmean([row["p95_buffer_age"] for row in data if row["tau_max"] == tau]) for tau in tau_vals]
            ax.plot(tau_vals, mean_age, ls=ls, marker="o", color="#4C78A8", label=f"Mean p={p_loss:.2f}")
            ax.plot(tau_vals, p95_age, ls=ls, marker="s", color="#E45756", label=f"P95 p={p_loss:.2f}")
        ax.set_title(f"sigma={sigma:.2f}")
        ax.set_xlabel("tau_max (s)")
        ax.grid(True, alpha=0.25)
    axes[0].set_ylabel("Buffer age (s)")
    axes[1].legend(fontsize=6)
    save_fig(fig, path)


def plot_ess_vs_buffer_age(rows: list[dict], path: Path) -> None:
    """Scatter E_ss versus p95 buffer age."""
    fig, ax = plt.subplots(figsize=(5.2, 3.6))
    for method in METHODS:
        data = [row for row in rows if row["method"] == method]
        ax.scatter(
            [row["p95_buffer_age"] for row in data],
            [row["E_ss"] for row in data],
            s=18,
            alpha=0.75,
            color=COLORS[method],
            label=LABELS[method],
        )
    ax.set_xlabel("P95 buffer age (s)")
    ax.set_ylabel("E_ss (m)")
    ax.set_title("Tracking error versus stale-packet age")
    ax.legend()
    save_fig(fig, path)


def win_rates(rows: list[dict]) -> list[dict]:
    """Compute predictor and capped-predictor win rates over matched combinations."""
    by_key = {(row["seed"], row["p_loss"], row["tau_max"], row["sigma"], row["method"]): row for row in rows}
    out = []
    for challenger in ["predictor", "predictor_capped"]:
        ess_wins = 0
        erms_wins = 0
        total = 0
        for seed in SEED_LIST:
            for p_loss in P_LOSS_LIST:
                for tau in TAU_MAX_LIST:
                    for sigma in SIGMA_LIST:
                        zoh = by_key.get((seed, p_loss, tau, sigma, "zoh"))
                        chal = by_key.get((seed, p_loss, tau, sigma, challenger))
                        if not zoh or not chal:
                            continue
                        total += 1
                        ess_wins += int(chal["E_ss"] < zoh["E_ss"])
                        erms_wins += int(chal["E_RMS"] < zoh["E_RMS"])
        out.append(
            {
                "method": challenger,
                "E_ss_win_rate": ess_wins / total if total else np.nan,
                "E_RMS_win_rate": erms_wins / total if total else np.nan,
                "n": total,
            }
        )
    return out


def plot_win_rate(rows: list[dict], path: Path) -> None:
    """Plot win rates against ZOH."""
    wins = win_rates(rows)
    x = np.arange(len(wins))
    fig, ax = plt.subplots(figsize=(4.8, 3.0))
    ax.bar(x - 0.18, [row["E_ss_win_rate"] for row in wins], width=0.36, color="#4C78A8", label="E_ss")
    ax.bar(x + 0.18, [row["E_RMS_win_rate"] for row in wins], width=0.36, color="#54A24B", label="E_RMS")
    ax.set_xticks(x)
    ax.set_xticklabels([LABELS[row["method"]] for row in wins], rotation=15, ha="right")
    ax.set_ylabel("Win rate versus ZOH")
    ax.set_ylim(0, 1)
    ax.legend()
    save_fig(fig, path)


def make_figures(rows: list[dict], out_dir: Path) -> None:
    """Generate all predictor-ablation figures."""
    fig_dir = ensure_dir(out_dir / "figures")
    plot_metric_vs_tau(rows, 0.01, "E_ss", fig_dir / "E_ss_vs_tau_max_sigma001.png")
    plot_metric_vs_tau(rows, 0.01, "E_RMS", fig_dir / "E_RMS_vs_tau_max_sigma001.png")
    plot_metric_vs_tau(rows, 0.03, "E_ss", fig_dir / "E_ss_vs_tau_max_sigma003.png")
    plot_metric_vs_tau(rows, 0.03, "E_RMS", fig_dir / "E_RMS_vs_tau_max_sigma003.png")
    plot_neighbor_estimation(rows, fig_dir / "neighbor_estimation_rmse_vs_tau_max.png")
    plot_buffer_age(rows, fig_dir / "buffer_age_vs_tau_max.png")
    plot_ess_vs_buffer_age(rows, fig_dir / "E_ss_vs_buffer_age.png")
    plot_win_rate(rows, fig_dir / "predictor_win_rate.png")


def md_table(rows: list[dict], fields: list[str], digits: int = 3, max_rows: int | None = None) -> str:
    """Create a Markdown table."""
    if max_rows is not None:
        rows = rows[:max_rows]
    lines = ["| " + " | ".join(fields) + " |", "| " + " | ".join(["---"] * len(fields)) + " |"]
    for row in rows:
        values = []
        for field in fields:
            value = row.get(field, "")
            if isinstance(value, float):
                values.append(f"{value:.{digits}f}")
            else:
                values.append(str(value))
        lines.append("| " + " | ".join(values) + " |")
    return "\n".join(lines)


def method_overall_summary(rows: list[dict]) -> list[dict]:
    """Overall method mean/std summary."""
    out = []
    for method in METHODS:
        items = [row for row in rows if row["method"] == method]
        summary = {"method": method, "n": len(items)}
        for field in ["E_RMS", "E_ss", "J_tau", "CSR_edge", "mean_buffer_age", "p95_buffer_age", "neighbor_est_zoh_pos_rmse", "neighbor_est_pred_pos_rmse", "control_saturation_ratio"]:
            vals = np.asarray([row[field] for row in items], dtype=float)
            summary[f"{field}_mean"] = float(np.nanmean(vals))
            summary[f"{field}_std"] = float(np.nanstd(vals, ddof=1)) if len(vals) > 1 else 0.0
        out.append(summary)
    return out


def report_recommendation(rows: list[dict]) -> str:
    """Return paper-claim recommendation text from win rates."""
    wins = {row["method"]: row for row in win_rates(rows)}
    pred = wins["predictor"]
    capped = wins["predictor_capped"]
    if pred["E_ss_win_rate"] > 0.6 and pred["E_RMS_win_rate"] > 0.6:
        return "A: timestamp predictor improves most large-delay cases and can be treated as a main innovation candidate."
    if pred["E_RMS_win_rate"] > 0.6:
        return "B: timestamp predictor mainly improves transient/global error or control effort; avoid claiming a consistent steady-state-error reduction."
    if capped["E_ss_win_rate"] > pred["E_ss_win_rate"] or capped["E_RMS_win_rate"] > pred["E_RMS_win_rate"]:
        return "C: age-capped predictor is more stable than raw predictor; consider promoting capped prediction in the next proposed method."
    return "D: raw timestamp prediction is not robustly better than ZOH in this sweep; do not make it a primary innovation claim yet."


def make_report(rows: list[dict], agg_rows: list[dict], out_dir: Path, base_config: dict) -> None:
    """Write predictor_ablation_report.md."""
    overall = method_overall_summary(rows)
    wins = win_rates(rows)
    sigma_summary = []
    for sigma in SIGMA_LIST:
        for method in METHODS:
            items = [row for row in rows if row["sigma"] == sigma and row["method"] == method]
            sigma_summary.append(
                {
                    "sigma": sigma,
                    "method": method,
                    "E_RMS_mean": float(np.nanmean([row["E_RMS"] for row in items])),
                    "E_ss_mean": float(np.nanmean([row["E_ss"] for row in items])),
                    "p95_buffer_age_mean": float(np.nanmean([row["p95_buffer_age"] for row in items])),
                    "CSR_edge_mean": float(np.nanmean([row["CSR_edge"] for row in items])),
                }
            )

    text = f"""# Predictor Ablation Report

## 1. Purpose

This experiment tests whether timestamp-based packet prediction is a defensible delay-compensation claim for the USV formation simulation platform. It compares ZOH, raw timestamp prediction, and age-capped timestamp prediction under matched initial states, leader trajectory, topology, disturbance, packet-loss seed, and edge-local delay/loss sequence.

## 2. Experimental Setup

- `seed_list = {SEED_LIST}`
- `p_loss_list = {P_LOSS_LIST}`
- `tau_max_list = {TAU_MAX_LIST}`
- `sigma_list = {SIGMA_LIST}`
- methods: `zoh`, `predictor`, `predictor_capped`
- `prediction_age_cap = {AGE_CAP} s`
- `leader_velocity_mode = {base_config.get("leader", {}).get("leader_velocity_mode", "global_reference")}`

`global_reference` means the leader reference trajectory and its velocity are available to all agents as a known reference. `networked_leader` would require leader information to pass through the receive buffer; this run only records the mode and does not switch behavior.

## 3. Summary Table

{md_table(overall, ["method", "n", "E_RMS_mean", "E_RMS_std", "E_ss_mean", "E_ss_std", "J_tau_mean", "J_tau_std", "CSR_edge_mean", "mean_buffer_age_mean", "p95_buffer_age_mean"], digits=3)}

## 4. Does Predictor Improve Neighbor State Estimation?

The neighbor-estimation diagnostics compare ZOH and raw timestamp prediction offline, using only quantized packet state and timestamps. These diagnostics do not feed back into the controller.

{md_table(overall, ["method", "neighbor_est_zoh_pos_rmse_mean", "neighbor_est_zoh_pos_rmse_std", "neighbor_est_pred_pos_rmse_mean", "neighbor_est_pred_pos_rmse_std"], digits=3)}

## 5. Does Predictor Improve Formation Performance?

Win rates versus ZOH:

{md_table(wins, ["method", "E_ss_win_rate", "E_RMS_win_rate", "n"], digits=3)}

## 6. Impact of Packet Age

{md_table(overall, ["method", "mean_buffer_age_mean", "mean_buffer_age_std", "p95_buffer_age_mean", "p95_buffer_age_std"], digits=3)}

The figures `buffer_age_vs_tau_max.png` and `E_ss_vs_buffer_age.png` should be used to identify where stale packets begin to dominate tracking performance.

## 7. Effect of Trigger Threshold

{md_table(sigma_summary, ["sigma", "method", "E_RMS_mean", "E_ss_mean", "p95_buffer_age_mean", "CSR_edge_mean"], digits=3)}

Lower `sigma=0.01` should reduce packet age at the cost of lower communication saving. If predictor performance improves mainly at `sigma=0.01`, the current `CSR≈0.99` setting is likely too sparse for a clean predictor claim.

## 8. Capped Predictor Diagnostic

The capped predictor uses `delta_t_eff = min(current_time - packet.send_time, {AGE_CAP})`. If it improves the win rates or lowers `E_ss` at high `tau_max`, the next proposed method should consider age-capped prediction rather than unbounded extrapolation.

## 9. Paper Claim Recommendation

{report_recommendation(rows)}

## 10. Next Step

Use this ablation to choose one path:

- tune `sigma` if packet age is the main failure mode;
- promote `predictor_capped` if it dominates raw prediction;
- otherwise keep latest-successful-packet robust event-triggering as the primary communication claim and describe timestamp prediction as a diagnostic or secondary enhancement.
"""
    (out_dir / "predictor_ablation_report.md").write_text(text, encoding="utf-8")


def run_ablation(config_path: Path, out_dir: Path, project_root: Path) -> None:
    """Run the full predictor ablation sweep."""
    base_config = load_yaml(config_path)
    out_dir = ensure_dir(out_dir)
    raw_root = ensure_dir(out_dir / "raw_runs")
    rows = []
    total = len(SEED_LIST) * len(P_LOSS_LIST) * len(TAU_MAX_LIST) * len(SIGMA_LIST) * len(METHODS)
    run_idx = 0
    for seed in SEED_LIST:
        for p_loss in P_LOSS_LIST:
            for tau_max in TAU_MAX_LIST:
                for sigma in SIGMA_LIST:
                    for method in METHODS:
                        run_idx += 1
                        cfg = make_config(base_config, seed, p_loss, tau_max, sigma, method)
                        name = run_name(seed, p_loss, tau_max, sigma, method)
                        run_dir = ensure_dir(raw_root / name)
                        print(f"[{run_idx}/{total}] {name}")
                        result = run_simulation(cfg)
                        metrics = compute_metrics(result, cfg)
                        flag = success_flag(result, metrics)
                        save_yaml(cfg, run_dir / "config.yaml")
                        save_metrics(metrics, run_dir)
                        save_result_arrays(result, run_dir)
                        rows.append(row_from_metrics(method, seed, p_loss, tau_max, sigma, metrics, flag))

    write_csv(out_dir / "predictor_ablation_metrics.csv", rows, METRIC_FIELDS)
    agg_rows = aggregate_rows(rows)
    agg_fields = ["method", "p_loss", "tau_max", "sigma", "n"]
    for field in AGG_FIELDS:
        agg_fields.extend([f"{field}_mean", f"{field}_std"])
    write_csv(out_dir / "predictor_ablation_mean_std.csv", agg_rows, agg_fields)
    make_figures(rows, out_dir)
    make_report(rows, agg_rows, out_dir, base_config)


def main() -> None:
    """Command-line entry point."""
    parser = argparse.ArgumentParser(description="Run ZOH vs predictor ablation study.")
    parser.add_argument("--config", default="configs/default.yaml")
    parser.add_argument("--out", default="results/predictor_ablation")
    args = parser.parse_args()
    project_root = Path.cwd()
    config_path = Path(args.config)
    if not config_path.is_absolute():
        config_path = project_root / config_path
    out_dir = Path(args.out)
    if not out_dir.is_absolute():
        out_dir = project_root / out_dir
    run_ablation(config_path, out_dir, project_root)
    print(f"Predictor ablation saved to {out_dir}")


if __name__ == "__main__":
    main()
