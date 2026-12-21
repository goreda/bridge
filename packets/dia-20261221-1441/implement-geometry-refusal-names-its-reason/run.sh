#!/bin/bash
# implement-geometry-refusal-names-its-reason: text arms only. The desk runs Linux and Metal does not build here, so
# nothing below executes the renderer; the checks read the two files this card names, and the lab's own run is the
# witness for behaviour.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(node files/check.mjs files/slices/MetalRenderer.swift files/slices/StagePass.swift baseline 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm mode expect kind; do
    [ "$arm" = "arm" ] && continue
    node files/check.mjs "files/fixture/$arm/MetalRenderer.swift" files/slices/StagePass.swift "$mode" > "$tmp" 2>&1; arc=$?
    ncheck=$(grep -c '^CHECK ' "$tmp"); nfail=$(grep -c '^CHECK .* FAIL ' "$tmp")
    if [ "$expect" = "-" ]; then
        if [ "$arc" -eq 0 ]; then echo "FIXTURE $arm GREEN as expected ($ncheck checks)"; else echo "FIXTURE $arm should be green and is not"; cat "$tmp"; rc=1; fi
    else
        want=$(printf '%s' "$expect" | tr ',' '\n' | sort)
        got=$(grep '^CHECK .* FAIL ' "$tmp" | sed 's/^CHECK \([^ ]*\) FAIL .*/\1/' | sort)
        nwant=$(printf '%s\n' "$want" | grep -c .)
        if [ "$nfail" -eq "$nwant" ] && [ "$want" = "$got" ]; then
            echo "REVERSE $arm [$kind arm] RED on exactly its named checks ($(printf '%s' "$expect" | tr ',' ' ')), the other $(( ncheck - nwant )) pass"
        else
            echo "REVERSE $arm [$arm] is not isolated: failing set differs from the row's set ($expect)"
            grep '^CHECK .* FAIL ' "$tmp"; rc=1
        fi
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-geometry-refusal-names-its-reason checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
