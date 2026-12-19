#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the same dump against itself, line for line"
out=$(python3 files/harness.py files/spans.json files/spans.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "lines_a=3" "lines_b=3" "differing_lines=0" "differing_index=none"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: one span's type changed, exactly one line differs, at index 2"
out2=$(python3 files/harness.py files/spans.json files/spans-b.json 2>&1)
printf '%s\n' "$out2" | grep -qxF "differing_lines=1" || { echo "PIN_MISSING differing_lines=1"; fails=$((fails+1)); }
printf '%s\n' "$out2" | grep -qxF "differing_index=2" || { echo "PIN_MISSING differing_index=2"; fails=$((fails+1)); }
echo "case 3: a dump with a span missing is refused on the line count"
if out3=$(python3 files/harness.py files/spans.json files/spans-arm.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "MISMATCH line counts differ" && echo "OK red arm: MISMATCH line counts differ" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
