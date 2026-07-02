# ETQC USV Formation Scenario

This folder holds the scenario contract for the current paper. It is intentionally separate from `../reference_fencing/`, which is a copied and reproducible reference implementation.

## Scenario Contract

- Agents: 1 virtual leader and 4 follower USVs.
- Leader path: S-shaped cruising path.
- Desired offsets:
  - USV1: `[0, 0, 0]`
  - USV2: `[-8, 4, 0]`
  - USV3: `[-8, -4, 0]`
  - USV4: `[-16, 0, 0]`
- Directed topology:
  - leader -> 1
  - 1 -> 2
  - 1 -> 3
  - 2 -> 4
  - 3 -> 4
- Main network case:
  - packet loss probability `0.15`
  - maximum delay `0.5 s`
  - maximum consecutive losses `3`
  - event-checking period `0.05 s`
- Main quantizer:
  - position step `0.05 m`
  - heading step `0.5 deg`
  - velocity step `0.02 m/s`

Load the scenario in MATLAB with:

```matlab
cfg = ini_etqc_scenario();
```

or assign it into the base workspace with:

```matlab
ini_etqc_scenario
```

## Implementation Notes

The new paper scenario should be built by forking the reference model only after the final algorithm idea is fixed. The first Simulink fork should preserve the known-good USV dynamics and plotting pipeline, then replace the formation and communication layers in a controlled sequence:

1. Convert the reference six-USV setup to the four-follower leader-formation scenario.
2. Replace target-encirclement guidance with leader-offset formation guidance.
3. Insert quantization, event-triggered communication, delay, loss, and receive-cache logic.
4. Add ESO/DOB disturbance-estimation outputs and metrics.
5. Build ablations for periodic communication, no loss/delay compensation, no ESO/DOB, and literature baseline.

Keep all baselines on the same trajectory, disturbance, topology, quantizer, and network traces.
