# ASTRA-FT

### Fault-Tolerant Digital System for Aerospace Applications

<p align="center">
  <img src="reports/advanced/day1/openroad_gui/01_full_routed_layout.png" alt="ASTRA-FT final routed ASIC layout inspected in OpenROAD" width="92%">
</p>

<p align="center">
  <strong>SystemVerilog RTL · Triple Modular Redundancy · SECDED ECC · Fault Injection · FPGA Mapping · ASIC RTL-to-GDS</strong>
</p>

<p align="center">
  <a href="https://github.com/saiprabha-cy/ASTRA-FT"><img src="https://img.shields.io/badge/Project-ASTRA--FT-0B7285?style=for-the-badge" alt="ASTRA-FT"></a>
  <img src="https://img.shields.io/badge/SystemVerilog-RTL-blue?style=for-the-badge" alt="SystemVerilog RTL">
  <img src="https://img.shields.io/badge/TMR-1%2C076%20fault%20cases-informational?style=for-the-badge" alt="TMR fault campaign">
  <img src="https://img.shields.io/badge/Integration-15%2F15%20PASS-success?style=for-the-badge" alt="Integration regression">
  <img src="https://img.shields.io/badge/ASIC-GDS%20Generated-6f42c1?style=for-the-badge" alt="GDS generated">
  <img src="https://img.shields.io/badge/DRC%2FLVS-PASS-success?style=for-the-badge" alt="DRC and LVS pass">
  <img src="https://img.shields.io/badge/Timing-Not%20Closed-orange?style=for-the-badge" alt="Timing not closed">
</p>

<p align="center">
  <a href="#overview">Overview</a> · <a href="#architecture">Architecture</a> · <a href="#verification-and-fault-injection">Verification</a> · <a href="#synthesis-and-fpga-mapping">Synthesis & FPGA</a> · <a href="#asic-physical-implementation">ASIC Implementation</a> · <a href="#visual-evidence">Visual Evidence</a> · <a href="#reproduction">Reproduction</a> · <a href="#license">License</a>
</p>

---

## Overview

**ASTRA-FT** is a SystemVerilog-based fault-tolerant digital-system design exploring how compute redundancy, error detection and correction, memory integrity, fault monitoring, and recovery control can be integrated into an architecture inspired by aerospace computing requirements.

The design combines three processing replicas using **Triple Modular Redundancy (TMR)**, a majority voter, replica-mismatch monitoring, a **32-bit SECDED** encoder/decoder, a 16-word ECC-protected memory, an ECC scrubber, and watchdog-based recovery with safe-mode escalation.

The work spans RTL design, simulation-based verification, fault-injection experiments, selected formal-verification experiments, generic synthesis, ECP5 architecture mapping, and an OpenLane/OpenROAD ASIC physical-design flow targeting SKY130. The physical-design flow generated a routed database and GDS layout, inspected using KLayout and the OpenROAD GUI.

> **Engineering scope:** ASTRA-FT is an engineering and portfolio project. It is not a fabricated ASIC, hardware-validated flight computer, radiation-qualified design, or flight-certified aerospace system. DRC/LVS results are reported separately from timing and electrical-rule results; setup timing is not closed.

## Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Fault-tolerance design](#fault-tolerance-design)
- [Verification and fault-injection](#verification-and-fault-injection)
- [Formal-verification experiments](#formal-verification-experiments)
- [Synthesis and FPGA mapping](#synthesis-and-fpga-mapping)
- [ASIC physical implementation](#asic-physical-implementation)
- [Visual evidence](#visual-evidence)
- [Repository organization](#repository-organization)
- [Reproduction](#reproduction)
- [Tools and technologies](#tools-and-technologies)
- [Engineering scope and limitations](#engineering-scope-and-limitations)
- [License](#license)

---

## Architecture

### System-level data and supervision flow

```mermaid
flowchart TD
    IN[Input / Mission Data] --> A[Replica A]
    IN --> B[Replica B]
    IN --> C[Replica C]
    A --> V[Majority Voter]
    B --> V
    C --> V
    A -. mismatch .-> FD[Fault Detection / Identification]
    B -. mismatch .-> FD
    C -. mismatch .-> FD
    V --> ECCE[32-bit SECDED Encoder]
    ECCE --> MEM[16-word ECC Memory]
    MEM --> ECCD[SECDED Decoder]
    ECCD --> OUT[Corrected Data / Status]
    MEM --> SCR[Memory Scrubber]
    SCR -->|Correctable error repair| MEM
    SCR -->|Uncorrectable error report| SUP[System Supervisor]
    FD --> SUP
    WD[Heartbeat Monitor / Watchdog] --> SUP
    SUP --> REC[Recovery / Reset Request]
    SUP --> SAFE[Safe-mode Escalation]
```

### Main design blocks

<details>
<summary><strong>🧮 Triple Modular Redundancy (TMR)</strong></summary>

Three replica processing lanes execute the same operation. Their outputs feed a majority voter. For tested single-replica fault scenarios, the majority result masks a divergent replica. Mismatch signals provide fault-awareness information. TMR does not inherently protect against common-mode faults, voter faults, shared-logic faults, or every multi-lane failure.

</details>

<details>
<summary><strong>🗳️ Majority voter and mismatch monitoring</strong></summary>

Combinational majority logic selects the value agreed upon by at least two replicas. The surrounding subsystem exposes mismatch information used to identify a divergent lane in tested cases.

</details>

<details>
<summary><strong>🛡️ 32-bit SECDED encoder and decoder</strong></summary>

The ECC datapath protects a 32-bit payload using a 39-bit encoded codeword. The decoder corrects tested single-bit errors and identifies tested double-bit errors as uncorrectable.

</details>

<details>
<summary><strong>💾 ECC-protected memory</strong></summary>

The memory stores 16 words, each represented by a 32-bit payload and 39-bit SECDED codeword.

| Property | Value |
|---|---:|
| Word depth | 16 |
| Payload width | 32 bits |
| Encoded width | 39 bits |
| Payload capacity | 512 bits |
| Stored codeword capacity | 624 bits |
| ECC overhead relative to payload | 21.875% |

</details>

<details>
<summary><strong>🔄 ECC scrubber</strong></summary>

The scrubber scans stored words, checks ECC status, repairs correctable single-bit errors, and reports uncorrectable words.

</details>

<details>
<summary><strong>⏱️ Watchdog, recovery FSM, and safe mode</strong></summary>

Heartbeat activity is monitored by a watchdog. Missing heartbeat activity triggers recovery behavior. Repeated failures escalate to safe mode in the tested scenarios.

</details>

## Fault-tolerance design

| Mechanism | Design role | Tested behavior |
|---|---|---|
| TMR replicas | Redundant computation | Three lanes execute the same operation |
| Majority voter | Fault masking | Masks a single divergent replica in tested cases |
| Mismatch monitoring | Fault awareness | Reports replica disagreement and lane information |
| SECDED | Data integrity | Corrects tested single-bit errors; detects tested double-bit errors |
| ECC memory | Protected storage | Stores payload with ECC metadata |
| Memory scrubber | Error maintenance | Repairs correctable stored errors and reports uncorrectable words |
| Watchdog | Execution supervision | Detects missing heartbeat activity |
| Recovery FSM | Recovery control | Requests recovery and escalates repeated failures to safe mode |

The fault campaign is bounded by its injection points, testbench model, and exercised scenarios. It does not establish radiation tolerance, device-level fault rates, or complete fault coverage.

---

## Verification and fault-injection

Verification uses SystemVerilog testbenches and simulation at block, subsystem, integration, and fault-campaign levels.

### Advanced release regression

| Regression | Result | Scope |
|---|---:|---|
| TMR fault campaign | **1,076 passed** | Single-bit, randomized multi-bit, two-lane, and common-mode campaign |
| SECDED decoder | **62,480 cases passed** | Decoder regression |
| ECC memory | **799 assertions passed** | Memory and ECC behavior |
| ECC scrubber | **6 assertions passed** | Scrub and error-reporting behavior |
| Watchdog recovery | **8 passed** | Watchdog and recovery scenarios |
| Top-level integration | **15/15 passed** | End-to-end system regression |

These are separate regression suites; their counts should not be added as a unique number of independent system scenarios.

### TMR fault-injection campaign

| Campaign | Cases | Scope |
|---|---:|---|
| Exhaustive single-bit cases | 768 | Single-bit injection across tested configurations |
| Randomized single-lane multi-bit cases | 200 | Multi-bit corruption within one replica |
| Two-lane fault characterization | 100 | Tested behavior with two affected replicas |
| Common-mode cases | 8 | Shared fault behavior and redundancy limitation |
| **Total** | **1,076** | **Campaign cases passed** |

The common-mode cases demonstrate that identical corruption in multiple replicas can defeat majority voting. The campaign records this architectural limitation rather than claiming TMR protects against every fault class.

### ECC memory verification detail

| Test category | Assertions |
|---|---:|
| Clean-word behavior | 16 |
| Single-bit correction | 39 |
| Double-bit error detection | 741 |
| Arbitration cases | 2 |
| **Total** | **799** |

### Top-level integration scenarios

The 15 integration checks cover startup state; normal TMR arithmetic; single-replica fault tolerance and mismatch indication; faulty-lane identification; voted-result storage and retrieval through ECC memory; single-bit ECC correction; scrubber repair and clean-location verification; double-bit ECC rejection; scrubber reporting of an uncorrectable word; heartbeat activity preventing timeout; heartbeat loss triggering recovery; recovery/reset output agreement; heartbeat restoration; and repeated-failure safe-mode escalation.

### Additional release checks

The integrated release ran Yosys synthesis and generated an integrated JSON representation and Verilog netlist. The synthesis log reported zero structural problems. Verilator lint completed without fatal errors; recorded warning classes include `TIMESCALEMOD` and `WIDTHEXPAND`, with non-fatal warning handling enabled. This is not represented as a warning-free lint result.

---

## Formal-verification experiments

| Formal target | Result | Interpretation |
|---|---|---|
| Majority voter | **PASS** | Voter properties checked in the formal setup |
| TMR single-lane behavior | **PASS** | Single-lane formal checks passed |
| Watchdog output invariant | **PASS** | Output-invariant proof; not a complete temporal proof of the watchdog sequence |
| SECDED SMT proof | **Timed out** | No pass/fail conclusion can be claimed |

A timeout is not a proof pass. The SECDED timeout remains unresolved. Simulation regressions provide separate functional evidence and do not replace formal proof.

---

## Synthesis and FPGA mapping

### Generic Yosys synthesis

These are generic synthesized-cell statistics, not technology-specific ASIC area, FPGA LUT counts, or timing results.

| Block | Generic synthesized cells |
|---|---:|
| Replica core | 1,125 |
| TMR subsystem | 4,139 |
| ECC memory | 3,430 |
| ECC scrubber | 1,184 |
| Watchdog / recovery FSM | 514 |
| **Integrated ASTRA-FT top** | **9,299** |

The advanced integrated release generated a machine-readable JSON netlist and a Verilog netlist. The integrated top-level cell count remained 9,299 in the recorded baseline and hierarchy-preservation experiment.

### ECP5 architecture mapping

| Resource | Mapped count |
|---|---:|
| LUT4 | 2,340 |
| PFUMX | 759 |
| L6MUX21 | 391 |
| CCU2C | 166 |
| TRELLIS_FF | 224 |
| TRELLIS_DPR16X4 | 30 |
| **Total mapped cells (reported)** | **3,928** |

These are synthesis and architecture-mapping results, not a completed FPGA place-and-route, generated bitstream, or physical board validation.

### Mapping experiments

| Experiment | LUT4 | CCU2C | FF | Total mapped cells |
|---|---:|---:|---:|---:|
| Baseline | 2,340 | 166 | 224 | 3,928 |
| No CCU2 | 2,424 | 0 | 224 | 3,741 |
| No DFFE | 2,360 | 166 | 224 | 3,904 |
| No BRAM | 2,340 | 166 | 224 | 3,928 |
| No DSP | 2,105 | 166 | 224 | 3,382 |

These experiments show how mapping options alter resource distribution. They are not universal implementation improvements: cell totals alone do not establish better timing, power, or physical performance.

### Hierarchy-preservation experiment

The candidate applied `keep_hierarchy="yes"` to replica instances and was compared with the baseline.

| Measurement | Baseline | Candidate |
|---|---:|---:|
| TMR fault-campaign cases passed | 1,076 | 1,076 |
| Integrated generic Yosys cell count | 9,299 | 9,299 |

The experiment produced no measurable reduction in integrated generic cell count. It is a neutral result, not a successful area optimization.

---

## ASIC physical implementation

ASTRA-FT was taken through an OpenLane RTL-to-GDS flow using Yosys and OpenROAD, targeting the SKY130 standard-cell platform.

### Physical-design flow

```mermaid
flowchart LR
    RTL[SystemVerilog RTL] --> SYN[Synthesis]
    SYN --> FP[Floorplan]
    FP --> PDN[Power Distribution Network]
    PDN --> PLC[Placement]
    PLC --> CTS[Clock-Tree Synthesis]
    CTS --> GRT[Global Routing]
    GRT --> DRT[Detailed Routing]
    DRT --> PV[Physical Verification]
    PV --> OUT[GDS / DEF / ODB]
```

### Repaired physical-design run

Run directory:

`asic/openlane/runs/ASTRA_FT_DAY1_REPAIR_20261130_124004/`

The OpenLane flow completed **78/78 stages** and generated the final routed database and layout deliverables.

| Check / deliverable | Result |
|---|---|
| OpenLane flow | 78/78 stages completed |
| Final GDS | Generated |
| Final DEF | Generated |
| Final ODB | Generated |
| Final LEF | Generated |
| Extracted SPEF | Generated |
| Final physical netlist | Generated |
| Magic DRC | 0 violations reported |
| KLayout DRC | 0 violations reported |
| LVS | Pass reported |
| Final routing DRC | 0 violations reported |
| Antenna violations | 0 reported |
| Antenna diodes inserted | 2 |
| Hold violations | 0 |
| Setup timing | **Not closed** |

The antenna-repair iteration reduced reported antenna violations to zero in this run. This does not imply all electrical or timing constraints have been satisfied.

### Static timing and electrical checks

| Metric | Final reported result |
|---|---:|
| Setup WNS | **−5.2317 ns** |
| Setup TNS | **−78.8309 ns** |
| Setup violation count | **241** |
| Hold violation count | **0** |
| Maximum-slew violations | **272 aggregate** |
| Maximum-fanout violations | **516 aggregate** |
| Maximum-capacitance violations | **3 aggregate** |
| Unannotated drivers reported | **97** |

The setup figures are from the maximum SS 100°C, 1.60 V timing corner. Negative WNS and TNS mean setup timing has not closed. Hold passing does not compensate for setup violations. Maximum-slew, maximum-fanout, and maximum-capacitance findings also remain engineering issues.

The maximum-delay report includes a path beginning at `operand_b[0]` and ending at `lane_b_mismatch`. The OpenROAD screenshots provide visual inspection evidence for the routed design, clock tree, and critical-path view; they do not prove timing closure.

**Physical-design interpretation:** The flow generated a routed GDS and database, with the reported DRC/LVS checks passing and antenna violations reduced to zero. The design is not timing-closed or signoff-ready. These results are from an open-source educational flow, not foundry signoff.

### Main physical-design artifacts

| Artifact | Run-relative path |
|---|---|
| GDS | `final/gds/astra_ft_system.gds` |
| DEF | `final/def/astra_ft_system.def` |
| ODB | `final/odb/astra_ft_system.odb` |
| LEF | `final/lef/astra_ft_system.lef` |
| SDC | `final/sdc/astra_ft_system.sdc` |
| Maximum-corner SPEF | `final/spef/max/astra_ft_system.max.spef` |
| Physical netlist | `final/pnl/astra_ft_system.pnl.v` |
| Netlist view | `final/nl/astra_ft_system.nl.v` |
| Metrics | `final/metrics.json` and `final/metrics.csv` |

The final routed database was loaded in the OpenROAD GUI with the SKY130 technology LEF, standard-cell LEF, matching SS 100°C / 1.60 V Liberty, final ODB, final SDC, and extracted maximum-corner SPEF.

---

## Visual evidence

### KLayout — final GDS inspection

#### Full ASIC layout

![ASTRA-FT full ASIC layout in KLayout](artifacts/day12/astra_ft_full_layout.png)

#### Standard-cell and routing detail

![ASTRA-FT zoomed standard-cell and routing detail in KLayout](artifacts/day12/astra_ft_layout_detail.png)

#### Layer and interconnect geometry

![ASTRA-FT zoomed layer and interconnect geometry in KLayout](artifacts/day12/astra_ft_layer_view.png)

### OpenROAD GUI — routed database inspection

#### Full routed layout

![ASTRA-FT full routed layout in OpenROAD](reports/advanced/day1/openroad_gui/01_full_routed_layout.png)

#### Clock-tree view

![ASTRA-FT clock tree in OpenROAD](reports/advanced/day1/openroad_gui/03_clock_tree.jpg)

#### Critical-path view

![ASTRA-FT critical path in OpenROAD](reports/advanced/day1/openroad_gui/04_critical_path.jpg)

The OpenROAD images document GUI inspection of the final routed database. Timing values and pass/fail conclusions are taken from generated reports, not inferred from screenshot appearance.

---

## Repository organization

```text
ASTRA-FT/
├── rtl/
│   ├── ecc/
│   │   ├── secded_encoder_32.sv
│   │   └── secded_decoder_32.sv
│   ├── memory/
│   │   └── ecc_memory_32.sv
│   ├── recovery/
│   │   └── watchdog_recovery_fsm.sv
│   ├── scrubber/
│   │   └── ecc_scrubber_32.sv
│   ├── tmr/
│   │   ├── majority_voter.sv
│   │   ├── replica_core.sv
│   │   └── astra_tmr_subsystem.sv
│   └── top/
│       └── astra_ft_system.sv
├── tb/
│   ├── unit/
│   ├── integration/
│   └── fault_campaign/
├── formal/
│   └── day2/
├── scripts/
│   ├── run_day3_campaign.sh
│   ├── run_day4_secded.sh
│   ├── run_day5_memory.sh
│   ├── run_day5_memory_full.sh
│   ├── run_day6_scrubber.sh
│   ├── run_day7_watchdog.sh
│   ├── run_day8_integration.sh
│   ├── run_day9_synthesis.sh
│   └── advanced/
│       ├── run_day4_optimization.sh
│       ├── run_day5_release.sh
│       ├── run_day1_physical_repair.sh
│       ├── compare_day1_physical_runs.py
│       └── launch_astra_ft_gui.sh
├── docs/
│   └── verification/
│       ├── day3_fault_injection_campaign.md
│       └── day5_ecc_memory_verification.md
├── reports/
│   ├── fpga/
│   ├── day9_evidence/
│   ├── day10/
│   ├── day12/
│   └── advanced/
│       └── day1/
│           ├── repair/
│           └── openroad_gui/
│               ├── 01_full_routed_layout.png
│               ├── 03_clock_tree.jpg
│               └── 04_critical_path.jpg
├── asic/
│   └── openlane/
├── sim/
│   ├── logs/
│   └── waveforms/
└── README.md
```

The tree highlights principal project areas and named scripts used in the documented workflows. Generated run directories and supporting reports are retained under `asic/openlane/`, `reports/`, and `sim/`.

---

## Reproduction

Run commands from the repository root. Tool versions, PDK installation, and environment configuration must match the relevant flow.

### Prerequisites

- Icarus Verilog (`iverilog`, `vvp`)
- Verilator
- Yosys
- Python 3 and Bash
- OpenLane 2 / OpenROAD
- SKY130 PDK
- Docker
- KLayout
- Magic
- Netgen
- GTKWave for waveform inspection

### Functional regression

TMR fault campaign:

```bash
./scripts/run_day3_campaign.sh
```

SECDED decoder regression:

```bash
./scripts/run_day4_secded.sh
```

ECC memory regression:

```bash
./scripts/run_day5_memory_full.sh
```

Top-level integration regression:

```bash
./scripts/run_day8_integration.sh
```

### Advanced release regression

```bash
./scripts/advanced/run_day5_release.sh
```

The release runner executes the TMR fault campaign, SECDED decoder, ECC memory, scrubber, watchdog recovery, and integration regressions, followed by integrated synthesis and lint checks.

### ASIC physical-design reproduction and inspection

The repaired physical-design run was produced by:

```bash
./scripts/advanced/run_day1_physical_repair.sh
```

Launch the OpenROAD GUI inspection:

```bash
./scripts/advanced/launch_astra_ft_gui.sh
```

The GUI launcher loads the final routed ODB, SDC, and extracted SPEF with the matching SKY130 SS timing library. It is for inspection and does not rerun the OpenLane physical-design flow.

---

## Tools and technologies

| Category | Tools / technologies |
|---|---|
| RTL design | SystemVerilog |
| Simulation | Icarus Verilog, VVP |
| Waveform inspection | GTKWave |
| Lint | Verilator |
| Formal experiments | Yosys-based formal tooling / SMT workflow |
| Generic synthesis | Yosys |
| FPGA architecture mapping | Yosys ECP5 flow |
| ASIC physical design | OpenLane 2, OpenROAD |
| Process design kit | SKY130 |
| Layout inspection | KLayout |
| DRC / layout processing | Magic |
| LVS | Netgen |
| Automation | Bash, Python |
| Version control | Git, GitHub |

---

## Engineering scope and limitations

- No ASIC has been fabricated.
- No FPGA board implementation or physical hardware test is claimed.
- No radiation testing, single-event-effect testing, or radiation qualification has been performed.
- Fault-injection results depend on modeled fault locations, fault definitions, and exercised scenarios.
- TMR does not inherently protect against common-mode faults, voter faults, shared-logic faults, or every multi-lane failure.
- The SECDED SMT proof timed out; it is not a formal pass.
- The watchdog formal result is an output-invariant check, not a complete temporal proof of the full recovery sequence.
- ECP5 results are synthesis and mapping reports, not place-and-route, bitstream, or board-validation results.
- ASIC setup timing is not closed; the reported maximum-corner WNS is negative.
- Maximum-slew, maximum-fanout, and maximum-capacitance violations remain in the final timing/electrical reports.
- DRC/LVS passes do not establish timing closure, electrical signoff, fabrication readiness, or flight qualification.
- The implementation is not intended for deployment in a spacecraft or other safety-critical operational system.

---

## License

This repository is released under the **MIT License**. It permits use, modification, distribution, sublicensing, and private use subject to the conditions below. The software and design materials are provided without warranty.

Copyright (c) 2026 SaiPrabha C Y

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
