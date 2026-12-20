#!/bin/bash
# latest-gate-has-no-counts: run both shipped gates on both shipped fixtures and read what the flag does.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-gate-modes.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT latest-gate-has-no-counts checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
