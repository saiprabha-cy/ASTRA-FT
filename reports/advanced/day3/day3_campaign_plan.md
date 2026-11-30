# ASTRA-FT Day 3 — Advanced Fault Injection & Reliability

## Objective
Evaluate the existing fault-tolerant architecture under reproducible
fault scenarios without adding new RTL functionality.

## Fault campaign
- FI-01: Fault-free baseline
- FI-02: Single fault in TMR replica A
- FI-03: Single fault in TMR replica B
- FI-04: Single fault in TMR replica C
- FI-05: Two-replica simultaneous fault
- FI-06: ECC single-bit memory fault
- FI-07: ECC double-bit memory fault
- FI-08: Scrubber correction and writeback
- FI-09: Watchdog heartbeat loss
- FI-10: Repeated recovery failures and SAFE MODE
- FI-11: False-positive detection check
- FI-12: Combined subsystem fault scenario

## Metrics
- Number of test cases executed
- Faults injected
- Faults masked
- Faults detected
- Errors corrected
- Uncorrectable errors detected
- Recovery events
- False positives
- Unexpected failures

## Evidence policy
PASS requires an executed test and a checked expected outcome.
TIMEOUT, incomplete, untested, and unsupported scenarios are not PASS.
Simulation evidence and formal proof evidence are reported separately.

## Final status
PENDING — awaiting campaign execution and results.
