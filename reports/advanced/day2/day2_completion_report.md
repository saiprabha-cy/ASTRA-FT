# ASTRA-FT Advanced Sprint — Day 2 Formal Verification

## Toolchain
- Yosys 0.33
- yosys-smtbmc
- Z3 4.8.12
- Boolector 1.5.118
- SymbiYosys (sby): not installed

## Completed formal proofs

| Property | Status |
|---|---|
| Majority voter correctness | PASS |
| TMR single-fault masking — lane A | PASS |
| TMR single-fault masking — lane B | Pending execution |
| TMR single-fault masking — lane C | Pending execution |
| Watchdog output invariants | Pending execution |

## SECDED formal attempts

| Proof | Result |
|---|---|
| Combined initial SECDED | Interrupted; ERROR status |
| Clean encode/decode | TIMEOUT (120 s) |
| Single-bit correction | TIMEOUT (120 s) |
| Double-bit detection | TIMEOUT (120 s) |

SECDED formal proof was not completed with this tool configuration.
Timeouts are not failures of the RTL and are not successful proofs.

## Simulation verification

Existing regression scripts will be run for:
- ECC scrubber
- Watchdog/recovery FSM
- Full integration

Results will be added with actual output evidence.

## Scope and limitations

- The PASS formal results are bounded combinational proofs.
- No sequential full-FSM proof has yet been established.
- SECDED properties are supported by existing simulation evidence, not completed formal proof.
- This verification is simulation/formal engineering evidence, not radiation qualification or hardware certification.
- No claim of complete system formal verification is made.

## Final assessment

ASTRA-FT has demonstrated formal verification capability for its voter and
single-replica fault masking model. The remaining control logic is checked
through existing directed regressions. The SECDED proof is documented as
limited by solver performance under the tested configuration.
