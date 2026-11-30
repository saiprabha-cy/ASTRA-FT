#!/usr/bin/env bash
set -u

if [ "$#" -lt 4 ]; then
    echo "Usage: $0 <proof_name> <top_module> <solver> <rtl_and_harness_files...>"
    exit 2
fi

NAME="$1"
TOP="$2"
SOLVER="$3"
shift 3

ROOT="$(pwd)"
OUT="$ROOT/advanced/day2/results/$NAME"
mkdir -p "$OUT"

LOG="$OUT/proof.log"
SMT="$OUT/design.smt2"
TIME_LIMIT="${FORMAL_TIMEOUT_SECONDS:-120}"

{
    echo "ASTRA-FT ADVANCED DAY 2 FORMAL PROOF"
    echo "Proof: $NAME"
    echo "Top: $TOP"
    echo "Solver: $SOLVER"
    echo "Timeout: ${TIME_LIMIT}s"
    echo "Date: $(date -Is)"
    echo "Git commit: $(git rev-parse HEAD)"
    echo
    echo "Source files:"
    printf '%s\n' "$@"
} > "$OUT/metadata.txt"

for source in "$@"; do
    if [ ! -f "$source" ]; then
        echo "ERROR: Missing source file: $source" | tee "$LOG"
        echo "ERROR" > "$OUT/status.txt"
        exit 3
    fi
done

set +e

yosys -p "
    read_verilog -formal -sv $*
    prep -top $TOP
    check
    write_smt2 -wires $SMT
" > "$OUT/yosys.log" 2>&1

YOSYS_STATUS=$?

if [ "$YOSYS_STATUS" -ne 0 ]; then
    echo "YOSYS_ELABORATION_ERROR" | tee "$LOG"
    echo "ERROR" > "$OUT/status.txt"
    exit "$YOSYS_STATUS"
fi

timeout --signal=INT --kill-after=10 "$TIME_LIMIT" \
    yosys-smtbmc \
        -s "$SOLVER" \
        -t 1 \
        --presat \
        --dump-vcd "$OUT/counterexample.vcd" \
        "$SMT" > "$LOG" 2>&1

SMTBMC_STATUS=$?

set -e

cat "$LOG"

if grep -q "Status: PASSED" "$LOG"; then
    echo "PASS" > "$OUT/status.txt"
elif grep -q "Status: FAILED" "$LOG"; then
    echo "FAIL" > "$OUT/status.txt"
elif [ "$SMTBMC_STATUS" -eq 124 ] || [ "$SMTBMC_STATUS" -eq 137 ]; then
    echo "TIMEOUT" > "$OUT/status.txt"
elif grep -q "Status: UNKNOWN" "$LOG"; then
    echo "UNKNOWN" > "$OUT/status.txt"
elif [ "$SMTBMC_STATUS" -ne 0 ]; then
    echo "ERROR" > "$OUT/status.txt"
else
    echo "UNKNOWN" > "$OUT/status.txt"
fi

echo
echo "Proof result: $(cat "$OUT/status.txt")"
echo "Evidence: $OUT"

exit 0
