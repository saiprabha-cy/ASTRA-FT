#!/usr/bin/env bash

set -u

ROOT="$(pwd)"
ATTEMPT="${1:-}"

if [ -z "$ATTEMPT" ]; then
    echo "Usage:"
    echo "  $0 <attempt_id> <command> [command_arguments...]"
    echo
    echo "Example:"
    echo "  $0 attempt_001 openroad -version"
    exit 2
fi

shift

if [ "$#" -eq 0 ]; then
    echo "ERROR: No repair/run command supplied."
    exit 2
fi

ATTEMPT_DIR="$ROOT/advanced/day1/repair_attempts/$ATTEMPT"

if [ -e "$ATTEMPT_DIR" ]; then
    echo "ERROR: Attempt directory already exists:"
    echo "$ATTEMPT_DIR"
    echo "Choose a new attempt ID. Existing evidence will not be overwritten."
    exit 3
fi

mkdir -p "$ATTEMPT_DIR"

{
    echo "Attempt ID: $ATTEMPT"
    echo "Date: $(date -Is)"
    echo "Repository: $ROOT"
    echo "Git commit: $(git rev-parse HEAD)"
    echo "Command:"
    printf '%q ' "$@"
    echo
    echo
    echo "Working directory: $ROOT"
} > "$ATTEMPT_DIR/metadata.txt"

echo "Attempt: $ATTEMPT"
echo "Log: $ATTEMPT_DIR/run.log"

set +e

"$@" 2>&1 | tee "$ATTEMPT_DIR/run.log"

COMMAND_STATUS=${PIPESTATUS[0]}

set -e

echo "$COMMAND_STATUS" > "$ATTEMPT_DIR/exit_code.txt"

if [ "$COMMAND_STATUS" -eq 0 ]; then
    echo "COMMAND EXITED SUCCESSFULLY"
else
    echo "COMMAND EXITED WITH STATUS: $COMMAND_STATUS"
fi

echo "Attempt evidence stored in:"
echo "$ATTEMPT_DIR"

exit "$COMMAND_STATUS"
