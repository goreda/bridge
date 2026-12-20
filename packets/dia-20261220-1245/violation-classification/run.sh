#!/bin/bash
# violation-classification: recompute the split from the recorded gate outputs, then say what could not be measured.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-classification.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT violation-classification checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
