# Simulation Module

This directory contains the simulation workspace for the manuscript

`Hierarchical Event-Triggered Robust Formation Control of Underactuated USVs Under Quantized, Delayed, and Lossy Communication`.

## Layout

- `reference_fencing/`: copied reference simulation module from
  `C:\Users\Administrator\Documents\fencing latex\fencing code`.
- `etqc_scenario/`: new scenario scaffold for the current paper.
- `run_reference_replot.m`: quick MATLAB entry point to regenerate figures from the copied reference results.

## Reference Module Provenance

The reference module was copied on 2026-07-02 from:

```text
C:\Users\Administrator\Documents\fencing latex\fencing code
```

The copied module keeps MATLAB scripts, Simulink models, saved results, and exported figures. The generated Simulink cache directory `slprj/` was intentionally excluded because it is reproducible build output and should not be edited as source.

Important handoff files inside `reference_fencing/`:

- `CURRENT_SIMULATION_HANDOFF.md`
- `CODE_HANDOFF.md`
- `DISTURB_MODELS_REVIEW.md`

Use `CURRENT_SIMULATION_HANDOFF.md` first. It documents the current `abl_M1`--`abl_M4` model set, tau limits, disturbance amplitude, topology switch, saved results, and figure workflow.

## Reference Replot Workflow

From MATLAB:

```matlab
cd('C:\Users\Administrator\Documents\顶刊论文\05_Hierarchical_ETQC_USV_Formation\simulation')
run_reference_replot
```

This only replots from existing result files. To rerun Simulink models, work inside `reference_fencing/` and call, for example:

```matlab
savere_paper('abl_M1_proposed')
```

Do not overwrite the four copied ablation result files unless the new parameter set is intentional and all four models will be regenerated consistently.

By default, `run_reference_replot` does not call `plot_m1_highlight_figures` because `CURRENT_SIMULATION_HANDOFF.md` records a manually edited final `FigH1_Spatiotemporal_Trajectory.pdf`. To regenerate highlight figures anyway, call:

```matlab
run_reference_replot(true)
```

## Current Paper Scenario

The current manuscript scenario is not a direct copy of the reference fencing case. The paper plan uses:

- one virtual leader and four follower USVs;
- S-shaped leader cruising trajectory;
- directed leader-follower graph;
- quantized communication;
- packet loss and bounded delay;
- event-triggered communication/control;
- ESO/DOB-assisted robust tracking.

The first scenario contract is encoded in:

```matlab
cfg = ini_etqc_scenario();
```

inside `etqc_scenario/`.

## Build Order

1. Keep the copied reference module intact as a reproducible baseline.
2. Use `etqc_scenario/ini_etqc_scenario.m` as the single source for the new scenario parameters.
3. Fork a working Simulink model from `reference_fencing/abl_M1_proposed.slx` only after the final control idea is fixed.
4. Build proposed and ablation models together so metrics are comparable.
5. Regenerate figures and update Section 7 plus Appendix B with the same parameter values used in MATLAB.
