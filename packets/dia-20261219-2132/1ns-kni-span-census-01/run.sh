#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the span census on the 62 glyph set"
out=$(python3 files/harness.py files/glyphs.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "glyphs=62" "spans_total=460" "spans_min=4" "spans_max=12" "curve_spans=460" "line_spans=0"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a set with one line span must not read as all curves"
python3 - <<'PY'
import json
p=json.load(open('files/glyphs.json')); p['glyphs'][0]['d']=p['glyphs'][0]['d'].replace('C ','L ',1)
json.dump(p,open('/tmp/span-arm.json','w'))
PY
out2=$(python3 files/harness.py /tmp/span-arm.json 2>&1)
printf '%s\n' "$out2" | grep -qxF "line_spans=1" && echo "OK red arm: line_spans=1" || { echo "RED_ARM_WRONG"; printf '%s\n' "$out2"; fails=$((fails+1)); }
echo "checks=2 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
