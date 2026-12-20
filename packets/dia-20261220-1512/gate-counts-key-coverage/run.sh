#!/bin/bash
# gate-counts-key-coverage: the coverage claim, two red arms, and a comment-only control.
# usage: bash run.sh [gate]   default is the copy in files/
set -uo pipefail
cd "$(dirname "$0")" || exit 1
GATE="${1:-files/gate.sh}"
CK="python3 files/check-counts.py"
GREEN="CHECKS gate-counts-key-coverage checks=7 pass=7 fail=0"
fails=0; cases=0; pass=0
case_result() { cases=$((cases+1)); if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi; echo "CASE $cases name=$1 result=$2"; }

echo "== case 1: the claim on the gate as it stands"
out=$($CK "$GATE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
printf '%s\n' "$out" | grep -qxF "$GREEN" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

BASE=$(mktemp -d)
echo "== case 2: red arm - gate 12 left on in counts mode"
cp "$GATE" "$BASE/gate-a.sh"
sed -i '177s|g12 = is_gor and files_list is None and not counts_mode|g12 = is_gor and files_list is None|' "$BASE/gate-a.sh"
out=$($CK "$BASE/gate-a.sh" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'CHECK counts_mode_turns_gate_12_off'
printf '%s\n' "$out" | grep -qF "CHECK counts_mode_turns_gate_12_off FAIL" && [ "$rc" -eq 1 ] && case_result red_arm_g12 PASS || case_result red_arm_g12 FAIL

echo "== case 3: red arm - the nothing-checked mapping removed"
cp "$GATE" "$BASE/gate-b.sh"
sed -i "488s|if v.startswith('nothing checked'):|if False:|" "$BASE/gate-b.sh"
out=$($CK "$BASE/gate-b.sh" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'CHECK nothing_checked_is_mapped_instead_of_refused'
printf '%s\n' "$out" | grep -qF "CHECK nothing_checked_is_mapped_instead_of_refused FAIL" && [ "$rc" -eq 1 ] && case_result red_arm_mapping PASS || case_result red_arm_mapping FAIL

echo "== case 4: control - a comment-only edit must stay green"
cp "$GATE" "$BASE/gate-c.sh"
sed -i '2s|.*|# check-structure.sh v6 (control edit)|' "$BASE/gate-c.sh"
out=$($CK "$BASE/gate-c.sh" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
[ "$rc" -eq 0 ] && case_result control_comment PASS || case_result control_comment FAIL
rm -rf "$BASE"

echo "RECEIPT gate-counts-key-coverage cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
