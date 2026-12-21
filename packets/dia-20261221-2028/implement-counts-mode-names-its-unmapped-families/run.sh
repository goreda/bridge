#!/bin/bash
# implement-counts-mode-names-its-unmapped-families: the coverage of the counts-mode key map, modelled over gate.sh.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py files/gate.sh 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
echo "RECEIPT implement-counts-mode-names-its-unmapped-families checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
