#!/usr/bin/env bash
# Measures the acceptance test under review in both directions: it is green as
# written, and it stays green (or goes red) with the defect injected. The line that
# matters is the second one; a test that stays green with the defect present cannot
# tell the defect from a correct run, and that is the card's question.
set -u
cd "$(dirname "$0")"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
fail=0
python3 files/case.py > "$work/aswritten.out" 2>&1; rc_a=$?
python3 files/case.py publish_on=seek > "$work/mutant.out" 2>&1; rc_m=$?
echo "MEASURED as_written rc=$rc_a $(tail -1 "$work/aswritten.out")"
echo "MEASURED mutantpublish_on rc=$rc_m $(tail -1 "$work/mutant.out")"
[ "$rc_a" -eq 0 ] || { echo "FAIL the test is not green as written, so the card's premise is wrong"; fail=$((fail+1)); }
echo "MEASURED mutant_caught $([ "$rc_m" -ne 0 ] && echo yes || echo no)"
python3 files/check.py --ids > "$work/ids.txt" || { echo "RECEIPT ids_failed"; exit 1; }
echo "PASS ids-count $(wc -l < "$work/ids.txt")"
echo "RECEIPT card=review-the-chapter-publish-test checks=2 fail=$fail"
[ "$fail" -eq 0 ] || exit 1
