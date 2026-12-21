#!/bin/bash
# implement-interval-walk-starts-at-the-window-edge: three claims on one landed tree.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
echo "RECEIPT implement-interval-walk-starts-at-the-window-edge checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
