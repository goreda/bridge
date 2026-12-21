#!/bin/bash
# implement-counts-rows-wait-for-a-complete-count: the coverage of the counts key map and the order of its rows, measured over the shipped gate.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
echo "RECEIPT implement-counts-rows-wait-for-a-complete-count checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
