#!/bin/bash
# middots-recovery-scope: the pins, the claim, then a red arm that starts from GREEN and moves exactly one thing.
# usage: bash run.sh <tree>     <tree> is the snapshot the card names
set -uo pipefail
cd "$(dirname "$0")" || exit 1
TREE="${1:-}"
if [ -z "$TREE" ]; then
  echo "usage: bash run.sh <tree>   (the snapshot the card names: snapshots/middots-lane1-6db9794)"
  exit 2
fi
CK="python3 files/check-recovery-scope.py"
fails=0; cases=0; pass=0
case_result() { cases=$((cases+1)); if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi; echo "CASE $cases name=$1 result=$2"; }

echo "== case 1: the pins sit on the lines they name"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] && case_result pins PASS || case_result pins FAIL

echo "== case 2: the claim on the tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qxF "CHECKS middots-recovery-scope checks=6 pass=6 fail=0" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

echo "== case 3: the green base - a copy of the snapshot is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] && case_result green_base PASS || case_result green_base FAIL

echo "== case 4: red arm, the confirm filter flipped in that green copy"
sed -i 's/if (!scope || r\.scope !== scope) continue;/if (!scope || r.scope === scope) continue;/' "$BASE/sync.js"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qF "CHECK confirm_filters_by_scope FAIL" || rc=0
[ "$rc" -eq 1 ] && case_result red_arm PASS || case_result red_arm FAIL
rm -rf "$BASE"

echo "RECEIPT middots-recovery-scope cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
