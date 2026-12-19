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

# The shipped pairs are the derivation's own output on the shipped contour.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv \
  > /tmp/derive-audit.tsv 2> /tmp/derive-audit.log
cat /tmp/derive-audit.log
if ! cmp -s /tmp/derive-audit.tsv record/liberation-sans-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped pairs are not what the rule produces"; exit 1
fi
if ! grep -q 'total_spans=59 duplicates_total=0 spans_over_cap=0$' /tmp/derive-audit.log; then
  echo "SELFTEST_FAILED the shipped contour does not audit clean: $(tail -1 /tmp/derive-audit.log)"; exit 1
fi
echo "AUDIT_OK shipped contour -> 59 spans, no repeats, no span over its own cap"

# The same audit at three caps. The reported max_arc is the length of the arc the span names, so a
# span over the cap would show here instead of being hidden behind the shorter way round.
for cap in 16 32 64; do
  python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv --caps $cap 1.45 \
    > /tmp/cap-$cap.tsv 2> /tmp/cap-$cap.log
  grep '^DERIVE caps' /tmp/cap-$cap.log
  if ! cmp -s /tmp/cap-$cap.tsv record/cap-$cap-span-pairs.tsv; then
    echo "SELFTEST_FAILED the shipped cap-$cap pairs are not what the rule produces at that cap"; exit 1
  fi
  if ! grep -q 'spans_over_cap=0$' /tmp/cap-$cap.log; then
    echo "SELFTEST_FAILED cap $cap has a span over its own cap: $(grep '^DERIVE caps' /tmp/cap-$cap.log)"; exit 1
  fi
done
echo "CAPS_AUDIT_OK 16/32/64 -> 98/59/53 spans, none over its cap"

# Arm one: the contour this card replaces. Its two `e` contours end in an unsampled closing segment,
# which no cap can cut, so the audit must name them instead of hiding them.
python3 deviation.py --derive record/superseded-unsampled-contours.tsv --caps 16 1.45 \
  > /tmp/cap-sup.tsv 2> /tmp/cap-sup.log
grep '^DERIVE caps' /tmp/cap-sup.log
if ! grep -q 'spans_over_cap=2$' /tmp/cap-sup.log; then
  echo "SELFTEST_FAILED the superseded contour does not show its two over-cap spans: $(grep '^DERIVE caps' /tmp/cap-sup.log)"; exit 1
fi
echo "SUPERSEDED_ARM_OK the old contour shows 2 spans over a 16-unit cap"

# The measurement, every figure pinned.
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv | tee /tmp/m-audit.out
if ! grep -q '^SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/m-audit.out; then
  echo "SELFTEST_FAILED the corpus does not measure as recorded"; exit 1
fi
if ! grep -q '^DUPLICATES pairs=0 unique=59 ' /tmp/m-audit.out; then
  echo "SELFTEST_FAILED the corpus reports repeats"; exit 1
fi
if ! grep -q '^BOW quantiles p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824 ' /tmp/m-audit.out; then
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
