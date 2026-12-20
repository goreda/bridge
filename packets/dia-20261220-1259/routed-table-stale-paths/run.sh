#!/bin/bash
# routed-table-stale-paths: how many of the routed table's call sites address a path that exists at the snapshot ref.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-paths.py 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT routed-table-stale-paths checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
