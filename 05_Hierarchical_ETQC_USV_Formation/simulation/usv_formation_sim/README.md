# USV Formation Simulation Platform

Python simulation platform for:

`Hierarchical Event-Triggered Robust Formation Control of Underactuated USVs Under Quantized, Delayed, and Lossy Communication`

This is the first reproducible simulation platform, not the final theorem-level controller. The default scenario is a Ning-style / Automatica-style engineering baseline. It is not an exact reproduction of a specific paper unless paper-specific parameters are explicitly supplied later.

## Setup

```powershell
pip install -r requirements.txt
```

## Quick Test

Validate the USV model and baseline formation controller under ideal communication:

```powershell
python main.py --config configs/quick_test.yaml --method debug_ideal
```

## Main Proposed Simulation

Run the proposed first-version platform:

```powershell
python main.py --config configs/default.yaml --method proposed
```

This enables event-triggered quantized state packets, packet loss, bounded delay, timestamped predictor compensation, and ESO.

The ESO structure follows the first-version equations in the manuscript scaffold. The class fallback is the conservative `l2=20` value, while the supplied default/stress configs use `l2=250` as a tuned simulation-platform value for this engineering controller.

## Run All Main Methods

```powershell
python run_all.py --config configs/default.yaml
```

Methods:

- `debug_ideal`: ideal continuous communication, no quantization, no loss, no delay, no ESO.
- `baseline_quantized_etm_zoh`: event-triggered quantized communication using stale zero-order-hold packets, ESO off.
- `proposed`: event-triggered quantized communication with packet loss, bounded delay, timestamped predictor, and ESO.
- `no_eso`: proposed network stack with ESO off.
- `periodic_comm`: every node transmits every checking instant, predictor and ESO on.
- `no_predictor`: proposed stack but stale zero-order-hold packets replace predictor compensation.

Aliases `M0_debug_ideal` through `M5_no_predictor` are also accepted.

## Stress Sweep

```powershell
python -m usv_sim.experiments.sweep --config configs/stress_test.yaml
```

The sweep runs proposed control over:

```text
p_loss = [0, 0.05, 0.15, 0.30, 0.40]
tau_max = [0, 0.1, 0.3, 0.5, 1.0]
```

and saves `sweep_metrics.csv` plus `stress_heatmap.png`.

## Paper-Readiness Audit

Audit saved results without rerunning simulations or changing method definitions:

```powershell
python -m usv_sim.experiments.audit --comparison results/default_comparison --sweep results/stress_test_sweep --out results/audit
```

The audit writes `results/audit/audit_report.md` plus CSV tables for default metrics, edge-level CSR, packet age, control saturation, ESO behavior, stress sweep status, and static information-leakage checks.

## Predictor Ablation

Run the dedicated ZOH versus timestamp-predictor study:

```powershell
python -m usv_sim.experiments.predictor_ablation --config configs/default.yaml --out results/predictor_ablation
```

The ablation uses matched edge-local loss/delay traces for `zoh`, `predictor`, and `predictor_capped` under the same seed, packet-loss probability, maximum delay, and event-trigger threshold. It writes raw runs, summary CSV files, figures, and `predictor_ablation_report.md`.

## Outputs

Each experiment writes to:

```text
results/<experiment_name>/
```

with:

- `config.yaml`
- `metrics.csv`
- `metrics.json`
- `states.npz`
- `events.npz`
- `figures/*.png`

Generated figures include trajectories, formation errors, heading errors, controls, event raster, communication counts, packet loss/delay diagnostics, disturbance estimation, comparison bars, and stress heatmap where applicable.

## Architecture

- `models/`: USV dynamics and virtual leader trajectories.
- `control/`: distributed formation error, engineering controller, and ESO.
- `network/`: quantizer, periodic event trigger, lossy delayed packet network.
- `experiments/`: scenario runner, method presets, and stress sweep.
- `utils/`: angle wrapping, metrics, plotting, and file I/O.

The controller never reads true non-neighbor states outside `ideal_continuous` debug mode. In networked methods, it obtains neighbor and leader data through timestamped receive buffers.

## Next Research Step

Replace `usv_sim/control/controller.py` with the final hierarchical event-triggered robust backstepping / dynamic-surface controller while keeping the network, logging, metrics, and plotting modules unchanged.
