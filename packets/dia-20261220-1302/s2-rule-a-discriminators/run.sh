#!/bin/bash
# s2-rule-a-discriminators: the two cases the ruling turns on, each with a control, and 23/11/8 re-measured.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-discriminators.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT s2-rule-a-discriminators checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
