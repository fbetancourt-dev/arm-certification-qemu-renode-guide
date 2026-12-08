#!/usr/bin/env bash
set -euo pipefail

# Run an ARM PSA Arch Tests ELF in QEMU and check for zero failures.
# Usage: ./run_psa_qemu.sh <qemu-machine> <path-to-elf> [timeout-sec]

MACHINE="${1:?Usage: $0 <qemu-machine> <path-to-elf> [timeout-sec]}"
ELF="${2:?Usage: $0 <qemu-machine> <path-to-elf> [timeout-sec]}"
TIMEOUT="${3:-60}"
LOG_FILE="$(mktemp)"
trap 'rm -f "$LOG_FILE"' EXIT

echo "Running PSA test ELF on QEMU machine '$MACHINE' (timeout: ${TIMEOUT}s)..."

timeout "${TIMEOUT}s" qemu-system-arm \
    -M "$MACHINE" \
    -nographic \
    -serial mon:stdio \
    -kernel "$ELF" 2>&1 | tee "$LOG_FILE" || true

if grep -qE "TOTAL FAILED\s*:\s*0" "$LOG_FILE" && grep -qE "TOTAL SIM ERROR\s*:\s*0" "$LOG_FILE"; then
    echo "PASS: ARM PSA certification suite completed with 0 failures."
    exit 0
else
    echo "FAIL: PSA suite did not report 0 failures or timed out."
    exit 1
fi
