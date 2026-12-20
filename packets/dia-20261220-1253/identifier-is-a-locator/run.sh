#!/bin/bash
# identifier-is-a-locator: every surface that takes a message identifier, and what each one requires.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-access.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT identifier-is-a-locator checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
