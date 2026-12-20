#!/bin/bash
# latest-snapshot-stale: the published snapshot table, read against the name LATEST.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check-latest-stale.py . 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ' || true)
echo "RECEIPT latest-snapshot-stale checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
