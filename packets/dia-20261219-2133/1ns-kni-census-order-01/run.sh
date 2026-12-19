#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the census on the set and on the same set in a different order"
out=$(python3 files/harness.py files/glyphs.json files/glyphs-shuffled.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "glyphs_a=62 glyphs_b=62" "spans_total_a=460 spans_total_b=460" "spans_min_a=4 spans_min_b=4" "spans_max_a=12 spans_max_b=12" "same_ids=1" "order_independent=1"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a set with one glyph removed is not the same set"
python3 - <<'PY'
import json
d=json.load(open('files/glyphs-shuffled.json')); d['glyphs']=d['glyphs'][:-1]
json.dump(d,open('/tmp/glyphs-short.json','w'))
PY
if out2=$(python3 files/harness.py files/glyphs.json /tmp/glyphs-short.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out2" | grep -q "MISMATCH the census depends on the glyph order" && echo "OK red arm: a short set is refused" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out2"; fails=$((fails+1)); }
fi
echo "checks=2 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
