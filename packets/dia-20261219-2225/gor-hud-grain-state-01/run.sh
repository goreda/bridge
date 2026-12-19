#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the pin table is well formed and every row is in the card"
out=$(python3 files/check_pins.py files/pins.tsv TASK.md 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }
echo "case 2: red arm, a duplicated pin id is refused by name"
cp files/pins.tsv /tmp/pins-dup.tsv
head -2 files/pins.tsv | tail -1 >> /tmp/pins-dup.tsv
if out2=$(python3 files/check_pins.py /tmp/pins-dup.tsv TASK.md 2>&1); then
  echo "DUP_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out2" | grep -q "REFUSED DUPLICATE_PIN" && echo "OK dup arm" || { echo "DUP_ARM_WRONG_REASON"; printf '%s\n' "$out2"; fails=$((fails+1)); }
fi
echo "case 3: red arm, a line number that is not a number is refused by name"
awk -F'\t' 'BEGIN{OFS="\t"} NR==2{$3="zero"} {print}' files/pins.tsv > /tmp/pins-line.tsv
if out3=$(python3 files/check_pins.py /tmp/pins-line.tsv TASK.md 2>&1); then
  echo "LINE_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "REFUSED BAD_LINE" && echo "OK line arm" || { echo "LINE_ARM_WRONG_REASON"; printf '%s\n' "$out3"; fails=$((fails+1)); }
fi
echo "case 4: red arm, an empty anchor is refused by name"
awk -F'\t' 'BEGIN{OFS="\t"} NR==2{$4=""} {print}' files/pins.tsv > /tmp/pins-anchor.tsv
if out4=$(python3 files/check_pins.py /tmp/pins-anchor.tsv TASK.md 2>&1); then
  echo "ANCHOR_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out4" | grep -q "REFUSED EMPTY_ANCHOR" && echo "OK anchor arm" || { echo "ANCHOR_ARM_WRONG_REASON"; printf '%s\n' "$out4"; fails=$((fails+1)); }
fi
echo "checks=4 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
