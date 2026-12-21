#!/bin/bash
# implement-report-shader-rewrite-unavailable: the carried slice and its named line hashes. Product change is NOT_RUN.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
echo "RECEIPT implement-report-shader-rewrite-unavailable checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
