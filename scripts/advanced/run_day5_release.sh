#!/usr/bin/env bash

set -uo pipefail

# ============================================================
# ASTRA-FT DAY 5 — FINAL INTEGRATION, REGRESSION AND RELEASE
# ============================================================

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

RUN_ID="$(date +%Y%m%d_%H%M%S)"

SIM_DIR="sim/tb/day5_release/$RUN_ID"
LOG_DIR="sim/logs/day5_release/$RUN_ID"
OUT_DIR="reports/advanced/day5_release/$RUN_ID"
RUN_CWD="$ROOT/sim/day5_release_run_$RUN_ID"

mkdir -p \
    "$SIM_DIR" \
    "$LOG_DIR" \
    "$OUT_DIR/synthesis" \
    "$RUN_CWD/sim/waveforms/day4" \
    "$RUN_CWD/sim/waveforms/day5"

echo "============================================================"
echo " ASTRA-FT DAY 5 — FINAL RELEASE REGRESSION"
echo "============================================================"
echo "Project : $ROOT"
echo "Run ID  : $RUN_ID"
echo

# ------------------------------------------------------------
# 1. Required tools
# ------------------------------------------------------------

for tool in iverilog vvp yosys; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool not found: $tool"
        exit 1
    fi
done

echo "Tool versions:"
echo "Icarus  : $(iverilog -V 2>&1 | head -n 1)"
echo "Yosys   : $(yosys -V 2>&1)"
echo "Verilator: $(verilator --version 2>&1 || echo 'Not installed')"
echo

# ------------------------------------------------------------
# 2. Regression bookkeeping
# ------------------------------------------------------------

CAMPAIGN_NAMES=()
CAMPAIGN_STATUS=()

CAMPAIGN_FAILURES=0

run_campaign() {
    local name="$1"
    local top="$2"
    local marker="$3"

    shift 3

    local sim="$SIM_DIR/${name}.vvp"
    local compile_log="$LOG_DIR/${name}_compile.log"
    local run_log="$LOG_DIR/${name}_run.log"

    echo
    echo "------------------------------------------------------------"
    echo "CAMPAIGN: $name"
    echo "TOP     : $top"
    echo "------------------------------------------------------------"

    CAMPAIGN_NAMES+=("$name")

    # Compile
    if ! iverilog -g2012 -Wall \
        -s "$top" \
        -o "$sim" \
        "$@" \
        >"$compile_log" 2>&1; then

        echo "FAIL: Compilation failed."
        echo "See: $compile_log"

        CAMPAIGN_STATUS+=("FAIL — COMPILE")
        CAMPAIGN_FAILURES=$((CAMPAIGN_FAILURES + 1))
        return
    fi

    echo "Compilation: PASS"

    # Run in an isolated working directory.
    # This prevents old waveform files from being overwritten.
    if ! (
        cd "$RUN_CWD"
        vvp "$ROOT/$sim"
    ) >"$run_log" 2>&1; then

        echo "FAIL: Simulation returned a non-zero exit status."
        echo "See: $run_log"

        CAMPAIGN_STATUS+=("FAIL — SIMULATION")
        CAMPAIGN_FAILURES=$((CAMPAIGN_FAILURES + 1))
        return
    fi

    # Verify the testbench's own PASS marker.
    if grep -Fq "$marker" "$run_log"; then
        echo "Simulation: PASS"
        echo "Marker    : $marker"
        CAMPAIGN_STATUS+=("PASS")
    else
        echo "FAIL: Expected PASS marker not found."
        echo "Expected: $marker"
        echo "See: $run_log"

        CAMPAIGN_STATUS+=("FAIL — MARKER")
        CAMPAIGN_FAILURES=$((CAMPAIGN_FAILURES + 1))
    fi
}

# ------------------------------------------------------------
# 3. Day 3 — TMR fault injection campaign
# ------------------------------------------------------------

