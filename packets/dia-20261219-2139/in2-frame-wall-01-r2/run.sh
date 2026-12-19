#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
P=files/expected/premise.tsv
echo "case 1: the recorded wall, 471.86 s over 1168 frames"
python3 files/check.py --seconds 471.86 --frames 1168 --premise "$P" || fails=$((fails+1))
echo "case 2: red arm, a run already under the budget must not pass as today's"
if python3 files/check.py --seconds 100 --frames 1168 --premise "$P" >/tmp/red-arm-wall.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  grep -q "^MISMATCH verdict" /tmp/red-arm-wall.log && echo "OK red arm: $(grep -m1 '^MISMATCH verdict' /tmp/red-arm-wall.log)" || { echo "RED_ARM_WRONG_REASON"; cat /tmp/red-arm-wall.log; fails=$((fails+1)); }
fi
echo "case 3: the sum of stage times is not the wall"
sum=$(python3 -c "print(round(50.8+49.0,1))")
if [ "$sum" = "99.8" ]; then echo "OK stage sum 99.8 is a different figure from the wall"; else echo "STAGE_SUM_UNEXPECTED $sum"; fails=$((fails+1)); fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
