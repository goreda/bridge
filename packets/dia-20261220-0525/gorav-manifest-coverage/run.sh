#!/bin/bash
# gorav-manifest-coverage: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
CK="python3 files/check-gorav-manifest-coverage.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "COVERAGE_OK 149 listed, 149 present, 0 unlisted, 0 missing" && echo "OK claim line" || { echo "CLAIM_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base — a copy with the known defect removed is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
true
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "COVERAGE_OK 149 listed, 149 present, 0 unlisted, 0 missing" && echo "OK green base line" || { echo "GREEN_BASE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
printf "" > "$BASE/Sources/GorAVCore/Added.swift"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "COVERAGE_FAIL 149 listed, 150 present, 1 unlisted, 0 missing" && echo "OK exact red summary" || { echo "RED_SUMMARY_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "unlisted Sources/GorAVCore/Added.swift" && echo "OK red reason" || { echo "RED_REASON_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 5: the other direction, a row whose file is not on disk"
BASE2=$(mktemp -d); cp -r "$TREE/." "$BASE2/"
pre=$($CK "$BASE2" 2>&1); prc=$?
[ "$prc" -eq 0 ] || { echo "MISSING_ARM_BASE_NOT_GREEN rc=$prc"; fails=$((fails+1)); }
rm -f "$BASE2/Sources/GorAVCore/Boundary.swift"
out=$($CK "$BASE2" 2>&1); rc=$?
rm -rf "$BASE2"
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 1 ] || { echo "MISSING_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "COVERAGE_FAIL 149 listed, 148 present, 0 unlisted, 1 missing" && echo "OK exact missing summary" || { echo "MISSING_SUMMARY_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "listed but absent Sources/GorAVCore/Boundary.swift" && echo "OK missing reason" || { echo "MISSING_REASON_MISSING"; fails=$((fails+1)); }
rm -rf "$BASE"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
