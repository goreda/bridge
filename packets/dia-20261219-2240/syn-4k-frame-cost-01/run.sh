#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the frame source is deterministic for a seed"
a=$(python3 files/gen_frames.py --seed 7 --count 3 2>&1)
b=$(python3 files/gen_frames.py --seed 7 --count 3 2>&1)
[ "$a" = "$b" ] && echo "OK deterministic" || { echo "GEN_NOT_DETERMINISTIC"; fails=$((fails+1)); }
printf '%s\n' "$a" | grep -q "^frames=3 " && echo "OK frame count" || { echo "GEN_COUNT_WRONG"; fails=$((fails+1)); }
echo "case 2: a table in the 2160 class is accepted"
printf 'frame\twidth\theight\tper_frame_ms\n0\t3840\t2160\t41.5\n1\t3840\t2160\t41.9\n2\t3840\t2160\t42.2\n' > /tmp/cost-ok.tsv
python3 files/check_cost_table.py /tmp/cost-ok.tsv | grep -q "COST_TABLE_OK rows=3" && echo "OK clean table" || { echo "CLEAN_TABLE_REFUSED"; fails=$((fails+1)); }
echo "case 3: red arm, a row from another class is refused by name"
printf 'frame\twidth\theight\tper_frame_ms\n0\t3840\t2160\t41.5\n1\t1920\t1080\t9.9\n2\t3840\t2160\t42.2\n' > /tmp/cost-class.tsv
if out=$(python3 files/check_cost_table.py /tmp/cost-class.tsv 2>&1); then echo "CLASS_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED WRONG_CLASS" && echo "OK class arm" || { echo "CLASS_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "case 4: red arm, a table with no per-frame number is refused by name"
printf 'frame\twidth\theight\n0\t3840\t2160\n1\t3840\t2160\n2\t3840\t2160\n' > /tmp/cost-head.tsv
if out=$(python3 files/check_cost_table.py /tmp/cost-head.tsv 2>&1); then echo "HEADER_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED BAD_HEADER" && echo "OK header arm" || { echo "HEADER_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "checks=5 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
