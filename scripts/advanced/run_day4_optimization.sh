#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

mkdir -p reports/advanced/day4
mkdir -p sim/logs/day4
mkdir -p sim/tb/day4

BASE_TMR="rtl/tmr/astra_tmr_subsystem.sv"
OPT_TMR="advanced/day4/rtl/astra_tmr_subsystem_preserved.sv"

COMMON_RTL=(
    rtl/tmr/replica_core.sv
    rtl/tmr/majority_voter.sv
)

SYSTEM_RTL=(
    rtl/tmr/replica_core.sv
    rtl/tmr/majority_voter.sv
    rtl/ecc/secded_encoder_32.sv
    rtl/ecc/secded_decoder_32.sv
    rtl/memory/ecc_memory_32.sv
    rtl/scrubber/ecc_scrubber_32.sv
    rtl/recovery/watchdog_recovery_fsm.sv
    rtl/top/astra_ft_system.sv
)

echo "=================================================="
echo " ASTRA-FT DAY 4 SYNTHESIS / ARCHITECTURE ANALYSIS"
echo "=================================================="

for tool in yosys iverilog vvp verilator python3; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool missing: $tool"
        exit 1
    fi
done

echo
echo "Yosys: $(yosys -V)"
echo "Icarus: $(iverilog -V 2>&1 | head -n 1)"
echo "Verilator: $(verilator --version)"

# --------------------------------------------------
# 1. Baseline full-system synthesis
# --------------------------------------------------

echo
echo "[1/6] Baseline full-system synthesis"

yosys -p "
    read_verilog -sv ${COMMON_RTL[*]} ${BASE_TMR} \
        rtl/ecc/secded_encoder_32.sv \
        rtl/ecc/secded_decoder_32.sv \
        rtl/memory/ecc_memory_32.sv \
        rtl/scrubber/ecc_scrubber_32.sv \
        rtl/recovery/watchdog_recovery_fsm.sv \
        rtl/top/astra_ft_system.sv
    hierarchy -check -top astra_ft_system
    synth -top astra_ft_system
    check
    stat
    write_json reports/advanced/day4/baseline_system.json
" 2>&1 | tee sim/logs/day4/baseline_synthesis.log

test -s reports/advanced/day4/baseline_system.json

# --------------------------------------------------
# 2. Hierarchy-preserved candidate synthesis
# --------------------------------------------------

echo
echo "[2/6] Hierarchy-preserved candidate synthesis"

yosys -p "
    read_verilog -sv ${COMMON_RTL[*]} ${OPT_TMR} \
        rtl/ecc/secded_encoder_32.sv \
        rtl/ecc/secded_decoder_32.sv \
        rtl/memory/ecc_memory_32.sv \
        rtl/scrubber/ecc_scrubber_32.sv \
        rtl/recovery/watchdog_recovery_fsm.sv \
        rtl/top/astra_ft_system.sv
    hierarchy -check -top astra_ft_system
    synth -top astra_ft_system
    check
    stat
    write_json reports/advanced/day4/preserved_system.json
" 2>&1 | tee sim/logs/day4/preserved_synthesis.log

test -s reports/advanced/day4/preserved_system.json

# Validate JSON output.
python3 -m json.tool \
    reports/advanced/day4/baseline_system.json \
    > /dev/null

python3 -m json.tool \
    reports/advanced/day4/preserved_system.json \
    > /dev/null

# --------------------------------------------------
# 3. Baseline fault campaign
# --------------------------------------------------

echo
echo "[3/6] Baseline Day 3 fault campaign regression"

iverilog -g2012 -Wall \
    -s tb_tmr_fault_campaign \
    -o sim/tb/day4/baseline_fault_campaign.vvp \
    rtl/tmr/replica_core.sv \
    rtl/tmr/majority_voter.sv \
    rtl/tmr/astra_tmr_subsystem.sv \
    tb/fault_campaign/tb_tmr_fault_campaign.sv \
    2>&1 | tee sim/logs/day4/baseline_campaign_compile.log

vvp sim/tb/day4/baseline_fault_campaign.vvp \
    2>&1 | tee sim/logs/day4/baseline_campaign.log

grep -q "DAY 3 CAMPAIGN: PASS" \
    sim/logs/day4/baseline_campaign.log

# --------------------------------------------------
# 4. Candidate fault campaign
# --------------------------------------------------

echo
echo "[4/6] Candidate Day 3 fault campaign regression"

