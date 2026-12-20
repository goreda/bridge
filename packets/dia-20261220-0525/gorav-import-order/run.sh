#!/bin/bash
# gorav-import-order: the pin on its line, the claim recomputed on the bridge tree, and a red arm that moves it.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
CK="python3 files/check-gorav-import-order.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 1 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "IMPORTS_FAIL 145/146" && echo "OK claim line" || { echo "CLAIM_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: with the duplicate removed the same tree is green"
FIX=$(mktemp -d); cp -r "$TREE/." "$FIX/"
sed -i "84d" "$FIX/Sources/GorAVSubtitles/SubtitleTypography.swift"
out=$($CK "$FIX" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "FIX_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "IMPORTS_OK 146/146" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$FIX"

checks=$((checks+1)); echo "case 4: red arm, the claim moved in a copy that is green first"
ARM=$(mktemp -d); cp -r "$TREE/." "$ARM/"
pre=$($CK "$ARM" 2>&1); prc=$?
[ "$prc" -eq 1 ] || { echo "COPY_NOT_IN_EXPECTED_STATE rc=$prc"; fails=$((fails+1)); }
printf "\nimport Foundation\n" >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$($CK "$ARM" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "duplicate import Sources/GorAVSubtitles/SubtitleTypography.swift import Foundation" && echo "OK red reason" || { echo "RED_REASON_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
