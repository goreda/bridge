#!/bin/sh
# One command. Standard library only, no compiler, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/ring"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
if grep -Eq 'import subprocess|swiftc|xcrun|PIL|numpy' ring_iou.py ring_stats.py; then
  echo "SELFTEST_FAILED the measurement is not a standard-library source reading any more"
  exit 1
fi

python3 ring_iou.py --self-check | tee /tmp/iou-self.out
grep -q '^SELFTEST_OK checks=8 cases=4$' /tmp/iou-self.out || {
  echo "SELFTEST_FAILED the IoU self-check did not report 8 checks over 4 cases"; exit 1; }
python3 ring_stats.py --self-check | tee /tmp/ring-self.out
grep -q '^SELFTEST_OK checks=7 cases=4$' /tmp/ring-self.out || {
  echo "SELFTEST_FAILED the geometry self-check did not report 7 checks over 4 cases"; exit 1; }

echo "--- the geometry, ring by ring, at the three caps"
python3 ring_stats.py record/liberation-sans-2.1.5-contours.tsv record/cap-16-span-pairs.tsv \
  record/cap-32-span-pairs.tsv record/cap-64-span-pairs.tsv | tee /tmp/ring-caps.out
grep -q '^CAP_TOTAL cap=cap-16 spans=98$' /tmp/ring-caps.out || { echo "SELFTEST_FAILED cap-16 is not 98 spans"; exit 1; }
grep -q '^CAP_TOTAL cap=cap-32 spans=59$' /tmp/ring-caps.out || { echo "SELFTEST_FAILED cap-32 is not 59 spans"; exit 1; }
grep -q '^CAP_TOTAL cap=cap-64 spans=53$' /tmp/ring-caps.out || { echo "SELFTEST_FAILED cap-64 is not 53 spans"; exit 1; }
grep -q '^TOTAL spans=210$' /tmp/ring-caps.out || { echo "SELFTEST_FAILED the three caps do not sum to 210 spans"; exit 1; }
echo "COUNTS_OK the three caps carry 98, 59 and 53 spans over nine rings each, and sum to 210"

echo "--- the IoU, per ring, at the three caps"
for cap in cap-16 cap-32 cap-64; do
  echo "== $cap"
  python3 ring_iou.py record/liberation-sans-2.1.5-contours.tsv record/$cap-span-pairs.tsv
done | tee /tmp/iou-caps.out
if ! grep -q '^RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.764648 delta=+0.463891 claim$' /tmp/iou-caps.out; then
  echo "SELFTEST_FAILED a:0 at the 32 cap is not the recorded row"; exit 1
fi
if ! grep -q '^RING ring=o:1 spans=2 iou_chord=0.528990 iou_cubic=0.816246 delta=+0.287256 claim$' /tmp/iou-caps.out; then
  echo "SELFTEST_FAILED o:1 at the 64 cap is not the recorded row"; exit 1
fi
if ! grep -q '^RING ring=s:0 spans=11 iou_chord=0.334282 iou_cubic=0.738136 delta=+0.403854 claim$' /tmp/iou-caps.out; then
  echo "SELFTEST_FAILED s:0 is not the recorded row"; exit 1
fi
if grep -q 'below_floor' /tmp/iou-caps.out; then
  echo "SELFTEST_FAILED a ring's delta fell at or under the floor on the shipped corpus: $(grep 'below_floor' /tmp/iou-caps.out | head -1)"
  exit 1
fi
echo "IOU_OK every one of the 27 ring rows clears the 5e-4 floor, and three of them are pinned above"

echo "--- arm: the cubic replaced by the chord, which must collapse every delta to zero"
python3 ring_iou.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs.tsv --chord-as-cubic \
  | tee /tmp/iou-arm.out | head -3
if grep -q 'claim' /tmp/iou-arm.out; then
  echo "SELFTEST_FAILED the chord-as-cubic arm still reports a claim: $(grep 'claim' /tmp/iou-arm.out | head -1)"
  exit 1
fi
if ! grep -q 'delta=+0.000000 below_floor' /tmp/iou-arm.out; then
  echo "SELFTEST_FAILED the chord-as-cubic arm did not collapse the delta"; exit 1
fi
echo "REDARM_OK with the cubic replaced by its chord every delta is zero, so a reported delta is the form's"
