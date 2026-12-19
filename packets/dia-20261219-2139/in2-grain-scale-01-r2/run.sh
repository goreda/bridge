#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the recorded numbers on a synthetic line"
python3 files/check.py --line files/plan.json || fails=$((fails+1))
echo "case 2: the line declares itself synthetic"
grep -q 'synthetic line' files/plan.json && echo "OK the line says synthetic" || { echo "LINE_NOT_MARKED_SYNTHETIC"; fails=$((fails+1)); }
echo "case 3: red arm, a line whose values already agree must not pass as today's"
if python3 files/check.py --line files/plan-arm.json >/tmp/red-arm-r2.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  grep -q "^MISMATCH verdict" /tmp/red-arm-r2.log && echo "OK red arm: $(grep -m1 '^MISMATCH verdict' /tmp/red-arm-r2.log)" || { echo "RED_ARM_WRONG_REASON"; cat /tmp/red-arm-r2.log; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
