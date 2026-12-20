#!/bin/bash
# gorav-import-closure: every project import names a module the closure contains.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, no project import points outside the closure"
out=$(python3 files/check-import-closure.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "IMPORTS_OK 146 files, 0 unknown project module(s)" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, an import of a module the closure does not have"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
python3 files/check-import-closure.py "$ARM" >/dev/null 2>&1 || { echo "FIXTURE_NOT_GREEN"; fails=$((fails+1)); }
printf '\nimport GorAVGhost\n' >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-import-closure.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "unknown module Sources/GorAVCore/Boundary.swift GorAVGhost" && echo "OK unknown line" || { echo "UNKNOWN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "IMPORTS_FAIL 146 files, 1 unknown project module(s)" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
