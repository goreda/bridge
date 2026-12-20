#!/bin/bash
# engine-field-ignored: the S2 findings, the Engine declarations they contradict, and the parsed field nobody reads.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-engine-field.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT engine-field-ignored checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
