#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the recorded encoder-cost line"
python3 files/check.py --line files/sws.log || fails=$((fails+1))
echo "case 2: the copy is the bridge's copy"
want=$(sha256sum ../../dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/encoder-cost.log 2>/dev/null | cut -d' ' -f1)
got=$(sha256sum files/sws.log | cut -d' ' -f1)
if [ -n "$want" ] && [ "$want" = "$got" ]; then echo "OK copy $got"; else echo "COPY_UNVERIFIED want=$want got=$got"; fails=$((fails+1)); fi
echo "case 3: red arm, a line already under the ceiling must not pass as today's"
if python3 files/check.py --line files/sws-arm.log >/tmp/red-arm-sws.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  grep -q "^MISMATCH verdict" /tmp/red-arm-sws.log && echo "OK red arm: $(grep -m1 '^MISMATCH verdict' /tmp/red-arm-sws.log)" || { echo "RED_ARM_WRONG_REASON"; cat /tmp/red-arm-sws.log; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
