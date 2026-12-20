#!/bin/bash
# in2-facade-routed-kind-cell: the pins, the claim, then a red arm that starts from GREEN and moves exactly one thing.
# usage: bash run.sh            (the packet carries both sides; no tree argument)
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CK="python3 files/check-routed-kind-cell.py"
fails=0; cases=0; pass=0
case_result() { cases=$((cases+1)); if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi; echo "CASE $cases name=$1 result=$2"; }

echo "== case 1: the pins sit on the lines they name"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md . 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] && case_result pins PASS || case_result pins FAIL

echo "== case 2: the claim over the two extracts"
out=$($CK . 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qxF "CHECKS in2-facade-routed-kind-cell checks=6 pass=6 fail=0" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

echo "== case 3: the green base - a copy of the packet is green"
BASE=$(mktemp -d); cp -r . "$BASE/"
out=$(cd "$BASE" && $CK . 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] && case_result green_base PASS || case_result green_base FAIL

echo "== case 4: red arm, the :250 kind cell blanked in that green copy"
sed -i 's/^speed\tproperty-set\tproperty-mutate\tSources\/gor\/UI\/MenuActions.swift:250/speed\t\tproperty-mutate\tSources\/gor\/UI\/MenuActions.swift:250/' "$BASE/files/routed-speed.tsv"
out=$(cd "$BASE" && $CK . 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qF "CHECK routed_kind_cell_set_at_250 FAIL" || rc=0
[ "$rc" -eq 1 ] && case_result red_arm PASS || case_result red_arm FAIL
rm -rf "$BASE"

echo "RECEIPT in2-facade-routed-kind-cell cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
