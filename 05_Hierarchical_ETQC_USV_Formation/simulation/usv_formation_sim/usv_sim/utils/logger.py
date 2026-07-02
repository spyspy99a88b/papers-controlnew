"""File I/O helpers for reproducible experiments."""

from __future__ import annotations

import csv
import json
from pathlib import Path

import numpy as np
import yaml


def load_yaml(path: str | Path) -> dict:
    """Load a YAML configuration file."""
    with Path(path).open("r", encoding="utf-8") as f:
        return yaml.safe_load(f)


def save_yaml(data: dict, path: str | Path) -> None:
    """Save a YAML configuration file."""
    with Path(path).open("w", encoding="utf-8") as f:
        yaml.safe_dump(data, f, sort_keys=False)


def ensure_dir(path: str | Path) -> Path:
    """Create a directory if needed and return it as a Path."""
    p = Path(path)
    p.mkdir(parents=True, exist_ok=True)
    return p


def save_metrics(metrics: dict, output_dir: str | Path) -> None:
    """Save metrics as JSON and single-row CSV."""
    output_dir = ensure_dir(output_dir)
    json_path = output_dir / "metrics.json"
    csv_path = output_dir / "metrics.csv"
    with json_path.open("w", encoding="utf-8") as f:
        json.dump(metrics, f, indent=2)

    flat = flatten_metrics(metrics)
    with csv_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(flat.keys()))
        writer.writeheader()
        writer.writerow(flat)


def flatten_metrics(metrics: dict, prefix: str = "") -> dict:
    """Flatten nested metrics for CSV export."""
    flat = {}
    for key, value in metrics.items():
        name = f"{prefix}{key}" if not prefix else f"{prefix}.{key}"
        if isinstance(value, dict):
            flat.update(flatten_metrics(value, name))
        elif isinstance(value, (list, tuple)):
            flat[name] = json.dumps(value)
        elif isinstance(value, np.generic):
            flat[name] = value.item()
        else:
            flat[name] = value
    return flat
