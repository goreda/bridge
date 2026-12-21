#!/bin/bash
# implement-termination-reason-snapshots-its-exit-decision: one exit decision carries the reason and the counts
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(python3 files/check.py files/candidate 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm (candidate) failed rc=$rc"
python3 files/check.py files/slices > "$tmp" 2>&1; brc=$?
bcount=$(grep -c '^CHECK .* FAIL ' "$tmp")
echo "BASELINE slices RED on $bcount of $checks checks (rc=$brc)"
[ "$bcount" -eq "$checks" ] || { echo "BASELINE did not fail every check this card adds - the gap it names is not the gap it measures"; rc=1; }
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/$arm" > "$tmp" 2>&1; arc=$?
    afails=$(grep -c '^CHECK .* FAIL ' "$tmp")
    if grep -q "^CHECK $expect FAIL " "$tmp" && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own diagnosis only ($expect), $afails of $checks"
    else
        echo "REVERSE $arm did not isolate its own diagnosis ($expect, $afails of $checks failed)"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-termination-reason-snapshots-its-exit-decision checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
