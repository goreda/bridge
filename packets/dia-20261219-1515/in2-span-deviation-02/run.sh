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

# The contour must be sampled all the way round, closing segment included.
python3 deviation.py --contour-audit record/liberation-sans-bold-2.1.5-contours.tsv | tee /tmp/audit-bold.out
if ! grep -q 'total_contours=9 total_points=3166 .* over=0$' /tmp/audit-bold.out; then
  echo "SELFTEST_FAILED the shipped contour does not audit clean: $(tail -1 /tmp/audit-bold.out)"
  exit 1
fi
echo "AUDIT_OK shipped contour -> 9 contours, 3166 points, no unsampled closing segment"

# Arm one: the contour this card replaces, which the audit must fail rather than pass.
if python3 deviation.py --contour-audit record/superseded-unsampled-contours.tsv > /tmp/audit-sup.out 2>&1; then
  echo "SELFTEST_FAILED the superseded contour passed the audit"
  exit 1
fi
grep -E 'OVER|total_contours' /tmp/audit-sup.out
if ! grep -q 'max_step=1.7187 .* over=1$' /tmp/audit-sup.out; then
  echo "SELFTEST_FAILED the superseded contour does not show its 1.7187 unsampled closing segment: $(tail -1 /tmp/audit-sup.out)"
  exit 1
fi
echo "SUPERSEDED_ARM_OK the old contour fails the audit on a 1.7187 closing segment"

# The shipped pairs are the derivation's own output on the shipped contour.
python3 deviation.py --derive record/liberation-sans-bold-2.1.5-contours.tsv \
  > /tmp/derive-bold2.tsv 2> /tmp/derive-bold2.log
cat /tmp/derive-bold2.log
if ! cmp -s /tmp/derive-bold2.tsv record/liberation-sans-bold-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces on this contour"; exit 1
fi
if ! grep -q 'total_spans=59 duplicates_total=0 spans_over_cap=0$' /tmp/derive-bold2.log; then
  echo "SELFTEST_FAILED the derivation does not audit clean: $(tail -1 /tmp/derive-bold2.log)"; exit 1
fi

python3 deviation.py record/liberation-sans-bold-2.1.5-contours.tsv record/liberation-sans-bold-2.1.5-span-pairs.tsv | tee /tmp/m-bold2.out
if ! grep -q '^SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-bold2.out; then
  echo "SELFTEST_FAILED the corpus does not measure as recorded"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=0 unique=59 ' /tmp/m-bold2.out; then
  echo "SELFTEST_FAILED the corpus reports repeats"; exit 1
fi
if ! grep -q '^BOW quantiles p50=3.2847 p90=5.7295 p99=7.9966 max=8.3243 ' /tmp/m-bold2.out; then
  echo "SELFTEST_FAILED the quantiles are not the recorded ones"; exit 1
fi
echo "NUMBERS_OK the corrected contour gives the numbers the previous card published"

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
