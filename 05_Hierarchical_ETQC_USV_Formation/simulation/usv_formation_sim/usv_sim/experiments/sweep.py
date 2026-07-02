"""Two-dimensional stress sweep for packet loss and delay."""

from __future__ import annotations

import argparse
import csv
from copy import deepcopy
from pathlib import Path

from usv_sim.experiments.baselines import apply_method
from usv_sim.experiments.scenarios import run_simulation
from usv_sim.utils.logger import ensure_dir, flatten_metrics, load_yaml
from usv_sim.utils.metrics import compute_metrics
from usv_sim.utils.plotting import plot_stress_heatmap


def run_sweep(config: dict, project_root: str | Path) -> Path:
    """Run proposed method across p_loss and tau_max grids."""
    root = Path(project_root)
    out_dir = ensure_dir(root / "results" / f"{config.get('experiment_name', 'stress_test')}_sweep")
    p_loss_list = config.get("sweep", {}).get("p_loss_list", [0.0, 0.05, 0.15, 0.30, 0.40])
    tau_max_list = config.get("sweep", {}).get("tau_max_list", [0.0, 0.1, 0.3, 0.5, 1.0])

    rows = []
    for p_loss in p_loss_list:
        for tau_max in tau_max_list:
            cfg = apply_method(deepcopy(config), "proposed")
            cfg["network"]["p_loss"] = float(p_loss)
            cfg["network"]["tau_max"] = float(tau_max)
            result = run_simulation(cfg)
            metrics = compute_metrics(result, cfg)
            flat = flatten_metrics(metrics)
            flat["p_loss"] = float(p_loss)
            flat["tau_max"] = float(tau_max)
            rows.append(flat)
            print(f"sweep p_loss={p_loss:.2f}, tau_max={tau_max:.2f}: E_RMS={metrics['E_RMS']:.3f}")

    csv_path = out_dir / "sweep_metrics.csv"
    fieldnames = sorted({key for row in rows for key in row.keys()})
    with csv_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

    plot_stress_heatmap(csv_path, out_dir / "stress_heatmap.png", value_key="E_RMS")
    return out_dir


def main() -> None:
    """Command-line entry point for python -m usv_sim.experiments.sweep."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/stress_test.yaml")
    args = parser.parse_args()
    project_root = Path.cwd()
    config = load_yaml(project_root / args.config)
    out_dir = run_sweep(config, project_root)
    print(f"Sweep results saved to {out_dir}")


if __name__ == "__main__":
    main()
