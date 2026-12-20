#!/bin/bash
# f2-plain-tests-component: a non-hyphenated `tests` component, its controls, and the wrong-way arm.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-f2-plain.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT f2-plain-tests-component checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
