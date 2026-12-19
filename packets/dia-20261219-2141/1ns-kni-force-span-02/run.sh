#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: switch off, no line and no coordinate differs"
off=$(KN_FORCE_SPAN=0 python3 files/harness.py files/spans.json 2>&1); rc=$?
printf '%s\n' "$off" | tail -4
printf '%s\n' "$off" | grep -qxF "differing_lines=0" || { echo "PIN_MISSING differing_lines=0"; fails=$((fails+1)); }
printf '%s\n' "$off" | grep -qxF "geometry_delta_px=0.0" || { echo "PIN_MISSING geometry_delta_px=0.0"; fails=$((fails+1)); }
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: switch on, one span moves 2.0 px"
on=$(KN_FORCE_SPAN=1 python3 files/harness.py files/spans.json 2>&1); rc2=$?
printf '%s\n' "$on" | tail -4
printf '%s\n' "$on" | grep -qxF "geometry_delta_px=2.0" || { echo "GEOMETRY_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$on" | grep -qxF "geometry_span=1" || { echo "GEOMETRY_SPAN_WRONG"; fails=$((fails+1)); }
printf '%s\n' "$on" | grep -qxF "differing_lines=1" || { echo "PIN_MISSING differing_lines=1"; fails=$((fails+1)); }
[ "$rc2" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc2"; fails=$((fails+1)); }
echo "case 3: red arm, a file with the forced span missing is refused"
python3 - <<'PY'
import json
d=json.load(open('files/spans.json')); d['spans']=[s for s in d['spans'] if s['i']!=1]
json.dump(d,open('/tmp/spans-noforce.json','w'))
PY
if out3=$(KN_FORCE_SPAN=1 python3 files/harness.py /tmp/spans-noforce.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "MISMATCH force mode must move one span" && echo "OK red arm: $(printf '%s\n' "$out3" | grep -m1 MISMATCH)" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
