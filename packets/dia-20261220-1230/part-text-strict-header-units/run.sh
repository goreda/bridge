#!/bin/bash
# part-text-strict-header-units: the canonical pair, then five mutants, each on a fresh tree.
# usage: bash run.sh          (the packet carries both units and the tool; no tree argument)
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/test-part-text-strict-header.py 2>&1); rc=$?
printf '%s\n' "$out"
cases=$(printf '%s\n' "$out" | grep -c '^OK ')
fails=$(printf '%s\n' "$out" | grep -c '^FAIL ' || true)
echo "RECEIPT part-text-strict-header-units cases=$cases fail=$fails"
[ "$rc" -eq 0 ] && exit 0
exit 1
