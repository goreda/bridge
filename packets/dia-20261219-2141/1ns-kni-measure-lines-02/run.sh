#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the shipped dump"
out=$(python3 files/harness.py files/capture.json 2>&1)
printf '%s\n' "$out"
for want in "KN_T_LINE_PX=2" "KN_CAPTURE_DUMP=count=3"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
echo "case 2: two more rows with a thicker one move BOTH numbers"
out2=$(python3 files/harness.py files/capture-more-rows.json 2>&1)
printf '%s\n' "$out2"
for want in "KN_T_LINE_PX=5" "KN_CAPTURE_DUMP=count=5"; do
  printf '%s\n' "$out2" | grep -qxF "$want" || { echo "ARM_DID_NOT_MOVE $want"; fails=$((fails+1)); }
done
echo "case 3: one more row at the same thickness moves ONLY the count"
out3=$(python3 files/harness.py files/capture-more-rows-same-max.json 2>&1)
printf '%s\n' "$out3"
printf '%s\n' "$out3" | grep -qxF "KN_CAPTURE_DUMP=count=4" || { echo "COUNT_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$out3" | grep -qxF "KN_T_LINE_PX=2" || { echo "THICKNESS_CHANGED_WHEN_IT_SHOULD_NOT"; fails=$((fails+1)); }
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
