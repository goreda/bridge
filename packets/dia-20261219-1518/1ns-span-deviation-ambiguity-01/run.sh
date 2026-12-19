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

# The shipped pairs, and the ambiguity count at each cap. The count is the point: at a 64-unit cap the
# criterion finds two spans whose two ways round are within 5 percent, so a run that printed zero
# without evaluating anything would fail here instead of passing quietly.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv \
  > /tmp/derive-amb.tsv 2> /tmp/derive-amb.log
grep '^DERIVE caps' /tmp/derive-amb.log
if ! cmp -s /tmp/derive-amb.tsv record/liberation-sans-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces"; exit 1
fi
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv | tee /tmp/m-amb32.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-16-span-pairs.tsv | tee /tmp/m-amb16.out
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/cap-64-span-pairs.tsv | tee /tmp/m-amb64.out
grep -q '^SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-amb32.out || { echo "SELFTEST_FAILED cap 32 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=98 measurable=98 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-amb16.out || { echo "SELFTEST_FAILED cap 16 does not measure as recorded"; exit 1; }
grep -q '^SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0$' /tmp/m-amb64.out || { echo "SELFTEST_FAILED cap 64 does not report its two ambiguous arcs"; exit 1; }
echo "AMBIGUITY_OK 0 / 0 / 2 at caps 16 / 32 / 64, evaluated not assumed"

# Arm: the chord-only mutation, judged by its own line, through this script.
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
