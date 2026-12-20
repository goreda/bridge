#!/bin/bash
# gor-import-gate-scope: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
fails=0; checks=0
CK="python3 files/check-gor-import-gate-scope.py"
PIN_TREE="$ROOT/snapshots/d13661aba-imports"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$PIN_TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the tree as it stands"
M=$(mktemp -d); mkdir -p "$M/snapshots"
cp -r "$ROOT/snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5" "$ROOT/snapshots/d13661aba-imports" "$ROOT/snapshots/d13661aba-imports-sources" "$M/snapshots/"
out=$($CK "$M" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "GATE_OK files=388 findings=0 roots=1 step=2/7 overlay=3 flat=3 branch=0" && echo "OK claim line" || { echo "CLAIM_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "IMPORTS_ORDER_OK 388/388 Sources" && echo "OK per-root line" || { echo "PER_ROOT_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - the same staged copy, measured again before anything moves"
out=$($CK "$M" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "GATE_OK files=388 findings=0 roots=1 step=2/7 overlay=3 flat=3 branch=0" && echo "OK green base line" || { echo "GREEN_BASE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
sed -i '1p' "$M/snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/Packages/gorav/Sources/GorAVCore/Boundary.swift"
out=$($CK "$M" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "GATE_FAIL files=388 findings=1 roots=1 step=2/7 overlay=3 flat=4 branch=1" && echo "OK exact red summary" || { echo "RED_SUMMARY_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "DEFAULT_LINE IMPORT_ORDER FAIL findings=1 roots=1" && echo "OK red reason" || { echo "RED_REASON_MISSING"; fails=$((fails+1)); }
rm -rf "$M"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
