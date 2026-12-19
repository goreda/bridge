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

# The shipped pairs are the derivation's own output, side column included.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv \
  > /tmp/derive-side.tsv 2> /tmp/derive-side.log
cat /tmp/derive-side.log
if ! cmp -s /tmp/derive-side.tsv record/liberation-sans-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces"; exit 1
fi
if ! grep -q 'total_spans=57 duplicates_total=0$' /tmp/derive-side.log; then
  echo "SELFTEST_FAILED the derivation does not produce 57 distinct sides: $(tail -1 /tmp/derive-side.log)"
  exit 1
fi

# Arm one: strip the side column. The same 57 rows then hold only 55 distinct spans, because the two
# long halves of the counters fall back onto the short arc. That is the defect this card fixes.
cut -f1-6 record/liberation-sans-2.1.5-span-pairs.tsv > /tmp/stripped.tsv
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv /tmp/stripped.tsv > /tmp/m-strip.out
head -2 /tmp/m-strip.out
if ! grep -q '^DUPLICATES pairs=2 unique=55 ' /tmp/m-strip.out; then
  echo "SELFTEST_FAILED the side-less corpus does not show its two lost halves: $(head -2 /tmp/m-strip.out | tail -1)"
  exit 1
fi
echo "SIDE_ARM_OK without the side, two spans become repeats"

# Arm two: the count-based selector, kept so its cost can be shown.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv --legacy-select \
  > /tmp/derive-side-legacy.tsv 2> /tmp/derive-side-legacy.log
cat /tmp/derive-side-legacy.log
if ! grep -q 'total_spans=47 duplicates_total=8$' /tmp/derive-side-legacy.log; then
  echo "SELFTEST_FAILED the legacy selector arm does not reproduce the old repeats"; exit 1
fi
echo "LEGACY_ARM_OK the count-based selector gives 47 spans and 8 repeats"

# The measurement, every figure pinned.
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv | tee /tmp/m-side.out
if ! grep -q '^SPANS total=57 measurable=57 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-side.out; then
  echo "SELFTEST_FAILED the corpus does not measure as recorded"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=0 unique=57 ' /tmp/m-side.out; then
  echo "SELFTEST_FAILED the corpus reports repeats"; exit 1
fi
if ! grep -q '^BOW quantiles p50=3.1048 p90=6.6974 p99=8.3825 max=8.6373 ' /tmp/m-side.out; then
  echo "SELFTEST_FAILED the quantiles are not the recorded ones"; exit 1
fi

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
