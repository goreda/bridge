#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the two measurement lines on the shipped dump"
out=$(python3 files/harness.py files/capture.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "KN_T_LINE_PX=2" "KN_CAPTURE_DUMP=count=3"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: a thicker sampled row moves the line thickness with it"
out2=$(python3 files/harness.py files/capture-arm.json 2>&1)
printf '%s\n' "$out2" | grep -qxF "KN_T_LINE_PX=5" && echo "OK arm: KN_T_LINE_PX=5 follows the data" || { echo "ARM_DID_NOT_MOVE"; printf '%s\n' "$out2"; fails=$((fails+1)); }
echo "checks=2 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
