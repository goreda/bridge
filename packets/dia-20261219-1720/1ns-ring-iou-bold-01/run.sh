#!/bin/sh
# One command. Standard library only, no compiler, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ring"
export PYTHONDONTWRITEBYTECODE=1
rm -rf __pycache__
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
if grep -Eq 'import subprocess|swiftc|xcrun|PIL|numpy' ring_iou.py ring_stats.py; then
  echo "SELFTEST_FAILED the measurement is not a standard-library source reading any more"
  exit 1
fi

python3 ring_iou.py --self-check | tee /tmp/bold-iou-self.out
grep -q '^SELFTEST_OK checks=8 cases=4$' /tmp/bold-iou-self.out || {
  echo "SELFTEST_FAILED the IoU self-check did not report 8 checks over 4 cases"; exit 1; }
python3 ring_stats.py --self-check | tee /tmp/bold-ring-self.out
grep -q '^SELFTEST_OK checks=7 cases=4$' /tmp/bold-ring-self.out || {
  echo "SELFTEST_FAILED the geometry self-check did not report 7 checks over 4 cases"; exit 1; }

echo "--- the bold corpus, ring by ring"
python3 ring_stats.py record/liberation-sans-bold-2.1.5-contours.tsv \
  record/liberation-sans-bold-2.1.5-span-pairs.tsv | tee /tmp/bold-geo.out
grep -q '^CAP_TOTAL cap=liberation-sans-bold-2.1.5 spans=59$' /tmp/bold-geo.out || {
  echo "SELFTEST_FAILED the bold span set is not the recorded 59 spans"; exit 1; }

echo "--- the IoU, per ring, on the bold corpus"
python3 ring_iou.py record/liberation-sans-bold-2.1.5-contours.tsv \
  record/liberation-sans-bold-2.1.5-span-pairs.tsv | tee /tmp/bold-iou.out
if ! grep -q '^RING ring=a:0 spans=10 iou_chord=0.404606 iou_cubic=0.838031 delta=+0.433425 claim$' /tmp/bold-iou.out; then
  echo "SELFTEST_FAILED a:0 is not the recorded row"; exit 1
fi
if ! grep -q '^RING ring=g:0 spans=13 iou_chord=0.740106 iou_cubic=0.943937 delta=+0.203831 claim$' /tmp/bold-iou.out; then
  echo "SELFTEST_FAILED g:0 is not the recorded row"; exit 1
fi
if ! grep -q '^RING ring=e:1 spans=3 iou_chord=0.951347 iou_cubic=0.986905 delta=+0.035558 claim$' /tmp/bold-iou.out; then
  echo "SELFTEST_FAILED e:1 is not the recorded row"; exit 1
fi
if grep -q 'below_floor' /tmp/bold-iou.out; then
  echo "SELFTEST_FAILED a bold ring's delta fell at or under the floor: $(grep 'below_floor' /tmp/bold-iou.out | head -1)"
  exit 1
fi
echo "IOU_OK all nine bold rings clear the 5e-4 floor, and three rows are pinned above"

echo "--- arm: the cubic replaced by the chord, which must collapse every delta to zero"
python3 ring_iou.py record/liberation-sans-bold-2.1.5-contours.tsv \
  record/liberation-sans-bold-2.1.5-span-pairs.tsv --chord-as-cubic | tee /tmp/bold-arm.out | head -3
if grep -q 'claim' /tmp/bold-arm.out; then
  echo "SELFTEST_FAILED the chord-as-cubic arm still reports a claim"; exit 1
fi
if ! grep -q 'delta=+0.000000 below_floor' /tmp/bold-arm.out; then
  echo "SELFTEST_FAILED the chord-as-cubic arm did not collapse the delta"; exit 1
fi
echo "REDARM_OK with the cubic replaced by its chord every delta is zero, so a reported delta is the form's"
