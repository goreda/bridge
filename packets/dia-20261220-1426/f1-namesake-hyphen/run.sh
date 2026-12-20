#!/bin/bash
# f1-namesake-hyphen: one variable, a gate whose header rule is already satisfied, two exit transcripts.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-f1.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT f1-namesake-hyphen checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
