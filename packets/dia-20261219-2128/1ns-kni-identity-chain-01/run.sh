#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: with the sidecar, the receipt says I2 PASS and I5 PASS"
out=$(python3 files/harness.py files/glyphs.json files/pair.json 2>&1); rc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qxF "identity_chain I2 PASS" || { echo "PIN_MISSING identity_chain I2 PASS"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "identity_chain I5 PASS" || { echo "PIN_MISSING identity_chain I5 PASS"; fails=$((fails+1)); }
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: without the sidecar, the receipt says NOT_RUN"
out2=$(python3 files/harness.py files/glyphs.json files/absent.json 2>&1); rc2=$?
printf '%s\n' "$out2"
printf '%s\n' "$out2" | grep -qF "identity_chain NOT_RUN missing input: sidecar absent" || { echo "PIN_MISSING NOT_RUN"; fails=$((fails+1)); }
# rule 43: NOT_RUN is a code, not a sentence - the harness must exit 3 when its input is absent
[ "$rc2" -eq 3 ] || { echo "NOT_RUN_EXIT_CODE rc=$rc2 want=3"; fails=$((fails+1)); }
echo "case 3: a tampered sidecar hash is refused as I2 FAIL"
if out3=$(python3 files/harness.py files/glyphs.json files/pair-arm.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -qF "identity_chain I2 FAIL" && echo "OK red arm: identity_chain I2 FAIL" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
