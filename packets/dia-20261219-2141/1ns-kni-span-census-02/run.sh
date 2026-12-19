#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the shipped set"
out=$(python3 files/harness.py files/glyphs.json 2>&1)
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -qxF "glyphs=8 curve_spans=16 line_spans=0" || { echo "PIN_MISSING base census"; fails=$((fails+1)); }
echo "case 2: a valid rewrite, one C replaced by an L with L's own arity"
out2=$(python3 files/harness.py files/glyphs-rewritten.json 2>&1)
printf '%s\n' "$out2"
printf '%s\n' "$out2" | grep -qxF "glyphs=8 curve_spans=15 line_spans=1" || { echo "REWRITE_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
echo "case 3: red arm, a malformed path is refused with its own error code"
if out3=$(python3 files/harness.py files/glyphs-malformed.json 2>&1); then
  echo "RED_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "PATH_ARITY C" && printf '%s\n' "$out3" | grep -q "glyph=g02" && echo "OK red arm: $(printf '%s\n' "$out3" | grep -m1 REFUSED)" || { echo "RED_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "checks=3 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
