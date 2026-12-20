#!/bin/bash
# hyphen-topic-defect: the two patterns, the fixture pair, and the 15 headers the rule decides.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-hyphen.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT hyphen-topic-defect checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
