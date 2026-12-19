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

# The chain this card asks for: spans derived from a contour, then measured.
python3 deviation.py --derive fixtures/square-contour.tsv > /tmp/derive-square.tsv 2> /tmp/derive-square.log
if ! grep -q '^DERIVE total_spans=16$' /tmp/derive-square.log; then
  echo "SELFTEST_FAILED the square derivation did not produce eight spans per copy: $(tail -1 /tmp/derive-square.log)"
  exit 1
fi
if ! python3 deviation.py fixtures/square-contour.tsv /tmp/derive-square.tsv | grep '^BOW quantiles' | grep -q 'max=0.0000'; then
  echo "SELFTEST_FAILED the square's own derived spans do not measure zero"
  exit 1
fi
echo "DERIVE_OK square -> 4 corners, 8 spans a copy, every bow zero"

# The shipped record, measured by the shipped tool. The counts are pinned to the record's own
# numbers: a corpus that shrinks silently would otherwise still pass a "greater than zero" gate.
python3 deviation.py record/liberation-sans-2.1.5-contours.tsv record/liberation-sans-2.1.5-span-pairs.tsv | tee /tmp/record.out
if ! grep -q '^SPANS total=55 measurable=55 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0$' /tmp/record.out; then
  echo "SELFTEST_FAILED the shipped record does not measure as recorded: $(head -1 /tmp/record.out)"
  exit 1
fi

# The shipped pairs are the derivation's own output on the shipped contour: derive again and compare.
python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv > /tmp/derive-record.tsv 2> /tmp/derive-record.log
cat /tmp/derive-record.log
if ! cmp -s /tmp/derive-record.tsv record/liberation-sans-2.1.5-span-pairs.tsv; then
  echo "SELFTEST_FAILED the shipped span pairs are not what the derivation rule produces on the shipped contour"
  exit 1
fi
echo "DERIVE_OK record -> the shipped pairs are the rule's own output"

# The mutation replaces the arc with the chord that stands in for it, which is the defect this
# card exists to expose. It is judged here, through this script, not by the bare command's exit
# code: the run must print its own line, and that line is what is checked.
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
