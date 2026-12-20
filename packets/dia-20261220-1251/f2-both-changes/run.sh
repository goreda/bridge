#!/bin/bash
# f2-both-changes: the dead exemption, the word boundary, and the 48 -> 10 that follows.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-f2-both.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT f2-both-changes checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
