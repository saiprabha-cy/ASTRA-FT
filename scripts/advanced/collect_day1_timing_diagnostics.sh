#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RUN="$ROOT/asic/openlane/runs/ASTRA_FT_DAY1_REPAIR_20261130_124004"
OUT="$ROOT/reports/advanced/day1/final/day1_timing_diagnostics.txt"

if [[ ! -d "$RUN" ]]; then
    echo "[ERROR] Physical run not found: $RUN"
    exit 1
fi

mkdir -p "$(dirname "$OUT")"

{
    echo "============================================================"
    echo " ASTRA-FT DAY 1 TIMING / CONSTRAINT DIAGNOSTICS"
    echo "============================================================"
    echo "Run: $RUN"
    echo "Date: $(date -Is)"

    echo
    echo "========== 1. SOURCE CONFIGURATION FILES =========="
    find "$ROOT/asic/openlane" -maxdepth 5 -type f \
        \( -iname '*.json' -o -iname '*.tcl' -o -iname '*.sdc' \) \
        ! -path '*/runs/*' \
        -printf '%p\n' | sort

    echo
    echo "========== 2. TIMING-RELATED CONFIGURATION =========="
    grep -RInE \
        'CLOCK_PERIOD|CLOCK_PORT|CLOCK_NET|PNR_SDC_FILE|SIGNOFF_SDC_FILE|SDC_FILE|INPUT_DELAY|OUTPUT_DELAY|MAX_FANOUT|MAX_SLEW|MAX_CAP|UTILIZATION|DIE_AREA|CORE_AREA' \
        "$ROOT/asic/openlane" \
        --include='*.json' --include='*.tcl' --include='*.sdc' \
        --exclude-dir=runs 2>/dev/null || true

    echo
    echo "========== 3. SDC FILES IN THE COMPLETED RUN =========="
    find "$RUN" -type f -iname '*.sdc' -print | sort

    while IFS= read -r sdc; do
        echo
        echo "----- $sdc -----"
        grep -nE \
            'create_clock|create_generated_clock|set_clock|set_input_delay|set_output_delay|set_driving_cell|set_input_transition|set_load|set_false_path|set_multicycle_path|set_max_delay|set_min_delay|set_clock_uncertainty|set_clock_latency|set_max_fanout|set_max_transition|set_max_capacitance' \
            "$sdc" || true
    done < <(find "$RUN" -type f -iname '*.sdc' | sort)

    echo
    echo "========== 4. WARNING LOG =========="
    if [[ -f "$RUN/warning.log" ]]; then
        cat "$RUN/warning.log"
    else
        echo "[No warning.log found]"
    fi

    echo
    echo "========== 5. POST-CTS RESIZER DETAILS =========="
    RESIZER="$RUN/36-openroad-resizertimingpostcts/openroad-resizertimingpostcts.log"
    if [[ -f "$RESIZER" ]]; then
        grep -n -B 8 -A 12 -E \
            'setup violations|Unable to repair|max slew|max capacitance|max fanout|repair_design|repair_timing|Resizer' \
            "$RESIZER" || true
    else
        echo "[Post-CTS resizer log not found]"
    fi

    echo
    echo "========== 6. POST-ROUTING REPAIR DETAILS =========="
    for f in \
        "$RUN/40-openroad-repairdesignpostgrt/openroad-repairdesignpostgrt.log" \
        "$RUN/43-openroad-repairantennas/2-openroad-checkantennas/reports/antenna_summary.rpt" \
        "$RUN/47-openroad-checkantennas-1/reports/antenna_summary.rpt"
    do
        if [[ -f "$f" ]]; then
            echo
            echo "----- $f -----"
            grep -n -B 4 -A 8 -E \
                'violation|antenna|repair|slew|capacitance|fanout|error|warning|passed' \
                "$f" | head -n 160 || true
        fi
    done

    echo
    echo "========== 7. POST-PNR STA CORNER SUMMARIES =========="
    while IFS= read -r log; do
        echo
        echo "----- $log -----"
        grep -nE \
            'Startpoint:|Endpoint:|Path Group:|Path Type:|slack|data arrival time|data required time|tns|wns|setup violation count|hold violation count|max slew violation count|max cap violation count|max fanout violation count|Warning:|Error:' \
            "$log" | head -n 100 || true
    done < <(find "$RUN/56-openroad-stapostpnr" -type f -name 'sta.log' | sort)

    echo
    echo "========== 8. TIMING / ELECTRICAL REPORT FILES =========="
    find "$RUN" -type f \
        \( -iname '*timing*' -o -iname '*setup*' -o -iname '*slew*' \
           -o -iname '*capacitance*' -o -iname '*fanout*' \
           -o -iname '*sta*.rpt' -o -iname '*path*.rpt' \) \
        -printf '%s bytes | %p\n' | sort -k2

    echo
    echo "========== 9. KLAYOUT DRC SUMMARY =========="
    KLAYOUT_JSON="$RUN/65-klayout-drc/reports/drc_violations.klayout.json"
    if [[ -f "$KLAYOUT_JSON" ]]; then
        python3 - "$KLAYOUT_JSON" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = json.load(f)

print("Report:", path)
print("Root type:", type(data).__name__)

if isinstance(data, dict):
    print("Root keys:", list(data.keys()))
    for key, value in data.items():
        if isinstance(value, (str, int, float, bool)) or value is None:
            print(f"{key}: {value}")
        elif isinstance(value, list):
            print(f"{key}: list with {len(value)} entries")
        elif isinstance(value, dict):
            print(f"{key}: object with keys {list(value.keys())[:30]}")

print("\nFirst 100 lines of source JSON:")
with open(path, encoding="utf-8") as f:
    for i, line in enumerate(f):
        if i >= 100:
            break
        print(line.rstrip())
PY
    else
        echo "[KLayout JSON report not found]"
    fi

    echo
    echo "========== 10. MAGIC DRC SUMMARY =========="
    MAGIC="$RUN/64-magic-drc/reports/drc_violations.magic.rpt"
    if [[ -f "$MAGIC" ]]; then
        cat "$MAGIC"
    else
        echo "[Magic DRC report not found]"
    fi

    echo
    echo "========== 11. LVS SUMMARY =========="
    LVS="$RUN/70-netgen-lvs/reports/lvs.netgen.rpt"
    if [[ -f "$LVS" ]]; then
        grep -n -i -B 3 -A 5 \
            -E 'Circuits match|mismatch|property|unmatched|LVS Done|error|fail' \
            "$LVS" | tail -n 100 || true
    else
        echo "[LVS report not found]"
    fi

    echo
    echo "========== 12. FINAL METRICS: CRITICAL VALUES =========="
    python3 - "$RUN/final/metrics.json" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    metrics = json.load(f)

terms = (
    "timing__setup",
    "timing__hold",
    "max_slew",
    "max_fanout",
    "max_cap",
    "antenna__",
    "route__drc",
    "klayout__drc",
    "magic__drc",
    "xor_difference",
    "lvs_",
    "unannotated_net",
)

for key in sorted(metrics):
    if any(term in key for term in terms):
        print(f"{key}: {metrics[key]}")
PY

    echo
    echo "========== 13. FINAL ARTIFACT PRESENCE =========="
    for f in \
        "$RUN/final/gds/astra_ft_system.gds" \
        "$RUN/final/def/astra_ft_system.def" \
        "$RUN/final/lef/astra_ft_system.lef" \
        "$RUN/final/metrics.json" \
        "$RUN/final/spef/min/astra_ft_system.min.spef" \
        "$RUN/final/spef/nom/astra_ft_system.nom.spef" \
        "$RUN/final/spef/max/astra_ft_system.max.spef"
    do
        if [[ -s "$f" ]]; then
            stat -c 'PRESENT | %s bytes | %n' "$f"
        else
            echo "MISSING | $f"
        fi
    done

    echo
    echo "========== DIAGNOSTIC COLLECTION COMPLETE =========="
    echo "Output: $OUT"

} 2>&1 | tee "$OUT"
