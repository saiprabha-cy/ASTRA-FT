# Max-Slew / Fanout / Capacitance Audit

This report collects electrical and timing-related evidence from
the baseline physical-design run.

## Evidence record counts

| Category | Evidence records |
|---|---:|
| ANTENNA | 403 |
| CAPACITANCE | 882 |
| FANOUT | 1008 |
| SLEW_TRANSITION | 34530 |

## Interpretation

- Evidence record counts are not necessarily unique violations.
- State files may contain metrics from different flow stages.
- Intermediate-stage metrics must not be compared directly with final-stage metrics.
- A max-slew violation may result from load, fanout, driver strength, wiring, or placement.
- Fanout violations and slew violations are related but are not interchangeable.
- Capacitance violations are a separate check.
- Root causes require net/cell-specific reports and physical context.