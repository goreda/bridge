#!/bin/sh
# One command. Standard library only, no bytecode beside the payload.
set -e
cd "$(dirname "$0")/files/dev"
export PYTHONDONTWRITEBYTECODE=1
if find . -name '*.pyc' -o -name '__pycache__' -o -name '*.pyo' | grep -q .; then
  echo "SELFTEST_FAILED bytecode or cache file beside the payload"
  exit 1
fi
python3 deviation.py --self-check fixtures
python3 deviation.py --contour-audit record/liberation-sans-2.1.5-contours.tsv | tail -1
if ! python3 deviation.py --contour-audit record/liberation-sans-2.1.5-contours.tsv | grep -q 'over=0$'; then
  echo "SELFTEST_FAILED the shipped contour does not audit clean"; exit 1
fi

python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv \
  > /tmp/derive-amb2.tsv 2> /tmp/derive-amb2.log
grep '^DERIVE caps' /tmp/derive-amb2.log
if ! cmp -s /tmp/derive-amb2.tsv record/liberation-sans-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces"; exit 1
fi

python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv | tee /tmp/m-ac32.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-16-span-pairs.tsv | tee /tmp/m-ac16.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs.tsv | tee /tmp/m-ac64.out
grep -q '^SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-ac32.out || { echo "SELFTEST_FAILED cap 32 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=98 measurable=98 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-ac16.out || { echo "SELFTEST_FAILED cap 16 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0$' /tmp/m-ac64.out || { echo "SELFTEST_FAILED cap 64 does not report its two ambiguous spans"; exit 1; }

# Arm one: the same 53 spans, each row written twice. The duplicate count must rise and the ambiguity
# count must not, because the count is of distinct spans, not of rows.
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs-doubled.tsv | tee /tmp/m-ac64d.out
if ! grep -q '^SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0$' /tmp/m-ac64d.out; then
  echo "SELFTEST_FAILED the doubled corpus changed the ambiguity count: $(head -1 /tmp/m-ac64d.out)"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=53 unique=53 ' /tmp/m-ac64d.out; then
  echo "SELFTEST_FAILED the doubled corpus does not report its 53 repeats: $(head -2 /tmp/m-ac64d.out | tail -1)"; exit 1
fi
echo "DISTINCT_OK doubling the rows doubles the repeats and leaves ambiguous_arc at 2"

# Arm two: the chord-only mutation, judged by its own line, through this script.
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
