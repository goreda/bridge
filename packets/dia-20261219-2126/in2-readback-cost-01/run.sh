#!/bin/bash
# packet self test: the recorded line is red today, the copy is the bridge's copy, and a green line is refused
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
P=files/expected/premise.tsv
echo "case 1: premise on the recorded line"
python3 files/check.py --line files/render-cost.log --premise "$P" || fails=$((fails+1))
echo "case 2: the copy is the bridge's copy"
want=$(sha256sum ../../dia-20261219-2205/in2-export-speed-scenarios-01/files/fixtures/render-cost.log 2>/dev/null | cut -d' ' -f1)
got=$(sha256sum files/render-cost.log | cut -d' ' -f1)
if [ -n "$want" ] && [ "$want" = "$got" ]; then echo "OK copy $got"; else echo "COPY_UNVERIFIED want=$want got=$got"; fails=$((fails+1)); fi
echo "case 3: red arm, the line measured under the ceiling must not pass as today's"
tmp=$(mktemp)
sed 's/readback=16.6/readback=1.9/' files/render-cost.log > "$tmp"
if python3 files/check.py --line "$tmp" --premise "$P" >/tmp/red-arm-C.log 2>&1; then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  if grep -q "^MISMATCH readback_ms" /tmp/red-arm-C.log; then
    echo "OK red arm: $(grep -m1 '^MISMATCH' /tmp/red-arm-C.log)"
  else
    echo "RED_ARM_WRONG_REASON"; head -3 /tmp/red-arm-C.log; fails=$((fails+1))
  fi
fi
rm -f "$tmp"
echo "checks=3 fails=$fails"
if [ "$fails" -eq 0 ]; then echo SELFTEST_OK; exit 0; fi
echo SELFTEST_FAIL; exit 1
