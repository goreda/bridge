#!/usr/bin/env bash
# Measures the checker in both directions before any answer exists: a structurally complete answer must
# pass, an empty one must fail. The citation in the complete fixture is line 1 of the first file the card
# declares and proves nothing about the code; this run proves the checker, not the answer.
set -u
cd "$(dirname "$0")"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 files/check.py --ids > "$work/ids.txt" || { echo "RECEIPT ids_failed"; exit 1; }
first="$(python3 files/check.py --declared | cut -f1 | sort | head -1)"
: > "$work/complete.txt"
while IFS= read -r id; do
  printf 'CLAIM %s verdict=settled evidence=%s:1\n' "$id" "$first" >> "$work/complete.txt"
done < "$work/ids.txt"
: > "$work/empty.txt"
python3 files/check.py "$work/complete.txt" > "$work/complete.out"; rc_complete=$?
python3 files/check.py "$work/empty.txt" > "$work/empty.out"; rc_empty=$?
fail=0
if [ "$rc_complete" -eq 0 ]; then echo "PASS complete-answer-passes rc=0"; else echo "FAIL complete-answer-passes rc=$rc_complete"; fail=$((fail+1)); fi
if [ "$rc_empty" -ne 0 ]; then echo "PASS empty-answer-fails rc=$rc_empty"; else echo "FAIL empty-answer-fails rc=$rc_empty"; fail=$((fail+1)); fi
echo "PASS ids-count $(wc -l < "$work/ids.txt")"
echo "RECEIPT card=review-what-a-status-line-must-carry checks=3 fail=$fail"
[ "$fail" -eq 0 ] || exit 1
