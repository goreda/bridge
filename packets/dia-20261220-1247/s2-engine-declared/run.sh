#!/bin/bash
# s2-engine-declared: four candidate rules and what each does to the 23 findings on this tree.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-rule-options.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT s2-engine-declared checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
