#!/bin/sh
# One command. Standard library only, no compiler, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/line"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
if grep -Eq 'import subprocess|swiftc|xcrun|PIL|numpy' line_rule.py; then
  echo "SELFTEST_FAILED the measurement is not a standard-library source reading any more"
  exit 1
fi

python3 line_rule.py --self-check | tee /tmp/line-self.out
grep -q '^SELFTEST_OK checks=11 cases=4$' /tmp/line-self.out || {
  echo "SELFTEST_FAILED the self-check did not report 11 checks over 4 cases"; exit 1; }

echo "--- the 59-span set (cap 32), the set the landed deviation cards measured"
python3 line_rule.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv \
  | tee /tmp/line-32.out
if ! grep -q '^LINE_THRESHOLD px2=160.0000 above=3 spans=a:0#8,a:0#9,a:0#3$' /tmp/line-32.out; then
  echo "SELFTEST_FAILED the 59-span set does not have the three spans recorded above 160: $(grep '^LINE_THRESHOLD' /tmp/line-32.out)"
  exit 1
fi
if ! grep -q '^LINE_BAND lo=158.0000 hi=317.0000 inside=3 spans=a:0#8,a:0#9,a:0#3$' /tmp/line-32.out; then
  echo "SELFTEST_FAILED the band 158 to 317 is not the three recorded spans: $(grep '^LINE_BAND' /tmp/line-32.out)"
  exit 1
fi
# The bow this card measures has to be the bow the landed deviation card measured, or the two cards are
# measuring different things under the same word.
if ! grep -q '^BOW quantiles p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824 mean=2.9253$' /tmp/line-32.out; then
  echo "SELFTEST_FAILED the bow does not reproduce the landed card's published quantiles: $(grep '^BOW' /tmp/line-32.out)"
  exit 1
fi
echo "BOW_CROSSCHECK_OK the bow reproduces the landed deviation card's published quantiles"

echo "--- the 53-span set (cap 64), where the derivation cap is looser"
python3 line_rule.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs.tsv | tee /tmp/line-64.out
if ! grep -q '^LINE_THRESHOLD px2=160.0000 above=8 spans=o:1#0,o:1#1,g:1#1,g:0#10,g:1#0,a:0#8,a:0#9,a:0#3$' /tmp/line-64.out; then
  echo "SELFTEST_FAILED the 53-span set does not have the eight spans recorded above 160: $(grep '^LINE_THRESHOLD' /tmp/line-64.out)"
  exit 1
fi

echo "--- where the count moves, so the threshold is visibly a choice and not a fact"
python3 line_rule.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv --threshold 150 | grep '^LINE_THRESHOLD'
python3 line_rule.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv --threshold 180 | grep '^LINE_THRESHOLD'

echo "--- arm: the chord standing in for its arc, which must measure nothing"
python3 line_rule.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv --chord-only \
  | tee /tmp/line-chord.out | grep -E '^LINE_THRESHOLD|^LINE_BAND'
if ! grep -q '^LINE_THRESHOLD px2=160.0000 above=0 spans=none$' /tmp/line-chord.out; then
  echo "SELFTEST_FAILED the chord-only arm still found spans above the threshold: $(grep '^LINE_THRESHOLD' /tmp/line-chord.out)"
  exit 1
fi
echo "REDARM_OK with every bow zero the threshold converts nothing, so the count above it is a real count"
