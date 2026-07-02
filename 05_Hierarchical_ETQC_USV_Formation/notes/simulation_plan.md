# Simulation Plan

## Main Scenario

- 1 virtual leader and 4 follower USVs.
- S-shaped leader trajectory:

```text
x0(t) = 0.2 t
y0(t) = 10 sin(0.02 t)
psi0(t) = atan2(dy0, dx0)
```

- Desired formation offsets:

```text
USV 1: [0, 0]
USV 2: [-8, 4]
USV 3: [-8, -4]
USV 4: [-16, 0]
```

- Directed topology:

```text
leader -> 1
1 -> 2
1 -> 3
2 -> 4
3 -> 4
```

## Network Settings

- Main setting: `p_loss = 0.15`, `tau_max = 0.5 s`, `max consecutive losses = 3`.
- Robustness setting: `p_loss = 0.30`, `tau_max = 1.0 s`.
- Event-checking period: `h = 0.05 s` or `h = 0.1 s`.

## Quantization

Start with fixed uniform quantization:

```text
q(x) = Delta round(x / Delta)
```

Recommended values:

```text
position: 0.05 m or 0.1 m
heading: 0.5 deg or 1 deg
velocity: 0.02 m/s
```

Dynamic quantization can be added after the fixed-quantizer baseline is working.

## Comparison Methods

1. Proposed: quantized hierarchical ETM + loss/delay cache + ESO/DOB.
2. Periodic communication with the same robust controller.
3. ETM without delay/dropout compensation.
4. Quantized ETM without ESO/DOB.
5. Existing quantized USV formation baseline, if implementable.

## Required Figures

1. System architecture.
2. Formation trajectories.
3. Formation error curves.
4. Control inputs.
5. Event-triggering raster plot.
6. Communication-count comparison.
7. Packet-loss and delay traces.
8. Disturbance-estimation performance.
9. Robustness heat map over `p_loss` and `tau_max`.

## Metrics

```text
E_RMS: root mean square formation error
E_max: maximum transient formation error
E_ss: final-window steady-state error
CSR: communication saving rate
AIT: average inter-event time
J_tau: control energy
```
