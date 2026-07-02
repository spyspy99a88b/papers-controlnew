"""Command-line entry point for one USV formation experiment."""

from __future__ import annotations

import argparse
from pathlib import Path

from usv_sim.experiments.scenarios import run_experiment
from usv_sim.utils.logger import load_yaml


def main() -> None:
    """Run one configured experiment."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", default="configs/default.yaml", help="Path to YAML config relative to project root.")
    parser.add_argument("--method", default="proposed", help="Method name or M0/M1/... alias.")
    parser.add_argument("--no-plots", action="store_true", help="Skip figure generation.")
    args = parser.parse_args()

    project_root = Path(__file__).resolve().parent
    config = load_yaml(project_root / args.config)
    _, metrics, output_dir = run_experiment(
        base_config=config,
        method=args.method,
        project_root=project_root,
        make_plots=not args.no_plots,
    )
    print(f"Saved results to {output_dir}")
    print(
        "Metrics: "
        f"E_RMS={metrics['E_RMS']:.4f}, "
        f"E_ss={metrics['E_ss']:.4f}, "
        f"E_max={metrics['E_max']:.4f}, "
        f"CSR_edge={metrics['CSR_edge']:.3f}, "
        f"J_tau={metrics['J_tau']:.2f}"
    )


if __name__ == "__main__":
    main()
