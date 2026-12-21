#!/bin/bash
# implement-f2-exemption-reads-the-modules-own-spelling: the two ruled F2 changes, measured together.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
echo "RECEIPT implement-f2-exemption-reads-the-modules-own-spelling checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
