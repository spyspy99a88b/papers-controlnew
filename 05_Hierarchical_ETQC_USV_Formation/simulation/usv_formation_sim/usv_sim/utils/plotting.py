"""Matplotlib plotting utilities for paper-oriented simulation diagnostics."""

from __future__ import annotations

import csv
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np

from usv_sim.control.formation_error import desired_positions
from usv_sim.utils.logger import ensure_dir


mpl.rcParams.update(
    {
        "font.family": "sans-serif",
        "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans", "sans-serif"],
        "font.size": 8,
        "axes.spines.right": False,
        "axes.spines.top": False,
        "axes.linewidth": 0.8,
        "legend.frameon": False,
        "figure.dpi": 120,
        "savefig.dpi": 300,
    }
)

COLORS = ["#4C78A8", "#F58518", "#54A24B", "#B279A2"]


def save_png(fig, path: str | Path) -> None:
    """Save and close a figure as PNG."""
    fig.savefig(path, bbox_inches="tight")
    plt.close(fig)


def plot_all(result: dict, metrics: dict, config: dict, output_dir: str | Path) -> None:
    """Generate all per-experiment figures."""
    fig_dir = ensure_dir(Path(output_dir) / "figures")
    plot_trajectory(result, config, fig_dir / "trajectory.png")
    plot_formation_errors(result, fig_dir / "formation_errors.png")
    plot_heading_errors(result, fig_dir / "heading_errors.png")
    plot_controls(result, fig_dir / "controls.png")
    plot_event_raster(result, fig_dir / "event_raster.png")
    plot_communication_counts(result, metrics, fig_dir / "communication_counts.png")
    plot_packet_loss_delay(result, fig_dir / "packet_loss_delay.png")
    plot_disturbance_estimation(result, config, fig_dir / "disturbance_estimation.png")


def plot_trajectory(result: dict, config: dict, path: str | Path) -> None:
    """Plot leader and follower trajectories with formation snapshots."""
    t = result["t"]
    states = result["states"]
    leader = result["leader_states"]
    offsets = result["offsets"]
    period = float(config.get("plotting", {}).get("snapshot_period", 50.0))

    fig, ax = plt.subplots(figsize=(6.6, 4.4))
    ax.plot(leader[:, 0], leader[:, 1], "k--", lw=1.5, label="Leader")
    for i in range(states.shape[1]):
        ax.plot(states[:, i, 0], states[:, i, 1], color=COLORS[i], lw=1.3, label=f"USV{i+1}")
        ax.scatter(states[0, i, 0], states[0, i, 1], color=COLORS[i], s=18, marker="o")
        ax.scatter(states[-1, i, 0], states[-1, i, 1], color=COLORS[i], s=28, marker="s")

    snapshot_times = np.arange(0.0, t[-1] + 1e-9, period)
    for ts in snapshot_times:
        idx = int(np.argmin(np.abs(t - ts)))
        pts = states[idx, :, :2]
        des = desired_positions(leader[idx, :3], offsets)
        ax.plot(des[:, 0], des[:, 1], color="0.75", lw=0.8, ls=":")
        ax.scatter(pts[:, 0], pts[:, 1], s=10, color="0.25", alpha=0.5)

    ax.set_xlabel("x (m)")
    ax.set_ylabel("y (m)")
    ax.set_aspect("equal", adjustable="box")
    ax.legend(ncol=3, loc="best")
    ax.set_title("Formation trajectories")
    save_png(fig, path)


def plot_formation_errors(result: dict, path: str | Path) -> None:
    """Plot formation-error norms."""
    t = result["t"][:-1]
    err = np.linalg.norm(result["formation_errors"], axis=2)
    fig, ax = plt.subplots(figsize=(6.4, 3.2))
    for i in range(err.shape[1]):
        ax.plot(t, err[:, i], color=COLORS[i], lw=1.2, label=f"USV{i+1}")
    ax.set_xlabel("Time (s)")
    ax.set_ylabel(r"$\|e_{p,i}\|$ (m)")
    ax.set_title("Distributed formation errors")
    ax.legend(ncol=4)
    save_png(fig, path)


def plot_heading_errors(result: dict, path: str | Path) -> None:
    """Plot heading errors."""
    t = result["t"][:-1]
    data = result["heading_errors"]
    fig, ax = plt.subplots(figsize=(6.4, 3.2))
    for i in range(data.shape[1]):
        ax.plot(t, data[:, i], color=COLORS[i], lw=1.0, label=f"USV{i+1}")
    ax.set_xlabel("Time (s)")
    ax.set_ylabel("Heading error (rad)")
    ax.set_title("Heading tracking errors")
    ax.legend(ncol=4)
    save_png(fig, path)


def plot_controls(result: dict, path: str | Path) -> None:
    """Plot saturated surge and yaw inputs."""
    t = result["t"][:-1]
    controls = result["controls"]
    fig, axes = plt.subplots(2, 1, figsize=(6.4, 4.6), sharex=True)
    for i in range(controls.shape[1]):
        axes[0].plot(t, controls[:, i, 0], color=COLORS[i], lw=1.0, label=f"USV{i+1}")
        axes[1].plot(t, controls[:, i, 1], color=COLORS[i], lw=1.0)
    axes[0].set_ylabel(r"$\tau_u$ (N)")
    axes[1].set_ylabel(r"$\tau_r$ (Nm)")
    axes[1].set_xlabel("Time (s)")
    axes[0].set_title("Control inputs")
    axes[0].legend(ncol=4)
    save_png(fig, path)


