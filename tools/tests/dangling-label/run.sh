#!/bin/bash
# The check is proven both ways: a dangling label is red, a real one is green. A check that can only go one way is not a check.
set -uo pipefail
cd "$(dirname "$0")/../../.." || exit 1
d=tools/tests/dangling-label
out=$(python3 tools/check-dangling-landing-label.py --dispatch "$d/dangling.tsv"); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 1 ] || { echo "SELFTEST_FAIL the dangling fixture did not go red"; exit 1; }
out2=$(python3 tools/check-dangling-landing-label.py --dispatch "$d/real.tsv"); rc2=$?
printf '%s\n' "$out2"
[ "$rc2" -eq 0 ] || { echo "SELFTEST_FAIL the real fixture did not go green"; exit 1; }
echo "DANGLING_LABEL_SELFTEST_OK red-on-dangling green-on-real"
