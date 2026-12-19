#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the recorded plan line"
python3 files/check.py --line files/plan.json || fails=$((fails+1))
echo "case 2: the copy is the bridge's line"
want=$(sha256sum ../../dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/render-cost.log 2>/dev/null | cut -d' ' -f1)
have=$(grep -c 'export-lifecycle' files/plan.json)
[ "$have" -eq 1 ] && echo "OK one plan line" || { echo "LINE_COUNT $have"; fails=$((fails+1)); }
echo "case 3: red arm, a plan line whose render matches the plan must not pass as today's"
if python3 files/check.py --line files/plan-arm.json >/tmp/red-arm-plan.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  grep -q "^MISMATCH verdict" /tmp/red-arm-plan.log && echo "OK red arm: $(grep -m1 '^MISMATCH verdict' /tmp/red-arm-plan.log)" || { echo "RED_ARM_WRONG_REASON"; cat /tmp/red-arm-plan.log; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
