#!/bin/bash
# middots-recovery-write-paths: the pins, the claim, two red arms and one control, all from a green copy.
# usage: bash run.sh [tree]     default tree is the snapshot the card names
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
TREE="${1:-$ROOT/snapshots/middots-lane1-6db9794}"
CK="python3 files/check-recovery-writes.py"
GREEN="CHECKS middots-recovery-write-paths checks=11 pass=11 fail=0"
fails=0; cases=0; pass=0
case_result() { cases=$((cases+1)); if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi; echo "CASE $cases name=$1 result=$2"; }

echo "== case 1: the pins sit on the lines they name"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] && case_result pins PASS || case_result pins FAIL

echo "== case 2: the claim on the tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
printf '%s\n' "$out" | grep -qxF "$GREEN" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

echo "== case 3: the green base - a copy of the tree is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
[ "$rc" -eq 0 ] && case_result green_base PASS || case_result green_base FAIL

echo "== case 4: red arm A - the refusal at sync.js:99 becomes a no-op, the wrong way round"
sed -i '99s|if (!scope) return;|if (false) return;|' "$BASE/sync.js"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'CHECK (put_guard_before|eviction_after_put_guard)'
printf '%s\n' "$out" | grep -qF "CHECK put_guard_before FAIL" && [ "$rc" -eq 1 ] && case_result red_arm_refusal PASS || case_result red_arm_refusal FAIL

echo "== case 5: red arm B - the skip at sync.js:163 becomes a no-op"
cp "$TREE/sync.js" "$BASE/sync.js"
sed -i '163s|if (r.scope !== scope) continue;|if (false) continue;|' "$BASE/sync.js"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'CHECK ack_guard_before'
printf '%s\n' "$out" | grep -qF "CHECK ack_guard_before FAIL" && [ "$rc" -eq 1 ] && case_result red_arm_ack PASS || case_result red_arm_ack FAIL

echo "== case 6: control - a comment-only edit must stay green"
cp "$TREE/sync.js" "$BASE/sync.js"
sed -i '66s|r2 privacy gate|r2 privacy gate (control)|' "$BASE/sync.js"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
[ "$rc" -eq 0 ] && case_result control_comment PASS || case_result control_comment FAIL
rm -rf "$BASE"

echo "RECEIPT middots-recovery-write-paths cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
