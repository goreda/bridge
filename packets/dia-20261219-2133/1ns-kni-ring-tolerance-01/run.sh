#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the tolerance sweep on the shipped ring and on the moved-point ring"
out=$(python3 files/harness.py files/ring.json files/ring-arm.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "diff_px=0.000" "tol=0.0001 shipped=PASS" "tol=0.5000 shipped=PASS" "arm_diff_px=0.257" "tol=0.1000 arm=FAIL" "tol=0.5000 arm=PASS"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a comparison that passes at every tolerance is not a comparison"
python3 - <<'PY'
import json
d=json.load(open('files/ring-arm.json')); d['scale_b']['points']=json.load(open('files/ring.json'))['scale_b']['points']
json.dump(d,open('/tmp/ring-same.json','w'))
PY
out2=$(python3 files/harness.py files/ring.json /tmp/ring-same.json 2>&1)
printf '%s\n' "$out2" | grep -qxF "tol=0.0001 arm=PASS" && echo "OK red arm: the arm passes at 0.0001 when it carries the same ring" || { echo "RED_ARM_WRONG"; printf '%s\n' "$out2"; fails=$((fails+1)); }
echo "checks=2 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
