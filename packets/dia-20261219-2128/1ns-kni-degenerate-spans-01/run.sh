#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the counts on the shipped 62 glyph set"
out=$(python3 files/harness.py files/glyphs.json 2>&1); rc=$?
printf '%s\n' "$out"
for want in "glyphs=62" "points_raw=1442" "nodes_distinct=1428" "degenerate_spans=7" "nodes_after_cleanup=1428"; do
  printf '%s\n' "$out" | grep -qxF "$want" || { echo "PIN_MISSING $want"; fails=$((fails+1)); }
done
[ "$rc" -eq 0 ] || { echo "HARNESS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: one extra glyph with a rewritten first segment moves the count"
if out2=$(python3 files/harness.py files/glyphs-arm.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out2" | grep -q "MISMATCH" && echo "OK red arm: $(printf '%s\n' "$out2" | grep -m1 MISMATCH)" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out2"; fails=$((fails+1)); }
fi
echo "checks=2 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