run_campaign \
    "tmr_fault_campaign" \
    "tb_tmr_fault_campaign" \
    "DAY 3 CAMPAIGN: PASS" \
    rtl/tmr/replica_core.sv \
    rtl/tmr/majority_voter.sv \
    rtl/tmr/astra_tmr_subsystem.sv \
    tb/fault_campaign/tb_tmr_fault_campaign.sv

# ------------------------------------------------------------
# 4. Day 4 — SECDED regression
# ------------------------------------------------------------

run_campaign \
    "secded_full" \
    "tb_day4_secded_full" \
    "DAY 4 SECDED STATUS: PASS" \
    rtl/ecc/secded_encoder_32.sv \
    rtl/ecc/secded_decoder_32.sv \
    tb/day4/tb_day4_secded_full.sv

# ------------------------------------------------------------
# 5. Day 5 — ECC memory regression
# ------------------------------------------------------------

run_campaign \
    "ecc_memory_full" \
    "tb_day5_ecc_memory_full" \
    "DAY 5 ECC MEMORY STATUS: PASS" \
    rtl/ecc/secded_encoder_32.sv \
    rtl/ecc/secded_decoder_32.sv \
    rtl/memory/ecc_memory_32.sv \
    tb/day5/tb_day5_ecc_memory_full.sv

# ------------------------------------------------------------
# 6. Day 6 — ECC scrubber regression
# ------------------------------------------------------------

run_campaign \
    "ecc_scrubber" \
    "tb_ecc_scrubber_32" \
    "SCRUBBER STATUS: PASS" \
    rtl/ecc/secded_encoder_32.sv \
    rtl/ecc/secded_decoder_32.sv \
    rtl/memory/ecc_memory_32.sv \
    rtl/scrubber/ecc_scrubber_32.sv \
    tb/integration/tb_ecc_scrubber_32.sv

# ------------------------------------------------------------
# 7. Day 7 — Watchdog/recovery regression
# ------------------------------------------------------------

run_campaign \
    "watchdog_recovery" \
    "tb_watchdog_recovery_fsm" \
    "WATCHDOG STATUS: PASS" \
    rtl/recovery/watchdog_recovery_fsm.sv \
    tb/unit/tb_watchdog_recovery_fsm.sv

# ------------------------------------------------------------
# 8. Day 8 — Complete integrated system regression
# ------------------------------------------------------------

run_campaign \
    "full_system_integration" \
    "tb_astra_ft_system" \
    "INTEGRATION STATUS: PASS" \
    rtl/tmr/replica_core.sv \
    rtl/tmr/majority_voter.sv \
    rtl/tmr/astra_tmr_subsystem.sv \
    rtl/ecc/secded_encoder_32.sv \
    rtl/ecc/secded_decoder_32.sv \
    rtl/memory/ecc_memory_32.sv \
    rtl/scrubber/ecc_scrubber_32.sv \
    rtl/recovery/watchdog_recovery_fsm.sv \
    rtl/top/astra_ft_system.sv \
    tb/integration/tb_astra_ft_system.sv

# ------------------------------------------------------------
# 9. Integrated generic RTL synthesis
# ------------------------------------------------------------

echo
echo "============================================================"
echo " DAY 5 — INTEGRATED YOSYS SYNTHESIS"
echo "============================================================"

SYNTH_JSON="$OUT_DIR/synthesis/astra_ft_system.json"
SYNTH_NETLIST="$OUT_DIR/synthesis/astra_ft_system_netlist.v"
SYNTH_LOG="$LOG_DIR/yosys_integrated_synthesis.log"

RTL_SOURCES=(
    rtl/tmr/replica_core.sv
    rtl/tmr/majority_voter.sv
    rtl/tmr/astra_tmr_subsystem.sv
    rtl/ecc/secded_encoder_32.sv
    rtl/ecc/secded_decoder_32.sv
    rtl/memory/ecc_memory_32.sv
    rtl/scrubber/ecc_scrubber_32.sv
    rtl/recovery/watchdog_recovery_fsm.sv
    rtl/top/astra_ft_system.sv
)

