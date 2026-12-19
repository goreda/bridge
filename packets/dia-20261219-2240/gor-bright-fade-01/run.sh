#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
checks=0
checks=$((checks+1)); echo "case 1: every pin row is well formed and appears in the card"
out=$(python3 files/check_pins.py files/pins.tsv TASK.md 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }
checks=$((checks+1)); echo "case 2: the anchor check reads the line it names"
rm -rf /tmp/tree-mini /tmp/tree-bad; mkdir -p /tmp/tree-mini/a /tmp/tree-bad/a
printf 'local x = 1\nfunction SDR_STATE.write_gamma(now)\n' > /tmp/tree-mini/a/f.lua
printf 'local x = 1\nfunction SDR_STATE.other(now)\n' > /tmp/tree-bad/a/f.lua
printf 'pin\tfile\tline\tanchor\trole\tnote\nz1\ta/f.lua\t2\tfunction SDR_STATE.write_gamma(now)\ttarget\tthe writer\nz2\ta/f.lua\t1\tlocal x = 1\tcaller\tthe call site\n' > /tmp/pins-mini.tsv
printf '# z1 a/f.lua:2 function SDR_STATE.write_gamma(now) z2 a/f.lua:1 local x = 1\n' > /tmp/task-mini.md
if out2=$(python3 files/check_pins.py /tmp/pins-mini.tsv /tmp/task-mini.md --tree /tmp/tree-mini 2>&1); then
  printf '%s\n' "$out2" | grep -q "anchors_checked=2" && echo "OK anchor matched" || { echo "ANCHOR_MATCH_NOT_REPORTED"; fails=$((fails+1)); }
else echo "ANCHOR_CHECK_REFUSED_A_MATCH"; printf '%s\n' "$out2"; fails=$((fails+1)); fi
checks=$((checks+1)); echo "case 3: red arm, an anchor that is not on its line is refused by name"
if out3=$(python3 files/check_pins.py /tmp/pins-mini.tsv /tmp/task-mini.md --tree /tmp/tree-bad 2>&1); then
  echo "ANCHOR_ARM_DID_NOT_FIRE"; fails=$((fails+1))
else
  printf '%s\n' "$out3" | grep -q "REFUSED ANCHOR_NOT_ON_LINE" && echo "OK anchor arm" || { echo "ANCHOR_ARM_WRONG_REASON"; fails=$((fails+1)); }
fi
checks=$((checks+1)); echo "case 4: red arm, a duplicated pin id is refused by name"
cp files/pins.tsv /tmp/pins-dup.tsv; head -2 files/pins.tsv | tail -1 >> /tmp/pins-dup.tsv
if out4=$(python3 files/check_pins.py /tmp/pins-dup.tsv TASK.md 2>&1); then echo "DUP_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out4" | grep -q "REFUSED DUPLICATE_PIN" && echo "OK dup arm" || { echo "DUP_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
checks=$((checks+1)); echo "case 5: red arm, a line number that is not a number is refused by name"
awk -F'\t' 'BEGIN{OFS="\t"} NR==2{$3="zero"} {print}' files/pins.tsv > /tmp/pins-line.tsv
if out5=$(python3 files/check_pins.py /tmp/pins-line.tsv TASK.md 2>&1); then echo "LINE_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out5" | grep -q "REFUSED BAD_LINE" && echo "OK line arm" || { echo "LINE_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "checks=$checks fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
