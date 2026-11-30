# ASTRA-FT Advanced Upgrade — Day 2 Formal Verification

## Proof status definitions

- PASS: The stated property was proven for the modeled design and assumptions.
- FAIL: A counterexample violates the property.
- UNKNOWN: The solver could not establish proof or disproof.
- TIMEOUT: The configured runtime limit expired.
- ERROR: Tool, elaboration, syntax, or configuration failure.
- NOT RUN: No proof attempt has been performed.

## Properties

| ID | Target | Property | Status |
|---|---|---|---|
| FV-01 | Majority voter | Output equals bitwise majority | NOT RUN |
| FV-02 | TMR subsystem | Single replica corruption is masked | NOT RUN |
| FV-03 | SECDED decoder | Single-bit error correction | NOT RUN |
| FV-04 | SECDED decoder | Error classification | NOT RUN |
| FV-05 | Watchdog | Valid heartbeat prevents timeout | NOT RUN |
| FV-06 | Recovery FSM | Legal transitions and safe reset state | NOT RUN |
| FV-07 | ECC scrubber | Correctable error repaired | NOT RUN |
| FV-08 | System integration | Selected safety invariants | NOT RUN |

## Proof evidence required

For every property retain:
- RTL source revision
- Formal harness
- SBY configuration
- Solver and engine
- Assumptions and constraints
- Proof depth and mode
- Complete tool log
- Result status
- Counterexample waveform when applicable
- Interpretation and limitations

## Rules

1. Simulation is not formal proof.
2. Bounded model checking is not automatically an unbounded proof.
3. Assumptions must be documented and justified.
4. An UNKNOWN or TIMEOUT result is not PASS.
5. A failed property must be investigated, not suppressed.
6. Do not claim the entire system is proven from individual module proofs.
