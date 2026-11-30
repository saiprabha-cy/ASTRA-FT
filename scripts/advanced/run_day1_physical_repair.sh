#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DESIGN_DIR="$ROOT/asic/openlane"

IMAGE="ghcr.io/efabless/openlane2:2.3.10"
BASELINE_TAG="RUN_2026-11-26_17-07-12"

CONFIG="$DESIGN_DIR/astra_ft_system_repair.json"
BASELINE="$DESIGN_DIR/runs/$BASELINE_TAG"

RUN_TAG="${1:-ASTRA_FT_DAY1_REPAIR_$(date -u +%Y%m%d_%H%M%S)}"
NEW_RUN="$DESIGN_DIR/runs/$RUN_TAG"

REPORT_DIR="$ROOT/reports/advanced/day1/repair"

echo "============================================================"
echo " ASTRA-FT DAY 1 PHYSICAL REPAIR"
echo "============================================================"
echo "Project       : $ROOT"
echo "Design        : $DESIGN_DIR"
echo "OpenLane      : $IMAGE"
echo "Baseline      : $BASELINE_TAG"
echo "New run       : $RUN_TAG"
echo "Configuration : $CONFIG"
echo "============================================================"

if [[ ! -d "$ROOT" ]]; then
    echo "[ERROR] Project root not found."
    exit 1
fi

if [[ ! -d "$BASELINE" ]]; then
    echo "[ERROR] Preserved baseline is missing:"
    echo "        $BASELINE"
    exit 1
fi

if [[ ! -f "$CONFIG" ]]; then
    echo "[ERROR] Repair configuration is missing:"
    echo "        $CONFIG"
    exit 1
fi

if [[ -e "$NEW_RUN" ]]; then
    echo "[ERROR] Run tag already exists. Refusing to overwrite:"
    echo "        $NEW_RUN"
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    echo "[ERROR] Docker is not installed or not in PATH."
    exit 1
fi

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    echo "[ERROR] Required OpenLane image is not available:"
    echo "        $IMAGE"
    exit 1
fi

if [[ ! -d "$HOME/.volare" ]]; then
    echo "[ERROR] Volare directory not found:"
    echo "        $HOME/.volare"
    exit 1
fi

PDK_ROOT="$(
python3 - "$BASELINE/resolved.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    data = json.load(f)

print(data.get("PDK_ROOT", ""))
PY
)"

if [[ -z "$PDK_ROOT" || ! -d "$PDK_ROOT/sky130A" ]]; then
    echo "[ERROR] Could not validate the PDK root from baseline resolved.json."
    echo "        PDK_ROOT=$PDK_ROOT"
    exit 1
fi

echo
echo "========== VALIDATION =========="
echo "[PASS] Baseline exists."
echo "[PASS] Repair configuration exists."
echo "[PASS] Docker image exists."
echo "[PASS] Volare directory exists."
echo "[PASS] SKY130A PDK root exists."
echo
echo "PDK_ROOT=$PDK_ROOT"

echo
echo "========== SOURCE FILE VALIDATION =========="

for source in \
    replica_core.sv \
    majority_voter.sv \
    astra_tmr_subsystem.sv \
    secded_encoder_32.sv \
    secded_decoder_32.sv \
    ecc_memory_32.sv \
    ecc_scrubber_32.sv \
    watchdog_recovery_fsm.sv \
    astra_ft_system.sv
do
    if [[ ! -f "$DESIGN_DIR/src/$source" ]]; then
        echo "[ERROR] Missing RTL source: $DESIGN_DIR/src/$source"
        exit 1
    fi
    echo "[PASS] $source"
done

echo
echo "========== CONFIGURATION VALIDATION =========="

python3 -m json.tool "$CONFIG" >/dev/null
echo "[PASS] JSON syntax valid."

mkdir -p "$REPORT_DIR"

echo
echo "========== OPENLANE VERSION =========="

docker run --rm \
    --volume "$ROOT:$ROOT" \
    --volume "$HOME/.volare:$HOME/.volare:ro" \
    --workdir "$DESIGN_DIR" \
    "$IMAGE" \
    openlane --version

echo
echo "========== STARTING NEW OPENLANE RUN =========="
echo "The November 26 baseline will not be modified."
echo

set +e

docker run --rm --init \
    --volume "$ROOT:$ROOT" \
    --volume "$HOME/.volare:$HOME/.volare:ro" \
    --workdir "$DESIGN_DIR" \
    --env "PDK_ROOT=$PDK_ROOT" \
    "$IMAGE" \
    openlane \
        --manual-pdk \
        --pdk-root "$PDK_ROOT" \
        --pdk sky130A \
        --scl sky130_fd_sc_hd \
        --run-tag "$RUN_TAG" \
        --flow Classic \
        --jobs 4 \
        astra_ft_system_repair.json

FLOW_STATUS=$?

set -e

echo
echo "========== OPENLANE EXIT STATUS =========="

if [[ "$FLOW_STATUS" -eq 0 ]]; then
    echo "[PASS] OpenLane returned success."
else
    echo "[WARNING] OpenLane returned exit code $FLOW_STATUS."
    echo "          The run directory and partial reports will be retained."
fi

echo
echo "========== RUN DIRECTORY =========="

if [[ -d "$NEW_RUN" ]]; then
    echo "$NEW_RUN"
else
    echo "[WARNING] Expected run directory not found:"
    echo "$NEW_RUN"
fi

echo
echo "========== BASELINE PRESERVATION CHECK =========="

if [[ -d "$BASELINE" ]]; then
    echo "[PASS] Original baseline still exists."
else
    echo "[ERROR] Original baseline is missing."
    exit 1
fi

echo
echo "========== AUTOMATED COMPARISON =========="

python3 "$ROOT/scripts/advanced/compare_day1_physical_runs.py" \
    --baseline "$BASELINE" \
    --candidate "$NEW_RUN" \
    --output "$REPORT_DIR"

COMPARE_STATUS=$?

echo
echo "========== FINAL STATUS =========="

if [[ "$FLOW_STATUS" -eq 0 && "$COMPARE_STATUS" -eq 0 ]]; then
    echo "[PASS] Physical run and comparison completed."
else
    echo "[WARNING] Physical run or comparison needs investigation."
fi

echo
echo "Reports: $REPORT_DIR"

exit "$FLOW_STATUS"
