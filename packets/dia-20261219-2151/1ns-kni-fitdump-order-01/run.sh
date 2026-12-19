#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the shipped dump follows span order"
out=$(python3 files/harness.py files/spans.json 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qxF "lines=3 order=0,1,2" || { echo "PIN_MISSING order"; fails=$((fails+1)); }
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a dump out of order is refused by name"
if out2=$(python3 files/harness.py files/spans-shuffled.json 2>&1); then
  echo "ORDER_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out2" | grep -q "REFUSED DUMP_ORDER" && echo "OK order arm: $(printf '%s\n' "$out2" | grep -m1 REFUSED)" || { echo "ORDER_ARM_WRONG_REASON"; printf '%s\n' "$out2"; fails=$((fails+1)); }
fi
echo "case 3: red arm, a dump with a gap names the missing index"
if out3=$(python3 files/harness.py files/spans-gap.json 2>&1); then
  echo "GAP_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "REFUSED DUMP_GAP missing index 1" && echo "OK gap arm: $(printf '%s\n' "$out3" | grep -m1 REFUSED)" || { echo "GAP_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
