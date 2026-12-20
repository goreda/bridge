#!/bin/bash
# gorav-named-type-lines: the six names MAIN-SHA.txt places on six lines are on those lines.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, every name on its named line"
out=$(python3 files/check-named-type-lines.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "LINES_OK 6/6" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, one line inserted above the declarations in a copy that is green first"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
python3 files/check-named-type-lines.py "$ARM" >/dev/null 2>&1 || { echo "FIXTURE_NOT_GREEN"; fails=$((fails+1)); }
sed -i '1i // a line nobody counted' "$ARM/Sources/GorAVPlaybackCore/PlaybackCore.swift"
out=$(python3 files/check-named-type-lines.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^line drift SeekBarrierOutcome expected 116 found \[117" && echo "OK drift line" || { echo "DRIFT_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "LINES_FAIL 0/6" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
