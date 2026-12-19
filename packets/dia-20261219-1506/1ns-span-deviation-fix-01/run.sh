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

# The corrected derivation, compared with the shipped pairs.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv \
  > /tmp/derive-fixed.tsv 2> /tmp/derive-fixed.log
cat /tmp/derive-fixed.log
if ! cmp -s /tmp/derive-fixed.tsv record/corrected-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped corrected pairs are not what the rule produces"
  exit 1
fi
if ! grep -q 'duplicates_total=2$' /tmp/derive-fixed.log; then
  echo "SELFTEST_FAILED the corrected derivation does not report the two unaddressable halves: $(tail -1 /tmp/derive-fixed.log)"
  exit 1
fi

# Arm one: the old selector must reproduce the old corpus's eight repeats.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv --legacy-select \
  > /tmp/derive-legacy.tsv 2> /tmp/derive-legacy.log
cat /tmp/derive-legacy.log
if ! grep -q 'total_spans=47 duplicates_total=8$' /tmp/derive-legacy.log; then
  echo "SELFTEST_FAILED the legacy selector arm does not reproduce the old repeats: $(tail -1 /tmp/derive-legacy.log)"
  exit 1
fi
echo "LEGACY_ARM_OK the old selector reproduces 47 spans and 8 repeats"

# The corrected corpus, measured. Every figure is pinned: a silent return to the old selector would
# otherwise pass as "some number".
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/corrected-span-pairs.tsv | tee /tmp/m-corr.out
if ! grep -q '^SPANS total=55 measurable=55 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-corr.out; then
  echo "SELFTEST_FAILED the corrected corpus does not measure as recorded"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=0 unique=55 ' /tmp/m-corr.out; then
  echo "SELFTEST_FAILED the corrected corpus reports repeats"; exit 1
fi
if ! grep -q '^BOW quantiles p50=3.0155 p90=5.7752 p99=7.5793 max=8.1705 ' /tmp/m-corr.out; then
  echo "SELFTEST_FAILED the corrected quantiles are not the recorded ones"; exit 1
fi

# The superseded record, so the two defects are visible rather than described.
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/superseded-span-pairs.tsv | tee /tmp/m-sup.out
if ! grep -q '^DUPLICATES pairs=8 unique=47 ' /tmp/m-sup.out; then
  echo "SELFTEST_FAILED the superseded record does not show its eight repeats"; exit 1
fi
echo "SUPERSEDED_OK 55 rows, 47 distinct pairs, eight repeats"

# Arm three: the chord-only mutation, judged by its own line, through this script.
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
