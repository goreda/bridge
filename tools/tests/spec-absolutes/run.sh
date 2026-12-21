#!/bin/sh
# The gate proves itself both ways: a SPEC that says "every" and then shows an exception must be red, and the same
# SPEC with the exception named in the absolute sentence must be green. A gate that only ever goes one way is not a gate.
cd "$(dirname "$0")/../../.." || exit 1
fail=0
out=$(python3 tools/check-spec-absolutes.py tools/tests/spec-absolutes/contradictory 2>&1); rc=$?
printf '%s\n' "$out"
if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q '^SPEC_ABSOLUTE_FAIL'; then
    echo "SELFTEST contradictory RED as expected"
else
    echo "SELFTEST contradictory should be red and is not"; fail=1
fi
out=$(python3 tools/check-spec-absolutes.py tools/tests/spec-absolutes/named 2>&1); rc=$?
printf '%s\n' "$out"
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '^SPEC_ABSOLUTES_OK'; then
    echo "SELFTEST named GREEN as expected"
else
    echo "SELFTEST named should be green and is not"; fail=1
fi
[ "$fail" -eq 0 ] && echo "SPEC_ABSOLUTES_SELFTEST_OK both directions" && exit 0
echo "SPEC_ABSOLUTES_SELFTEST_RED"; exit 1