def plot_event_raster(result: dict, path: str | Path) -> None:
    """Plot node-level event-triggering raster."""
    events = result["event_times"]
    fig, ax = plt.subplots(figsize=(6.4, 2.8))
    for node, times in events.items():
        label = "Leader" if int(node) == 0 else f"USV{node}"
        y = np.full(len(times), int(node), dtype=float)
        ax.scatter(times, y, s=6, label=label)
    ax.set_xlabel("Time (s)")
    ax.set_ylabel("Node")
    ax.set_yticks(sorted(int(k) for k in events.keys()))
    ax.set_title("Event-triggering raster")
    ax.legend(ncol=5, loc="upper right")
    save_png(fig, path)


def plot_communication_counts(result: dict, metrics: dict, path: str | Path) -> None:
    """Compare triggered edge packets with periodic edge packets."""
    counts = result["edge_sent_counts"]
    labels = list(counts.keys())
    values = np.array([counts[k] for k in labels], dtype=float)
    periodic = np.full_like(values, result["n_event_checks"], dtype=float)
    x = np.arange(len(labels))
    fig, ax = plt.subplots(figsize=(6.4, 3.2))
    ax.bar(x - 0.18, values, width=0.36, color="#4C78A8", label="Triggered")
    ax.bar(x + 0.18, periodic, width=0.36, color="0.75", label="Periodic")
    ax.set_xticks(x)
    ax.set_xticklabels(labels)
    ax.set_ylabel("Packets")
    ax.set_title(f"Communication counts, edge CSR={metrics['CSR_edge']:.2f}")
    ax.legend()
    save_png(fig, path)


def plot_packet_loss_delay(result: dict, path: str | Path) -> None:
    """Plot packet-loss flags and delay distribution."""
    loss = result["loss_history"]
    delays = result["delay_history"]
    fig, axes = plt.subplots(1, 2, figsize=(7.0, 3.0))
    if loss.size:
        axes[0].scatter(loss[:, 0], loss[:, 3], s=5, color="#D95F02")
    axes[0].set_xlabel("Time (s)")
    axes[0].set_ylabel("Lost flag")
    axes[0].set_title("Packet loss samples")
    if delays.size:
        axes[1].hist(delays[:, 2], bins=24, color="#4C78A8", alpha=0.85)
    axes[1].set_xlabel("Delay (s)")
    axes[1].set_ylabel("Count")
    axes[1].set_title("Received packet delays")
    save_png(fig, path)


def plot_disturbance_estimation(result: dict, config: dict, path: str | Path) -> None:
    """Plot true and estimated surge/yaw disturbances for USV1."""
    t = result["t"][:-1]
    true_d = result["disturbances"][:, 0, :]
    d_hat = result["d_hat"][:, 0, :]
    use_eso = bool(config.get("control", {}).get("use_eso", False))
    fig, axes = plt.subplots(2, 1, figsize=(6.4, 4.2), sharex=True)
    axes[0].plot(t, true_d[:, 0], color="0.2", lw=1.2, label="True")
    axes[1].plot(t, true_d[:, 2], color="0.2", lw=1.2, label="True")
    if use_eso:
        axes[0].plot(t, d_hat[:, 0], color="#4C78A8", lw=1.0, label="ESO")
        axes[1].plot(t, d_hat[:, 1], color="#4C78A8", lw=1.0, label="ESO")
    else:
        axes[0].text(0.5, 0.75, "ESO off", transform=axes[0].transAxes, ha="center")
        axes[1].text(0.5, 0.75, "ESO off", transform=axes[1].transAxes, ha="center")
    axes[0].set_ylabel(r"$d_u$")
    axes[1].set_ylabel(r"$d_r$")
    axes[1].set_xlabel("Time (s)")
    axes[0].set_title("Disturbance estimation, USV1")
    axes[0].legend()
    save_png(fig, path)


def plot_comparison_bar(metrics_by_method: dict[str, dict], path: str | Path) -> None:
    """Plot comparison bars for the main methods."""
    methods = list(metrics_by_method.keys())
    keys = ["E_RMS", "E_ss", "CSR_edge", "J_tau"]
    fig, axes = plt.subplots(1, len(keys), figsize=(10.0, 3.0))
    for ax, key in zip(axes, keys):
        vals = [metrics_by_method[m][key] for m in methods]
        ax.bar(np.arange(len(methods)), vals, color="#4C78A8")
        ax.set_title(key)
        ax.set_xticks(np.arange(len(methods)))
        ax.set_xticklabels(methods, rotation=35, ha="right")
    save_png(fig, path)


def plot_stress_heatmap(csv_path: str | Path, output_path: str | Path, value_key: str = "E_RMS") -> None:
    """Create a stress-test heatmap from sweep_metrics.csv."""
    rows = []
    with Path(csv_path).open("r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            rows.append(row)
    p_vals = sorted({float(r["p_loss"]) for r in rows})
    tau_vals = sorted({float(r["tau_max"]) for r in rows})
    grid = np.full((len(tau_vals), len(p_vals)), np.nan)
    for r in rows:
        i = tau_vals.index(float(r["tau_max"]))
        j = p_vals.index(float(r["p_loss"]))
        grid[i, j] = float(r[value_key])

    fig, ax = plt.subplots(figsize=(5.8, 4.2))
    im = ax.imshow(grid, origin="lower", cmap="viridis", aspect="auto")
    ax.set_xticks(np.arange(len(p_vals)))
    ax.set_xticklabels([f"{v:.2f}" for v in p_vals])
    ax.set_yticks(np.arange(len(tau_vals)))
    ax.set_yticklabels([f"{v:.1f}" for v in tau_vals])
    ax.set_xlabel("Packet-loss probability")
    ax.set_ylabel("Maximum delay (s)")
    ax.set_title(f"Stress sweep heatmap: {value_key}")
    fig.colorbar(im, ax=ax, label=value_key)
    save_png(fig, output_path)
