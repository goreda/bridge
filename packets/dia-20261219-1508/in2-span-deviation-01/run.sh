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

python3 deviation.py --derive record/liberation-sans-bold-2.1.5-contours.tsv \
  > /tmp/derive-bold.tsv 2> /tmp/derive-bold.log
cat /tmp/derive-bold.log
if ! cmp -s /tmp/derive-bold.tsv record/liberation-sans-bold-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces on this contour"; exit 1
fi
if ! grep -q 'total_spans=59 duplicates_total=0$' /tmp/derive-bold.log; then
  echo "SELFTEST_FAILED the derivation does not produce 59 distinct sides: $(tail -1 /tmp/derive-bold.log)"
  exit 1
fi

python3 deviation.py --derive record/liberation-sans-bold-2.1.5-contours.tsv --legacy-select \
  > /tmp/derive-bold-legacy.tsv 2> /tmp/derive-bold-legacy.log
cat /tmp/derive-bold-legacy.log
if ! grep -q 'total_spans=48 duplicates_total=7$' /tmp/derive-bold-legacy.log; then
  echo "SELFTEST_FAILED the legacy selector arm does not show its seven repeats"; exit 1
fi
echo "LEGACY_ARM_OK the count-based selector loses eleven spans and repeats seven"

python3 deviation.py record/liberation-sans-bold-2.1.5-contours.tsv record/liberation-sans-bold-2.1.5-span-pairs.tsv | tee /tmp/m-bold.out
if ! grep -q '^SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-bold.out; then
  echo "SELFTEST_FAILED the corpus does not measure as recorded"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=0 unique=59 ' /tmp/m-bold.out; then
  echo "SELFTEST_FAILED the corpus reports repeats"; exit 1
fi
if ! grep -q '^BOW quantiles p50=3.2847 p90=5.7295 p99=7.9966 max=8.3243 ' /tmp/m-bold.out; then
  echo "SELFTEST_FAILED the quantiles are not the recorded ones"; exit 1
fi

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
