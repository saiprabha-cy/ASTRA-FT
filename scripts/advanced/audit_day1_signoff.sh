#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RUN="$ROOT/asic/openlane/runs/ASTRA_FT_DAY1_REPAIR_20261130_124004"
OUT="$ROOT/reports/advanced/day1/final"

mkdir -p "$OUT"

if [[ ! -d "$RUN" ]]; then
    echo "[ERROR] Candidate run not found: $RUN"
    exit 1
fi

REPORT="$OUT/day1_signoff_audit.txt"
exec > >(tee "$REPORT") 2>&1

echo "============================================================"
echo " ASTRA-FT DAY 1 SIGNOFF AUDIT"
echo "============================================================"
echo "Run: $RUN"
echo "Date: $(date -Is)"

echo
echo "========== 1. FINAL PHYSICAL ARTIFACTS =========="

for f in \
    final/gds/astra_ft_system.gds \
    final/def/astra_ft_system.def \
    final/lef/astra_ft_system.lef \
    final/metrics.json \
    final/metrics.csv
do
    if [[ -s "$RUN/$f" ]]; then
        stat -c 'PRESENT | %s bytes | %n' "$RUN/$f"
    else
        echo "MISSING | $f"
    fi
done

echo
echo "========== 2. ALL SPEF FILES =========="
find "$RUN" -type f \( -iname '*.spef' -o -iname '*.gz' \) \
    -printf '%s bytes | %p\n' | sort -k2 || true

echo
echo "========== 3. OPENROAD STAGES =========="
find "$RUN" -maxdepth 2 -type d \
    \( -iname '*openroad*' -o -iname '*odb*' \) \
    -printf '%f\n' | sort -V

echo
echo "========== 4. KLAYOUT STAGES AND REPORTS =========="
find "$RUN" -type f \
    \( -iname '*klayout*' -o -iname '*drc*' -o -iname '*xor*' \) \
    -printf '%s bytes | %p\n' | sort -k2

echo
echo "========== 5. MAGIC AND LVS REPORTS =========="
find "$RUN" -type f \
    \( -iname '*magic*.rpt' -o -iname '*lvs*.rpt' \
       -o -iname '*lvs*.json' \) \
    -printf '%s bytes | %p\n' | sort -k2

echo
echo "========== 6. FINAL CHECKER STATES =========="

for stage in \
    71-checker-lvs \
    72-checker-setupviolations \
    73-checker-holdviolations \
    74-checker-maxslewviolations \
    75-checker-maxcapviolations
do
    echo
    echo "----- $stage -----"
    if [[ -f "$RUN/$stage/state_out.json" ]]; then
        python3 -m json.tool "$RUN/$stage/state_out.json"
    else
        echo "No state_out.json at this path."
    fi
done

echo
echo "========== 7. FINAL ANTENNA / DRC / LVS REPORTS =========="

find "$RUN" -type f \
    \( -iname '*antenna*.rpt' -o -iname '*antenna*.json' \
       -o -iname '*drc*.rpt' -o -iname '*drc*.json' \
       -o -iname '*lvs*.rpt' -o -iname '*lvs*.json' \) \
    -print

echo
echo "========== 8. FINAL METRIC FILTER =========="

python3 - "$RUN/final/metrics.json" <<'PY'
import json
import sys

path = sys.argv[1]

with open(path, encoding="utf-8") as f:
    data = json.load(f)

terms = (
    "antenna", "slew", "transition", "fanout", "cap",
    "setup", "hold", "wns", "tns", "drc", "lvs",
    "diode", "area", "wirelength"
)

def walk(obj, prefix=""):
    if isinstance(obj, dict):
        for k, v in obj.items():
            key = f"{prefix}.{k}" if prefix else k
            if any(t in key.lower() for t in terms):
                if not isinstance(v, (dict, list)):
                    print(f"{key}: {v}")
            walk(v, key)
    elif isinstance(obj, list):
        for i, v in enumerate(obj):
            walk(v, f"{prefix}[{i}]")

walk(data)
PY

echo
echo "========== 9. OPENROAD / KLAYOUT / DRC / LVS LOG SUMMARY =========="

find "$RUN" -type f \( -iname '*.log' -o -iname '*.txt' \) -print0 |
while IFS= read -r -d '' f; do
    if grep -Eiq \
       'Antenna|LVS Done|Circuits match|DRC.*(violation|error)|setup violations|Max Slew|Max Cap|KLayout|OpenROAD' \
       "$f"; then
        echo
        echo "----- $f -----"
        grep -Ein \
          'Antenna|LVS Done|Circuits match|DRC.*(violation|error)|setup violations|Max Slew|Max Cap|KLayout|OpenROAD' \
          "$f" | tail -30 || true
    fi
done

echo
echo "========== 10. INSTALLED HOST TOOL VERSIONS =========="

for tool in openroad klayout magic netgen sta yosys docker; do
    if command -v "$tool" >/dev/null 2>&1; then
        echo "----- $tool -----"
        "$tool" --version 2>&1 | head -5 || true
    else
        echo "$tool: not installed on host PATH"
    fi
done

echo
echo "========== 11. BASELINE PRESERVATION =========="

BASE="$ROOT/asic/openlane/runs/RUN_2026-11-26_17-07-12"

if [[ -s "$BASE/final/gds/astra_ft_system.gds" ]]; then
    echo "[PASS] Original baseline GDS preserved."
else
    echo "[ERROR] Original baseline GDS missing."
fi

echo
echo "========== AUDIT COMPLETE =========="
echo "Report: $REPORT"
