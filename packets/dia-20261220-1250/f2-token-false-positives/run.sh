#!/bin/bash
# f2-token-false-positives: the 48 F2 findings classified, and the token regex that makes most of them.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-f2-tokens.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT f2-token-false-positives checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
