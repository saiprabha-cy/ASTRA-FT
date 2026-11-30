#!/usr/bin/env bash

set -u

ROOT="$(pwd)"
OUT="$ROOT/reports/advanced/day1/analysis"
mkdir -p "$OUT"

LOG="$OUT/repair_tool_audit.txt"

{
    echo "=========================================="
    echo " ASTRA-FT DAY 1 — REPAIR TOOL AUDIT"
    echo "=========================================="
    echo "Date: $(date -Is)"
    echo "Repository: $ROOT"

    echo
    echo "===== TOOL AVAILABILITY ====="

    for tool in openroad yosys openlane klayout magic netgen python3; do
        echo
        echo "--- $tool ---"

        if command -v "$tool" >/dev/null 2>&1; then
            command -v "$tool"

            case "$tool" in
                openroad)
                    openroad -version 2>&1 || true
                    ;;
                yosys)
                    yosys -V 2>&1 || true
                    ;;
                openlane)
                    openlane --version 2>&1 || true
                    ;;
                klayout)
                    klayout -v 2>&1 || true
                    ;;
                magic)
                    magic -version 2>&1 || true
                    ;;
                netgen)
                    netgen -version 2>&1 || true
                    ;;
                python3)
                    python3 --version 2>&1 || true
                    ;;
            esac
        else
            echo "NOT FOUND"
        fi
    done

    echo
    echo "===== OPENROAD COMMAND DISCOVERY ====="

    if command -v openroad >/dev/null 2>&1; then
        openroad -no_init -exit <<'TCL'
puts "OPENROAD COMMAND DISCOVERY"
puts "repair_design exists: [expr {[llength [info commands repair_design]] > 0}]"
puts "repair_timing exists: [expr {[llength [info commands repair_timing]] > 0}]"
puts "repair_antennas exists: [expr {[llength [info commands repair_antennas]] > 0}]"
puts "estimate_parasitics exists: [expr {[llength [info commands estimate_parasitics]] > 0}]"
puts "set_wire_rc exists: [expr {[llength [info commands set_wire_rc]] > 0}]"
puts "buffer_ports exists: [expr {[llength [info commands buffer_ports]] > 0}]"
puts "remove_buffers exists: [expr {[llength [info commands remove_buffers]] > 0}]"
puts "Available repair-related commands:"
foreach command [lsort [info commands repair*]] {
    puts $command
}
TCL
    else
        echo "OpenROAD unavailable."
    fi

    echo
    echo "===== BASELINE RUN DIRECTORY ====="

    BASE_RUN="asic/openlane/runs/RUN_2026-11-26_17-07-12"

    if [ -d "$BASE_RUN" ]; then
        find "$BASE_RUN" -maxdepth 3 -type d -printf '%p\n' | sort
    else
        echo "Baseline run directory not found."
    fi

    echo
    echo "===== CONFIG / FLOW SCRIPTS ====="

    find asic/openlane -type f \
        \( -name '*.tcl' -o -name '*.json' -o -name '*.yaml' -o -name '*.yml' \) \
        -printf '%p\n' 2>/dev/null | sort

    echo
    echo "===== REPAIR-RELATED FLOW COMMANDS ====="

    grep -RniE \
        'repair_design|repair_timing|repair_antennas|antenna|buffer|resiz|slew|fanout' \
        asic/openlane \
        2>/dev/null | head -1000 || true

    echo
    echo "===== OPENLANE RUN SCRIPT LOCATIONS ====="

    find "$BASE_RUN" -type f \
        \( -name '*.tcl' -o -name '*.sh' \) \
        -printf '%p\n' 2>/dev/null | sort

} > "$LOG" 2>&1

echo "Repair-tool audit completed."
echo "Output: $LOG"
