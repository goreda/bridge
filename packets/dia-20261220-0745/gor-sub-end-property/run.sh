#!/bin/bash
# gor-sub-end-property: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5"
fails=0; checks=0
CK="python3 files/check-gor-sub-end-property.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "SUBEND_OK subStart=94 answer=97 tests=10 subEnd=absent" && echo "OK claim line" || { echo "CLAIM_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - a copy of the tree is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "SUBEND_OK subStart=94 answer=97 tests=10 subEnd=absent" && echo "OK green base line" || { echo "GREEN_BASE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
printf 'public func subEnd(session: UInt64) -> Double? { return nil }\n' >> "$BASE/archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleCueOutput.swift"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "SUBEND_FAIL subStart=94 answer=97 tests=10 subEnd=1" && echo "OK exact red summary" || { echo "RED_SUMMARY_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "SUBEND_PRESENT GorAVSubtitles/SubtitleCueOutput.swift" && echo "OK red reason" || { echo "RED_REASON_MISSING"; fails=$((fails+1)); }
rm -rf "$BASE"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