RTL_STRING="${RTL_SOURCES[*]}"

YOSYS_SCRIPT="
    read_verilog -sv $RTL_STRING
    hierarchy -check -top astra_ft_system
    synth -top astra_ft_system
    check
    stat
    write_json $SYNTH_JSON
    write_verilog $SYNTH_NETLIST
"

if yosys -p "$YOSYS_SCRIPT" >"$SYNTH_LOG" 2>&1; then
    if python3 -m json.tool "$SYNTH_JSON" >/dev/null 2>&1; then
        SYNTH_STATUS="PASS"
        echo "Yosys synthesis: PASS"
        echo "JSON validation: PASS"
    else
        SYNTH_STATUS="FAIL — INVALID JSON"
        echo "FAIL: Yosys JSON validation failed."
    fi
else
    SYNTH_STATUS="FAIL"
    echo "FAIL: Yosys synthesis failed."
fi

echo "Synthesis log : $SYNTH_LOG"
echo "Synthesis JSON: $SYNTH_JSON"
echo "Netlist       : $SYNTH_NETLIST"

# ------------------------------------------------------------
# 10. Verilator lint
# ------------------------------------------------------------

echo
echo "============================================================"
echo " DAY 5 — VERILATOR LINT"
echo "============================================================"

LINT_LOG="$LOG_DIR/verilator_lint.log"

if command -v verilator >/dev/null 2>&1; then

    if verilator \
        --lint-only \
        --Wno-fatal \
        --top-module astra_ft_system \
        "${RTL_SOURCES[@]}" \
        >"$LINT_LOG" 2>&1; then

        LINT_STATUS="PASS — WARNINGS MAY EXIST"
        echo "Verilator lint command: PASS"
    else
        LINT_STATUS="FAIL"
        echo "Verilator lint command: FAIL"
    fi

else
    LINT_STATUS="SKIPPED — NOT INSTALLED"
    echo "Verilator not installed. Lint skipped."
fi

# ------------------------------------------------------------
# 11. Collect waveforms from isolated run directory
# ------------------------------------------------------------

echo
echo "============================================================"
echo " COLLECTING DAY 5 WAVEFORMS"
echo "============================================================"

WAVEFORM_COUNT=0

if [[ -d "$RUN_CWD/sim/waveforms" ]]; then

    while IFS= read -r -d '' file; do

        relative_path="${file#"$RUN_CWD"/}"
        destination="$OUT_DIR/$relative_path"

        mkdir -p "$(dirname "$destination")"
        cp "$file" "$destination"

        WAVEFORM_COUNT=$((WAVEFORM_COUNT + 1))

        echo "Collected: $relative_path"

    done < <(
        find "$RUN_CWD/sim/waveforms" \
            -type f \
            -name "*.vcd" \
            -print0
    )

fi

echo "Waveforms collected: $WAVEFORM_COUNT"

# ------------------------------------------------------------
# 12. Generate release report
# ------------------------------------------------------------

REPORT="$OUT_DIR/day5_release_report.md"

