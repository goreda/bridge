#!/bin/sh
# One command. Standard library only, no compiler, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ring"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
if grep -Eq 'import subprocess|swiftc|xcrun|PIL|numpy' ring_stats.py; then
  echo "SELFTEST_FAILED the measurement is not a standard-library source reading any more"
  exit 1
fi

python3 ring_stats.py --self-check | tee /tmp/ring-self.out
grep -q '^SELFTEST_OK checks=7 cases=4$' /tmp/ring-self.out || {
  echo "SELFTEST_FAILED the self-check did not report 7 checks over 4 cases"; exit 1; }

echo "--- the three derivation caps, ring by ring"
python3 ring_stats.py record/liberation-sans-2.1.5-contours.tsv record/cap-16-span-pairs.tsv \
  record/cap-32-span-pairs.tsv record/cap-64-span-pairs.tsv | tee /tmp/ring-caps.out
if ! grep -q '^CAP_TOTAL cap=cap-16 spans=98$' /tmp/ring-caps.out; then
  echo "SELFTEST_FAILED the 16 cap does not carry the 98 spans recorded"; exit 1
fi
if ! grep -q '^CAP_TOTAL cap=cap-32 spans=59$' /tmp/ring-caps.out; then
  echo "SELFTEST_FAILED the 32 cap does not carry the 59 spans recorded"; exit 1
fi
if ! grep -q '^CAP_TOTAL cap=cap-64 spans=53$' /tmp/ring-caps.out; then
  echo "SELFTEST_FAILED the 64 cap does not carry the 53 spans recorded"; exit 1
fi
if ! grep -q '^TOTAL spans=210$' /tmp/ring-caps.out; then
  echo "SELFTEST_FAILED the three caps do not sum to 210 spans"; exit 1
fi
echo "COUNTS_OK the three caps carry 98, 59 and 53 spans over nine rings each, and sum to 210"

echo "--- the ring that loses most of its own length to the straight form, at each cap"
grep '^RING ring=o:1 ' /tmp/ring-caps.out
if ! grep -q '^RING ring=o:1 spans=2 chords=57.0415 contour=75.5628 ratio=0.754889 maxbow=11.1088$' /tmp/ring-caps.out; then
  echo "SELFTEST_FAILED o:1 at the 64 cap is not the recorded ring"; exit 1
fi
echo "RING_OK o:1 keeps 0.754889 of its contour length as a polygon at the 64 cap"

echo "--- arm: the arc standing in for itself, which must measure no bow"
python3 ring_stats.py record/liberation-sans-2.1.5-contours.tsv record/cap-32-span-pairs.tsv --arc-as-chord \
  | tee /tmp/ring-chord.out | head -3
if ! grep -q 'maxbow=0.0000' /tmp/ring-chord.out; then
  echo "SELFTEST_FAILED the arc-as-chord arm still reports a bow"; exit 1
fi
echo "REDARM_OK with every arc replaced by its chord the bow is zero, so a reported bow is a measured one"
