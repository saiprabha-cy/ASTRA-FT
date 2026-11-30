#!/usr/bin/env bash
set -u

OUT="reports/advanced/day2/analysis"
mkdir -p "$OUT"

LOG="$OUT/tool_check.txt"

{
    echo "ASTRA-FT DAY 2 FORMAL TOOL AUDIT"
    echo "Date: $(date -Is)"
    echo

    for tool in yosys yosys-smtbmc z3 boolector bitwuzla cvc5 sby; do
        echo "===== $tool ====="
        if command -v "$tool" >/dev/null 2>&1; then
            command -v "$tool"
            case "$tool" in
                yosys) yosys -V 2>&1 ;;
                yosys-smtbmc) yosys-smtbmc --help 2>&1 | head -8 ;;
                z3) z3 --version 2>&1 ;;
                boolector) boolector --version 2>&1 || true ;;
                bitwuzla) bitwuzla --version 2>&1 || true ;;
                cvc5) cvc5 --version 2>&1 || true ;;
                sby) sby --version 2>&1 || true ;;
            esac
        else
            echo "NOT INSTALLED"
        fi
        echo
    done
} > "$LOG" 2>&1

cat "$LOG"