{
    echo "# ASTRA-FT — Day 5 Final Release Report"
    echo
    echo "## Run information"
    echo
    echo "- Run ID: $RUN_ID"
    echo "- Icarus: $(iverilog -V 2>&1 | head -n 1)"
    echo "- Yosys: $(yosys -V 2>&1)"
    echo "- Verilator: $(verilator --version 2>&1 || echo 'Not installed')"
    echo
    echo "## Regression results"
    echo
    echo "| Campaign | Result |"
    echo "|---|---|"

    for i in "${!CAMPAIGN_NAMES[@]}"; do
        echo "| ${CAMPAIGN_NAMES[$i]} | ${CAMPAIGN_STATUS[$i]} |"
    done

    echo
    echo "## Synthesis"
    echo
    echo "- Integrated Yosys synthesis: $SYNTH_STATUS"
    echo "- JSON: \`$SYNTH_JSON\`"
    echo "- Netlist: \`$SYNTH_NETLIST\`"
    echo "- Log: \`$SYNTH_LOG\`"
    echo
    echo "## Lint"
    echo
    echo "- Verilator: $LINT_STATUS"
    echo "- Log: \`$LINT_LOG\`"
    echo
    echo "## Waveforms"
    echo
    echo "- Waveforms collected: $WAVEFORM_COUNT"
    echo "- Location: \`$OUT_DIR/sim/waveforms/\`"
    echo
    echo "## Physical-design status"
    echo
    echo "- Antenna violations: OPEN — prior physical-design evidence reported violations."
    echo "- Maximum slew: OPEN — prior evidence reported warnings."
    echo "- DRC/LVS: historical results are recorded in the earlier project report; this Day 5 runner does not rerun physical verification."
    echo "- Timing closure: NOT CLAIMED."
    echo "- FPGA board validation: NOT PERFORMED."
    echo "- Radiation qualification: NOT PERFORMED."
    echo
    echo "## Verification limitations"
    echo
    echo "- Simulation fault injection is not radiation testing."
    echo "- Common-mode TMR faults can escape majority voting."
    echo "- Two-lane TMR faults are not guaranteed to preserve the correct result."
    echo "- SECDED formal proof timeouts previously recorded remain limitations; simulation results are not a substitute for a completed formal proof."
    echo "- Watchdog formal evidence previously recorded covers output invariants, not a complete sequential temporal proof."
    echo "- Generic Yosys synthesis is not place-and-route timing evidence."
    echo
    echo "## Overall release assessment"
    echo
    if [[ "$CAMPAIGN_FAILURES" -eq 0 && "$SYNTH_STATUS" == "PASS" && "$LINT_STATUS" != "FAIL" ]]; then
        echo "**REGRESSION AND SYNTHESIS PASS.**"
        echo
        echo "This is a simulation and generic-synthesis release result only. Physical-design issues remain open."
    else
        echo "**RELEASE CHECK FAILED OR INCOMPLETE.**"
        echo
        echo "Inspect the individual campaign, synthesis, and lint logs before release."
    fi
    echo
    echo "## Evidence directories"
    echo
    echo "- Simulation binaries: \`$SIM_DIR/\`"
    echo "- Logs: \`$LOG_DIR/\`"
    echo "- Reports and netlist: \`$OUT_DIR/\`"

} > "$REPORT"

# Also publish a convenient latest-report copy.
mkdir -p docs/verification
cp "$REPORT" docs/verification/day5_release_report.md

# ------------------------------------------------------------
# 13. Final status
# ------------------------------------------------------------

echo
echo "============================================================"
echo " DAY 5 RELEASE SUMMARY"
echo "============================================================"

for i in "${!CAMPAIGN_NAMES[@]}"; do
    printf "%-28s %s\n" \
        "${CAMPAIGN_NAMES[$i]}" \
        "${CAMPAIGN_STATUS[$i]}"
done

echo
echo "Yosys synthesis : $SYNTH_STATUS"
echo "Verilator lint  : $LINT_STATUS"
echo "Waveforms       : $WAVEFORM_COUNT"
echo
echo "Report:"
echo "  $REPORT"
echo
echo "Latest report:"
echo "  docs/verification/day5_release_report.md"

if [[ "$CAMPAIGN_FAILURES" -eq 0 && "$SYNTH_STATUS" == "PASS" && "$LINT_STATUS" != "FAIL" ]]; then
    echo
    echo "ASTRA-FT DAY 5 REGRESSION: PASS"
    echo "Physical-design issues remain separately OPEN."
    exit 0
else
    echo
    echo "ASTRA-FT DAY 5 REGRESSION: FAIL"
    echo "Review the generated logs and report."
    exit 1
fi
