#!/bin/bash
# gor-installed-version-record: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5"
fails=0; checks=0
CK="python3 files/check-gor-installed-version-record.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECORD_OK cases=8 codes=0,2,3,4,5,6,7 header=7 receipt=ok cited=2498iv.txt" && echo "OK claim line 1" || { echo "claim line 1_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - a copy of the tree is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECORD_OK cases=8 codes=0,2,3,4,5,6,7 header=7 receipt=ok cited=2498iv.txt" && echo "OK green base line 1" || { echo "green base line 1_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
sed -i 's/raise Refused(7, "record file missing/raise Refused(6, "record file missing/' "$BASE/archive/gor/tools/record_installed_version.py"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECORD_FAIL cases=8 codes=0,2,3,4,5,6 header=7 receipt=ok cited=2498iv.txt" && echo "OK exact red summary 1" || { echo "exact red summary 1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "rc=6 expect=7 FAIL" && echo "OK red reason 1" || { echo "red reason 1_MISSING"; fails=$((fails+1)); }
rm -rf "$BASE"
checks=$((checks+1)); echo "case 5: the tool's own selftest, as an extra arm and not as the evidence"
out=$(python3 "$TREE/archive/gor/tools/record_installed_version.py" --selftest 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "SELFTEST_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "SELFTEST PASS (0 failure(s))" && echo "OK selftest line" || { echo "SELFTEST_LINE_MISSING"; fails=$((fails+1)); }
echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
