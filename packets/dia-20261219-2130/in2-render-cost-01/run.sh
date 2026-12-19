#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
P=files/expected/premise.tsv
echo "case 1: the recorded line, render plus readback"
python3 files/check.py --line files/render-cost.log --premise "$P" || fails=$((fails+1))
echo "case 2: the copy is the bridge's copy"
want=$(sha256sum ../../dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/render-cost.log 2>/dev/null | cut -d' ' -f1)
got=$(sha256sum files/render-cost.log | cut -d' ' -f1)
if [ -n "$want" ] && [ "$want" = "$got" ]; then echo "OK copy $got"; else echo "COPY_UNVERIFIED want=$want got=$got"; fails=$((fails+1)); fi
echo "case 3: red arm, a line already under the budget must not pass as today's"
tmp=$(mktemp)
sed 's/render=47.0/render=0.5/; s/readback=16.6/readback=0.5/' files/render-cost.log > "$tmp"
if python3 files/check.py --line "$tmp" --premise "$P" >/tmp/red-arm-R.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  if grep -q "^MISMATCH verdict" /tmp/red-arm-R.log; then echo "OK red arm: $(grep -m1 '^MISMATCH verdict' /tmp/red-arm-R.log)"; else echo "RED_ARM_WRONG_REASON"; head -4 /tmp/red-arm-R.log; fails=$((fails+1)); fi
fi
rm -f "$tmp"
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
