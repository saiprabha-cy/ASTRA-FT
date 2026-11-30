# ASTRA-FT — Day 5 Final Release Report

## Run information

- Run ID: 20261130_120807
- Icarus: Icarus Verilog version 12.0 (stable) ()
- Yosys: Yosys 0.33 (git sha1 2584903a060)
- Verilator: Verilator 5.020 2024-01-01 rev (Debian 5.020-1)

## Regression results

| Campaign | Result |
|---|---|
| tmr_fault_campaign | PASS |
| secded_full | PASS |
| ecc_memory_full | PASS |
| ecc_scrubber | PASS |
| watchdog_recovery | PASS |
| full_system_integration | PASS |

## Synthesis

- Integrated Yosys synthesis: PASS
- JSON: `reports/advanced/day5_release/20261130_120807/synthesis/astra_ft_system.json`
- Netlist: `reports/advanced/day5_release/20261130_120807/synthesis/astra_ft_system_netlist.v`
- Log: `sim/logs/day5_release/20261130_120807/yosys_integrated_synthesis.log`

## Lint

- Verilator: PASS — WARNINGS MAY EXIST
- Log: `sim/logs/day5_release/20261130_120807/verilator_lint.log`

## Waveforms

- Waveforms collected: 6
- Location: `reports/advanced/day5_release/20261130_120807/sim/waveforms/`

## Physical-design status

- Antenna violations: OPEN — prior physical-design evidence reported violations.
- Maximum slew: OPEN — prior evidence reported warnings.
- DRC/LVS: historical results are recorded in the earlier project report; this Day 5 runner does not rerun physical verification.
- Timing closure: NOT CLAIMED.
- FPGA board validation: NOT PERFORMED.
- Radiation qualification: NOT PERFORMED.

## Verification limitations

- Simulation fault injection is not radiation testing.
- Common-mode TMR faults can escape majority voting.
- Two-lane TMR faults are not guaranteed to preserve the correct result.
- SECDED formal proof timeouts previously recorded remain limitations; simulation results are not a substitute for a completed formal proof.
- Watchdog formal evidence previously recorded covers output invariants, not a complete sequential temporal proof.
- Generic Yosys synthesis is not place-and-route timing evidence.

## Overall release assessment

**REGRESSION AND SYNTHESIS PASS.**

This is a simulation and generic-synthesis release result only. Physical-design issues remain open.

## Evidence directories

- Simulation binaries: `sim/tb/day5_release/20261130_120807/`
- Logs: `sim/logs/day5_release/20261130_120807/`
- Reports and netlist: `reports/advanced/day5_release/20261130_120807/`
