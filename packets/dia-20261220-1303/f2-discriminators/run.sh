#!/bin/bash
# f2-discriminators: the four cases the earlier fixtures could not separate, with controls, plus the width of the exemption.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-f2-disc.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT f2-discriminators checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
