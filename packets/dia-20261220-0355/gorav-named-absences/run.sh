#!/bin/bash
# gorav-named-absences: the identifiers MAIN-SHA.txt declares absent are still absent.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, both named identifiers are absent"
out=$(python3 files/check-named-absences.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ABSENT_OK 2/2" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, one identifier introduced in a copy"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
printf '\npublic func commitFrameOutcome() -> Bool { true }\n' >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-named-absences.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "present commitFrameOutcome in Sources/GorAVCore/Boundary.swift" && echo "OK present line" || { echo "PRESENT_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ABSENT_FAIL 1/2" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
