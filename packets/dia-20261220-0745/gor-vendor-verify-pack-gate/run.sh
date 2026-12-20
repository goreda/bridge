#!/bin/bash
# gor-vendor-verify-pack-gate: the seam pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
# usage: bash run.sh <tree>     <tree> is the capture the card names (with the overlay applied)
set -uo pipefail
cd "$(dirname "$0")" || exit 1
TREE="${1:-}"
if [ -z "$TREE" ]; then
  echo "usage: bash run.sh <tree>   (the capture the card names; snapshots/ec7aa855e-vendor-provision over snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5)"
  exit 2
fi
FIX="files/fixture"
fails=0; cases=0; pass=0
CK="python3 files/check-verify-pack.py"

case_result() {  # name result
  cases=$((cases+1))
  if [ "$2" = PASS ]; then pass=$((pass+1)); else fails=$((fails+1)); fi
  echo "CASE $cases name=$1 result=$2"
}

echo "== case 1: the seam sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] && case_result pins PASS || case_result pins FAIL

echo "== case 2: the claim on the tree as it stands"
out=$($CK green "$TREE" "$FIX" 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s
' "$out" | grep -qxF "CHECKS gor-vendor-verify-pack-gate checks=6 pass=6 fail=0" || rc=1
[ "$rc" -eq 0 ] && case_result claim_green PASS || case_result claim_green FAIL

echo "== case 3: the green base - a fresh stage is green"
BASE=$(mktemp -d); cp -r "$FIX" "$BASE/fixture"
out=$($CK green "$TREE" "$BASE/fixture" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] && case_result green_base PASS || case_result green_base FAIL
rm -rf "$BASE"

echo "== case 4: red arm, one thing moved in that green stage"
out=$($CK red "$TREE" "$FIX" 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s
' "$out" | grep -qF "CHECK counts FAIL" || rc=0
[ "$rc" -eq 1 ] && case_result red_arm PASS || case_result red_arm FAIL

echo "RECEIPT gor-vendor-verify-pack-gate cases=$cases pass=$pass fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
