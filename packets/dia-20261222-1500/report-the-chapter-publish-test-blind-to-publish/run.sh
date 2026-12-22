#!/usr/bin/env bash
# Measures three things: the reviewed test is green as written, it is still green
# with the card's mutation injected (that is the finding), and files/verify.py
# reports both a blind candidate and a red candidate correctly, so the gate the
# lab is measured by is known to work in both directions. The candidate test
# itself is run by files/check.py, twice.
set -u
export PYTHONDONTWRITEBYTECODE=1
cd "$(dirname "$0")"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
MUTATION="publish-on-seek"
fail=0

python3 files/weak.py > "$work/weak_shipped.out" 2>&1; rc_w=$?
echo "MEASURED weak_as_written rc=$rc_w $(tail -1 "$work/weak_shipped.out")"

CASE_MUTANT="$MUTATION" python3 files/weak.py > "$work/weak_mutant.out" 2>&1; rc_m=$?
echo "MEASURED weak_under_mutation rc=$rc_m $(tail -1 "$work/weak_mutant.out")"
caught=$([ "$rc_m" -ne 0 ] && echo yes || echo no)
echo "MEASURED weak_catches_mutation $caught"

[ "$rc_w" -eq 0 ] || { echo "FAIL the reviewed test is not green as written, so the card's premise is wrong"; fail=$((fail+1)); }
[ "$caught" = "no" ] || { echo "FAIL the reviewed test already catches the mutation, so the card is stale"; fail=$((fail+1)); }

python3 files/case.py --dump > "$work/shipped.txt" 2>&1
CASE_MUTANT="$MUTATION" python3 files/case.py --dump > "$work/mutant.txt" 2>&1
differing=$(diff "$work/shipped.txt" "$work/mutant.txt" | grep -c '^<')
echo "MEASURED rows_differing_under_mutation $differing"
[ "$differing" -gt 0 ] || { echo "FAIL the mutation changes nothing observable, so the card cannot be answered"; fail=$((fail+1)); }

python3 files/check.py files/weak.py > "$work/verify_weak.out" 2>&1
echo "MEASURED verify_blind $(grep -o 'mutant_caught=[a-z]*' "$work/verify_weak.out" | head -1)"
grep -q 'mutant_caught=no' "$work/verify_weak.out" || { echo "FAIL check.py does not report the blind candidate as blind"; fail=$((fail+1)); }

python3 files/check.py files/probe_fail.py > "$work/verify_probe.out" 2>&1
echo "MEASURED verify_red $(grep -o 'mutant_caught=[a-z]*' "$work/verify_probe.out" | head -1)"
grep -q 'mutant_caught=yes' "$work/verify_probe.out" || { echo "FAIL check.py cannot report a red candidate as caught"; fail=$((fail+1)); }

echo "RECEIPT card=report-the-chapter-publish-test-blind-to-publish checks=3 fail=$fail"
[ "$fail" -eq 0 ] || exit 1
