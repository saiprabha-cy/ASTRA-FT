# ASTRA-FT Advanced Day 1 — Repair Decision Matrix

## Objective

Investigate baseline physical-design violations and apply only repairs
supported by actual reports, installed tool capabilities and the flow configuration.

## Evidence collection summary

- Antenna records collected: 0
- Electrical evidence records collected: 36823

### Antenna report classifications

| Classification | Records |
|---|---:|

### Electrical report classifications

| Classification | Records |
|---|---:|
| ANTENNA | 403 |
| CAPACITANCE | 882 |
| FANOUT | 1008 |
| SLEW_TRANSITION | 34530 |

## Repair matrix

| Problem | Investigation evidence | Possible repair | Required verification | Risk |
|---|---|---|---|---|
| Antenna violations | Baseline antenna reports exist; exact violations must be parsed and correlated to physical nets. | Antenna diode insertion; routing-layer changes; antenna-aware routing; rerouting. | Fresh antenna report; per-net/per-pin violations; final count. | Diode insertion may change area, connectivity, parasitics, placement and routing. |
| Max-slew violations | Baseline metrics/state reports indicate transition violations; cell/net-specific evidence required. | Driver resizing; buffer insertion; load reduction; fanout splitting; routing changes. | Fresh max-slew report and metric; cell/net correlation; timing analysis. | Buffering/resizing may increase area and congestion or alter timing. |
| Fanout violations | Baseline metric reports fanout violations; identify violating nets and sinks. | Buffer tree; driver resizing; logic restructuring if justified. | Fanout report; net topology; timing; area comparison. | Additional buffers and routing can create new congestion and delay. |
| Capacitance violations | Baseline max-cap metric must be checked at the same stage and corner as repaired metrics. | Buffering; driver sizing; load reduction; routing improvements. | Fresh max-cap metric and detailed violation report. | Changes can move violations to other electrical constraints. |
| Timing / critical path | Existing timing evidence must be separated by stage and corner. | Sizing; buffering; placement/routing optimization; architecture changes only if needed. | STA reports, setup/hold, critical paths, slack and TNS. | Optimization may trade area, power, congestion and timing. |
| Physical DRC | Baseline route DRC metric reported zero at the final route stage; verify all final checks. | Flow-specific DRC repair; rerouting; placement adjustments. | Fresh final DRC report and final metric. | A repaired antenna/slew condition can introduce new DRCs. |

## Repair selection rules

1. Preserve baseline files and metrics.
2. Identify individual offending nets, pins, cells and stages.
3. Identify actual repair commands supported by the installed tool.
4. Confirm repair cells and libraries are available.
5. Confirm the flow stage where repair can safely be applied.
6. Use a separate repair attempt directory.
7. Run a fresh physical flow.
8. Compare baseline and repaired results using matching stages/corners.
9. Recheck antenna, max-slew, fanout, capacitance, timing, DRC and LVS.
10. Never call a repair successful based solely on command execution.