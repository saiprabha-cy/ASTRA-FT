# SECDED Formal Proof Investigation — Decision

## Toolchain
- Yosys 0.33
- yosys-smtbmc
- Z3 4.8.12

## Results
- secded_initial: manually interrupted; ERROR status recorded by runner
- secded_clean: TIMEOUT at 120 seconds
- secded_single: TIMEOUT at 120 seconds
- secded_double: TIMEOUT at 120 seconds

## Interpretation
The RTL successfully elaborated and Yosys check reported no structural problems.
The SMT solver did not complete the SECDED assertions within the configured time.

TIMEOUT is not a counterexample and is not a PASS.

## Decision
Stop pursuing the combined SECDED formal proof using this current setup.
Retain all logs and status files. Use existing exhaustive simulation results
for SECDED validation and continue formal verification on simpler properties
and control logic.

## Limitation
This does not establish SECDED correctness formally. It records a formal
verification limitation of this experiment and tool configuration.
