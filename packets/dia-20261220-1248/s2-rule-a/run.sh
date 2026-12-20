#!/bin/bash
# s2-rule-a: the patched rule against four fixtures and the 20 real files, both readings of "unreadable declaration".
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-rule-a.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT s2-rule-a checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
