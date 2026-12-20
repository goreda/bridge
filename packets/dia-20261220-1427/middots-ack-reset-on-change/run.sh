#!/bin/bash
# middots-ack-reset-on-change: the claim, then a red arm that drops the content-hash test, then a comment-only control.
# usage: bash run.sh [tree]   default tree is the snapshot the card names
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
TREE="${1:-$ROOT/snapshots/middots-lane1-6db9794}"
CK="python3 files/check-ack.py"
GREEN="CHECKS middots-ack-reset-on-change checks=7 pass=7 fail=0"
fails=0; cases=0; pass=0
case_result() { cases=$((cases+1)); if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi; echo "CASE $cases name=$1 result=$2"; }

echo "== case 1: the claim on the tree as it stands"
out=$($CK "$TREE/sync.js" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
printf '%s\n' "$out" | grep -qxF "$GREEN" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

BASE=$(mktemp -d); cp "$TREE/sync.js" "$BASE/sync.js"
echo "== case 2: red arm - the content-hash test dropped from sync.js:102"
sed -i '102s|contentHash(prev) === contentHash(rec) ?|true ?|' "$BASE/sync.js"
out=$($CK "$BASE/sync.js" 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'CHECK put_(preserves|clears)'
printf '%s\n' "$out" | grep -qF "CHECK put_preserves_the_ack_only_for_unchanged_content FAIL" && [ "$rc" -eq 1 ] && case_result red_arm PASS || case_result red_arm FAIL

echo "== case 3: control - a comment-only edit must stay green"
cp "$TREE/sync.js" "$BASE/sync.js"
sed -i '158s|so only changed content re-announces|so only changed content re-announces (control)|' "$BASE/sync.js"
out=$($CK "$BASE/sync.js" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
[ "$rc" -eq 0 ] && case_result control_comment PASS || case_result control_comment FAIL
rm -rf "$BASE"

echo "RECEIPT middots-ack-reset-on-change cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
