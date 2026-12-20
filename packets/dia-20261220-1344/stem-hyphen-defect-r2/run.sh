#!/bin/bash
# stem-hyphen-defect-r2: one input, two gates, two transcripts - the reversal is in the packet, not in a memory of it.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-stem-r2.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT stem-hyphen-defect-r2 checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
