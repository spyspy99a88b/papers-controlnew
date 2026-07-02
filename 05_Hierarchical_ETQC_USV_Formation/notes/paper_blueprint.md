# Paper Blueprint

## Working Title

Hierarchical Event-Triggered Robust Formation Control of Underactuated USVs Under Quantized, Delayed, and Lossy Communication

## Structure Pattern

IMRaD-style control-theory manuscript:

1. Introduction
2. Related Work and Research Gap
3. Problem Formulation
4. Hierarchical Quantized Event-Triggered Communication
5. Observer-Assisted Robust Controller Design
6. Stability Analysis
7. Simulation Studies
8. Conclusion

## Core Thesis

Under realistic marine communication constraints, USV formation control should treat triggering, quantization, packet arrival, delay, and receiver-side information caching as part of the closed-loop design rather than as post-hoc implementation details.

## Contribution Map

| Contribution | Manuscript location | Required evidence |
|---|---|---|
| Hierarchical ETM for USV formation | Sections 4-5 | Architecture figure, trigger definitions, communication-count results |
| Quantized lossy/delayed communication mechanism | Section 4, Section 6 | Cache rule, network-error decomposition, bounded-error lemma |
| ESO/DOB-assisted robust nonlinear controller | Section 5, Section 6 | Observer equations, closed-loop Lyapunov proof, disturbance-estimation plots |
| Tunable communication-performance trade-off | Section 6, Section 7 | Ultimate-bound expression, sensitivity analysis, heat map |

## Main Theoretical Target

Show that there exist positive constants `c` and `chi` such that:

```text
dV/dt <= -c V + chi
```

where:

```text
chi = chi_quantization + chi_delay + chi_loss + chi_disturbance + chi_trigger
```

Then derive uniform ultimate boundedness and the final formation-error bound.

## Manuscript Risks

- The paper will look like a loose combination unless Section 4 clearly connects network errors to Section 6 Lyapunov terms.
- The observer contribution should remain supportive, not a separate overclaimed novelty.
- References must be verified before any final draft is circulated.
- Avoid adding DoS attacks, CBFs, fixed-time control, prescribed-time control, MPC, or actuator faults before the core proof and simulations are stable.
