# ASTRA-FT — Day 4 Architecture and Synthesis Report

## Environment

- Yosys: Yosys 0.33 (git sha1 2584903a060)
- Icarus: Icarus Verilog version 12.0 (stable) ()
- Verilator: Verilator 5.020 2024-01-01 rev (Debian 5.020-1)

## Objective

Evaluate whether preserving the three TMR replica hierarchy
boundaries prevents synthesis from merging equivalent replica logic.

## Implementations

- Baseline: rtl/tmr/astra_tmr_subsystem.sv
- Candidate: advanced/day4/rtl/astra_tmr_subsystem_preserved.sv

## Synthesis evidence

- Baseline log: sim/logs/day4/baseline_synthesis.log
- Candidate log: sim/logs/day4/preserved_synthesis.log
- Baseline JSON: reports/advanced/day4/baseline_system.json
- Candidate JSON: reports/advanced/day4/preserved_system.json

## Functional regression

- Baseline campaign: sim/logs/day4/baseline_campaign.log
- Candidate campaign: sim/logs/day4/preserved_campaign.log

## Lint

- Verilator log: sim/logs/day4/verilator_lint.log

## Interpretation

The candidate is accepted only if both fault campaigns pass and
the synthesis evidence confirms that replica hierarchy is retained.
Resource changes must be evaluated from the actual Yosys reports.

This is generic RTL synthesis evidence, not FPGA place-and-route
timing, routed area, radiation qualification, or hardware validation.

## Status

Runner completed all required commands. Review synthesis statistics
and hierarchy evidence before declaring the optimization accepted.
