#!/bin/bash
# gorav-module-counts: the per-module file counts and the total MAIN-SHA.txt claims, recounted.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, every claimed module count and the total"
out=$(python3 files/check-module-counts.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "COUNTS_OK 5/5 modules, 149 files total" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, one file added to a module in a copy"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"; : > "$ARM/Sources/GorAVCore/Added.swift"
out=$(python3 files/check-module-counts.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "count mismatch GorAVCore 23 != 22" && echo "OK mismatch line" || { echo "MISMATCH_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "total mismatch 150 != 149" && echo "OK total line" || { echo "TOTAL_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