iverilog -g2012 -Wall \
    -s tb_tmr_fault_campaign \
    -o sim/tb/day4/preserved_fault_campaign.vvp \
    rtl/tmr/replica_core.sv \
    rtl/tmr/majority_voter.sv \
    "$OPT_TMR" \
    tb/fault_campaign/tb_tmr_fault_campaign.sv \
    2>&1 | tee sim/logs/day4/preserved_campaign_compile.log

vvp sim/tb/day4/preserved_fault_campaign.vvp \
    2>&1 | tee sim/logs/day4/preserved_campaign.log

grep -q "DAY 3 CAMPAIGN: PASS" \
    sim/logs/day4/preserved_campaign.log

# --------------------------------------------------
# 5. Verilator lint on candidate integrated system
# --------------------------------------------------

echo
echo "[5/6] Verilator lint"

verilator --lint-only \
    --Wno-fatal \
    --top-module astra_ft_system \
    rtl/tmr/replica_core.sv \
    rtl/tmr/majority_voter.sv \
    "$OPT_TMR" \
    rtl/ecc/secded_encoder_32.sv \
    rtl/ecc/secded_decoder_32.sv \
    rtl/memory/ecc_memory_32.sv \
    rtl/scrubber/ecc_scrubber_32.sv \
    rtl/recovery/watchdog_recovery_fsm.sv \
    rtl/top/astra_ft_system.sv \
    2>&1 | tee sim/logs/day4/verilator_lint.log

# --------------------------------------------------
# 6. Generate report
# --------------------------------------------------

echo
echo "[6/6] Generating Day 4 report"

{
    echo "# ASTRA-FT — Day 4 Architecture and Synthesis Report"
    echo
    echo "## Environment"
    echo
    echo "- Yosys: $(yosys -V)"
    echo "- Icarus: $(iverilog -V 2>&1 | head -n 1)"
    echo "- Verilator: $(verilator --version)"
    echo
    echo "## Objective"
    echo
    echo "Evaluate whether preserving the three TMR replica hierarchy"
    echo "boundaries prevents synthesis from merging equivalent replica logic."
    echo
    echo "## Implementations"
    echo
    echo "- Baseline: rtl/tmr/astra_tmr_subsystem.sv"
    echo "- Candidate: advanced/day4/rtl/astra_tmr_subsystem_preserved.sv"
    echo
    echo "## Synthesis evidence"
    echo
    echo "- Baseline log: sim/logs/day4/baseline_synthesis.log"
    echo "- Candidate log: sim/logs/day4/preserved_synthesis.log"
    echo "- Baseline JSON: reports/advanced/day4/baseline_system.json"
    echo "- Candidate JSON: reports/advanced/day4/preserved_system.json"
    echo
    echo "## Functional regression"
    echo
    echo "- Baseline campaign: sim/logs/day4/baseline_campaign.log"
    echo "- Candidate campaign: sim/logs/day4/preserved_campaign.log"
    echo
    echo "## Lint"
    echo
    echo "- Verilator log: sim/logs/day4/verilator_lint.log"
    echo
    echo "## Interpretation"
    echo
    echo "The candidate is accepted only if both fault campaigns pass and"
    echo "the synthesis evidence confirms that replica hierarchy is retained."
    echo "Resource changes must be evaluated from the actual Yosys reports."
    echo
    echo "This is generic RTL synthesis evidence, not FPGA place-and-route"
    echo "timing, routed area, radiation qualification, or hardware validation."
    echo
    echo "## Status"
    echo
    echo "Runner completed all required commands. Review synthesis statistics"
    echo "and hierarchy evidence before declaring the optimization accepted."
} > reports/advanced/day4/day4_report.md

echo
echo "=================================================="
echo " DAY 4 RUNNER COMPLETED"
echo "=================================================="
echo "Report: reports/advanced/day4/day4_report.md"
echo "Baseline synthesis: sim/logs/day4/baseline_synthesis.log"
echo "Candidate synthesis: sim/logs/day4/preserved_synthesis.log"
echo "Baseline campaign: sim/logs/day4/baseline_campaign.log"
echo "Candidate campaign: sim/logs/day4/preserved_campaign.log"
echo "Verilator lint: sim/logs/day4/verilator_lint.log"
echo
echo "IMPORTANT: Inspect synthesis statistics and hierarchy"
echo "before accepting the candidate as an optimization."
