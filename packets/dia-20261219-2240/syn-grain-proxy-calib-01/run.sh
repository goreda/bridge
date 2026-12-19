#!/bin/bash
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
echo "case 1: the grain source is deterministic and moves with the amount"
a=$(python3 files/gen_grain.py --seed 11 --amount 40 --count 1 2>&1)
b=$(python3 files/gen_grain.py --seed 11 --amount 40 --count 1 2>&1)
c=$(python3 files/gen_grain.py --seed 11 --amount 90 --count 1 2>&1)
[ "$a" = "$b" ] && echo "OK deterministic" || { echo "GEN_NOT_DETERMINISTIC"; fails=$((fails+1)); }
[ "$a" != "$c" ] && echo "OK amount moves the frame" || { echo "AMOUNT_DID_NOT_MOVE_FRAME"; fails=$((fails+1)); }
echo "case 2: a contiguous sigma table with samples and a basis is accepted"
printf 'bin\tluma_lo\tluma_hi\tsigma\tsamples\tshift\n0\t0\t15\t2.41\t1200\t0\n1\t16\t31\t2.55\t2400\t0\n2\t32\t47\t2.60\t2400\t0\n' > /tmp/sig-ok.tsv
python3 files/check_sigma_table.py /tmp/sig-ok.tsv | grep -q "SIGMA_TABLE_OK bins=3" && echo "OK clean table" || { echo "CLEAN_TABLE_REFUSED"; fails=$((fails+1)); }
echo "case 3: red arm, a table with a bin gap is refused by name"
printf 'bin\tluma_lo\tluma_hi\tsigma\tsamples\tshift\n0\t0\t15\t2.41\t1200\t0\n1\t16\t31\t2.55\t2400\t0\n2\t48\t63\t2.60\t2400\t0\n' > /tmp/sig-gap.tsv
if out=$(python3 files/check_sigma_table.py /tmp/sig-gap.tsv 2>&1); then echo "GAP_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED BIN_GAP" && echo "OK gap arm" || { echo "GAP_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "case 4: red arm, a bin with no samples is refused by name"
printf 'bin\tluma_lo\tluma_hi\tsigma\tsamples\tshift\n0\t0\t15\t2.41\t1200\t0\n1\t16\t31\t2.55\t0\t0\n2\t32\t47\t2.60\t2400\t0\n' > /tmp/sig-samp.tsv
if out=$(python3 files/check_sigma_table.py /tmp/sig-samp.tsv 2>&1); then echo "SAMPLES_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED NO_SAMPLES" && echo "OK samples arm" || { echo "SAMPLES_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "case 5: red arm, a zero sigma is refused by name"
printf 'bin\tluma_lo\tluma_hi\tsigma\tsamples\tshift\n0\t0\t15\t0.0\t1200\t0\n1\t16\t31\t2.55\t2400\t0\n2\t32\t47\t2.60\t2400\t0\n' > /tmp/sig-zero.tsv
if out=$(python3 files/check_sigma_table.py /tmp/sig-zero.tsv 2>&1); then echo "ZERO_ARM_DID_NOT_FIRE"; fails=$((fails+1)); else
  printf '%s\n' "$out" | grep -q "REFUSED ZERO_SIGMA" && echo "OK zero arm" || { echo "ZERO_ARM_WRONG_REASON"; fails=$((fails+1)); }; fi
echo "checks=6 fails=$fails"
[ "$fails" -eq 0 ] && { echo SELFTEST_OK; exit 0; }
echo SELFTEST_FAIL; exit 1
