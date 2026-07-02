"""Run all main baseline/proposed/ablation methods."""

from __future__ import annotations

import argparse
import csv
from pathlib import Path

from usv_sim.experiments.baselines import RUN_ALL_METHODS
from usv_sim.experiments.scenarios import run_experiment
from usv_sim.utils.logger import ensure_dir, flatten_metrics, load_yaml
from usv_sim.utils.plotting import plot_comparison_bar


def main() -> None:
    """Run the main comparison suite and save a summary table."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/default.yaml")
    parser.add_argument("--no-plots", action="store_true", help="Skip per-method figures.")
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    config = load_yaml(project_root / args.config)
    summary_dir = ensure_dir(project_root / "results" / f"{config.get('experiment_name', 'default')}_comparison")
    metrics_by_method = {}
    rows = []

    for method in RUN_ALL_METHODS:
        print(f"Running {method}...")
        _, metrics, output_dir = run_experiment(
            base_config=config,
            method=method,
            project_root=project_root,
            make_plots=not args.no_plots,
        )
        metrics_by_method[method] = metrics
        flat = flatten_metrics(metrics)
        flat["method"] = method
        flat["output_dir"] = str(output_dir)
        rows.append(flat)
        print(f"  E_RMS={metrics['E_RMS']:.4f}, CSR_edge={metrics['CSR_edge']:.3f}")

    csv_path = summary_dir / "comparison_metrics.csv"
    fieldnames = sorted({key for row in rows for key in row.keys()})
    with csv_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

    plot_comparison_bar(metrics_by_method, summary_dir / "comparison_bar_metrics.png")
    print(f"Comparison results saved to {summary_dir}")


if __name__ == "__main__":
    main()
