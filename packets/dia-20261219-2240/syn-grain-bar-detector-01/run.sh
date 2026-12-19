#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the frame description carries a bar and a picture region for every frame"
python3 files/gen_bars.py --count 3 > /tmp/bars.json 2>&1
python3 - <<'PY' && echo "OK frame description" || { echo "GEN_DESCRIPTION_WRONG"; exit 1; }
import json
d = json.load(open('/tmp/bars.json'))
assert d['count'] == 3
for f in d['frames']:
    assert len(f['bars']) == 2, f
    assert f['picture']['y0'] == f['bars'][0]['y1'], f
    assert f['picture']['y1'] == f['bars'][1]['y0'], f
PY
echo "case 2: a table that finds both bars and keeps the picture is accepted"
printf 'frame\tkind\ty0\ty1\tx0\tx1\n0\tbar\t0\t60\t0\t720\n0\tbar\t420\t480\t0\t720\n0\tpicture\t60\t420\t0\t720\n' > /tmp/reg-ok.tsv
python3 files/check_regions.py /tmp/reg-ok.tsv | grep -q "REGIONS_OK frames=1" && echo "OK clean table" || { echo "CLEAN_TABLE_REFUSED"; fails=$((fails+1)); }
echo "case 3: red arm, a table that found no bar is refused by name"
printf 'frame\tkind\ty0\ty1\tx0\tx1\n0\tpicture\t0\t480\t0\t720\n' > /tmp/reg-nobar.tsv
if out=$(python3 files/check_regions.py /tmp/reg-nobar.tsv 2>&1); then echo "BAR_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED NO_BAR_FOUND" && echo "OK bar arm" || { echo "BAR_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "case 4: red arm, a bar that overlaps the picture is refused by name"
printf 'frame\tkind\ty0\ty1\tx0\tx1\n0\tbar\t0\t120\t0\t720\n0\tbar\t420\t480\t0\t720\n0\tpicture\t60\t420\t0\t720\n' > /tmp/reg-over.tsv
if out=$(python3 files/check_regions.py /tmp/reg-over.tsv 2>&1); then echo "OVERLAP_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED BAR_OVERLAPS_PICTURE" && echo "OK overlap arm" || { echo "OVERLAP_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "case 5: red arm, a picture region shrunk to a sliver is refused by name"
printf 'frame\tkind\ty0\ty1\tx0\tx1\n0\tbar\t0\t230\t0\t720\n0\tbar\t240\t480\t0\t720\n0\tpicture\t230\t240\t0\t720\n' > /tmp/reg-small.tsv
if out=$(python3 files/check_regions.py /tmp/reg-small.tsv 2>&1); then echo "SMALL_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED PICTURE_TOO_SMALL" && echo "OK small arm" || { echo "SMALL_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "checks=6 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
