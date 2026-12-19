#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: switch off, no line differs"
off=$(KN_FORCE_SPAN=0 python3 files/harness.py files/spans.json 2>&1); rc=$?
printf '%s\n' "$off"
printf '%s\n' "$off" | grep -qxF "differing_lines=0" || { echo "PIN_MISSING differing_lines=0"; fails=$((fails+1)); }
printf '%s\n' "$off" | grep -qxF "differing_span=none" || { echo "PIN_MISSING differing_span=none"; fails=$((fails+1)); }
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: switch on, exactly one line differs, at span 1"
on=$(KN_FORCE_SPAN=1 python3 files/harness.py files/spans.json 2>&1); rc2=$?
printf '%s\n' "$on" | tail -4
printf '%s\n' "$on" | grep -qxF "differing_lines=1" || { echo "PIN_MISSING differing_lines=1"; fails=$((fails+1)); }
printf '%s\n' "$on" | grep -qxF "differing_span=1" || { echo "PIN_MISSING differing_span=1"; fails=$((fails+1)); }
[ "$rc2" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc2"; fails=$((fails+1)); }
echo "case 3: with the forced span missing, the switch changes nothing and is refused"
if out3=$(KN_FORCE_SPAN=1 python3 files/harness.py files/spans-arm.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "MISMATCH" && echo "OK red arm: $(printf '%s\n' "$out3" | grep -m1 MISMATCH)" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
