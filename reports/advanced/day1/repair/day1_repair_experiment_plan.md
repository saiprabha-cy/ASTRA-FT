# ASTRA-FT Day 1 — Physical Repair Experiment

## Purpose

Investigate and attempt to repair the remaining antenna and electrical
violations in the preserved OpenLane 2.3.10 SKY130 baseline.

## Preserved baseline

- Run: `RUN_2026-11-26_17-07-12`
- Flow: OpenLane 2.3.10 Classic
- PDK: SKY130A
- Standard-cell library: sky130_fd_sc_hd
- Clock period: 20 ns
- Maximum transition constraint: 0.75
- Maximum fanout constraint: 10

The baseline must remain unchanged.

## Baseline findings

The reviewed run reports:

- Antenna violations remain after global-routing repair and detailed routing.
- The global-routing repair stage inserted diode cells, but the final
  detailed-route antenna check still reports violations.
- Maximum-slew and maximum-fanout violations remain.
- Maximum-capacitance violations were reported as zero.
- Magic DRC and KLayout DRC reported zero violations in the reviewed run.
- LVS reported no differences in the reviewed run.
- Setup timing must be evaluated using the actual final timing reports and
  corner-specific metrics.

These results do not constitute foundry signoff.

## Candidate configuration changes

1. Increase global antenna repair iterations from 3 to 10.
2. Increase global antenna repair margin from 10% to 15%.
3. Enable heuristic diode insertion.
4. Enable nonzero global and detailed placement padding for heuristic
   diode insertion.
5. Enable detailed-route antenna repair with five iterations.
6. Enable post-global-routing electrical design repair.
7. Set the post-global-routing maximum wire-length target to 800 µm.
8. Preserve the existing clock and electrical constraints.
9. Keep experimental post-global-routing timing optimization disabled
   pending timing-path and constraint review.

## Required acceptance checks

- [ ] New OpenLane run completes.
- [ ] Baseline remains unchanged.
- [ ] Final GDS is generated.
- [ ] Final DEF is generated.
- [ ] Final LEF is generated.
- [ ] Final timing metrics are available.
- [ ] Final antenna summary is available.
- [ ] Antenna violations are reduced or eliminated.
- [ ] Maximum-slew violations are reduced or eliminated.
- [ ] Maximum-fanout violations are reduced or eliminated.
- [ ] Maximum-capacitance violations remain zero.
- [ ] Setup timing is reviewed at all applicable corners.
- [ ] Hold timing is reviewed at all applicable corners.
- [ ] Detailed-route DRC is reviewed.
- [ ] Magic DRC is reviewed.
- [ ] KLayout DRC is reviewed.
- [ ] LVS is reviewed.
- [ ] Baseline and candidate metrics are compared.

## Interpretation

A repair attempt is not a repair success.

The candidate must be judged from its own final reports. If any antenna,
electrical, setup, hold, DRC or LVS issue remains, the report must state
the remaining issue and preserve the evidence.

A GDS file is not equivalent to a fabricated ASIC, foundry signoff,
radiation qualification, or flight qualification.

## Status

OPEN — awaiting execution and review of the candidate physical run.
