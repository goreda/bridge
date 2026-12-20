#!/bin/bash
# reserve-link-delivery-indeterminate: a throwing deliver becomes a named refusal that the routes do write down
set -uo pipefail
cd "$(dirname "$0")" || exit 1
out=$(python3 files/check.py files/slices 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
for arm in arm1 arm2; do
    aout=$(python3 files/check.py "files/fixture/$arm" 2>&1); arc=$?
    afails=$(printf '%s\n' "$aout" | grep -c '^CHECK .* FAIL ')
    if [ "$arc" -ne 0 ] && [ "$afails" -ge 1 ]; then
        echo "REVERSE $arm RED as expected afails=$afails"
    else
        echo "REVERSE $arm GREEN when it should be red - the arm does not discriminate"
        rc=1
    fi
done
echo "RECEIPT reserve-link-delivery-indeterminate checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
