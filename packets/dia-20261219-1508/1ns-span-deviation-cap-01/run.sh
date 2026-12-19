#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/dev"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
python3 deviation.py --self-check fixtures

for cap in 16 32 64; do
  python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv --caps $cap 1.45 \
    > /tmp/cap-$cap.tsv 2> /tmp/cap-$cap.log
  cat /tmp/cap-$cap.log
  if ! cmp -s /tmp/cap-$cap.tsv record/cap-$cap-span-pairs.tsv; then
    echo "SELFTEST_FAILED the shipped cap-$cap pairs are not what the rule produces at that cap"; exit 1
  fi
  if ! grep -q 'duplicates_total=0$' /tmp/cap-$cap.log; then
    echo "SELFTEST_FAILED cap $cap reports repeats: $(tail -1 /tmp/cap-$cap.log)"; exit 1
  fi
done
echo "DERIVE_OK three caps, every span carrying its side"

python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-16-span-pairs.tsv | tee /tmp/m16.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-32-span-pairs.tsv | tee /tmp/m32.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs.tsv | tee /tmp/m64.out
grep -q '^SPANS total=97 measurable=97 ' /tmp/m16.out || { echo "SELFTEST_FAILED cap 16 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=57 measurable=57 ' /tmp/m32.out || { echo "SELFTEST_FAILED cap 32 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=51 measurable=51 ' /tmp/m64.out || { echo "SELFTEST_FAILED cap 64 does not measure as recorded"; exit 1; }
grep -q '^BOW quantiles p50=0.9607 ' /tmp/m16.out || { echo "SELFTEST_FAILED cap 16 p50 is not the recorded one"; exit 1; }
grep -q '^BOW quantiles p50=3.1048 ' /tmp/m32.out || { echo "SELFTEST_FAILED cap 32 p50 is not the recorded one"; exit 1; }
grep -q '^BOW quantiles p50=3.5974 ' /tmp/m64.out || { echo "SELFTEST_FAILED cap 64 p50 is not the recorded one"; exit 1; }
echo "CAPS_OK 16/32/64 -> 97/57/51 spans, three different distributions"

if python3 deviation.py --mutate chord-only fixtures/square-contour.tsv fixtures/square-spans.tsv \
     > /tmp/mut.out 2>&1; then :; else
  echo "SELFTEST_FAILED the mutation run itself failed: $(tail -1 /tmp/mut.out)"
  exit 1
fi
if ! grep -q '^MUTATION chord-only spans=2 all_bow_zero=True' /tmp/mut.out; then
  echo "SELFTEST_FAILED the mutation was not the chord-only defect: $(tail -1 /tmp/mut.out)"
  exit 1
fi
echo "REDARM_OK chord-only -> every bow zero, and this script refuses that line"
