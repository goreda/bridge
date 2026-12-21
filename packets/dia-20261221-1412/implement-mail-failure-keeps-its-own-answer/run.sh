#!/bin/bash
# implement-mail-failure-keeps-its-own-answer: the bytes the card names, one green fixture, one red arm per kind.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
tmp=$(mktemp)
out=$(node files/check.mjs files/slices/sync.js baseline 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm mode expect kind; do
    [ "$arm" = "arm" ] && continue
    node files/check.mjs "files/fixture/$arm/sync.js" "$mode" > "$tmp" 2>&1; arc=$?
    ncheck=$(grep -c '^CHECK ' "$tmp"); nfail=$(grep -c '^CHECK .* FAIL ' "$tmp")
    if [ "$expect" = "-" ]; then
        if [ "$arc" -eq 0 ]; then echo "FIXTURE $arm GREEN as expected ($ncheck checks)"; else echo "FIXTURE $arm should be green and is not"; cat "$tmp"; rc=1; fi
    else
        # the row names the exact set of checks this arm breaks; the arm passes only when the failing set is that set
        want=$(printf '%s' "$expect" | tr ',' '\n' | sort)
        got=$(grep '^CHECK .* FAIL ' "$tmp" | sed 's/^CHECK \([^ ]*\) FAIL .*/\1/' | sort)
        nwant=$(printf '%s\n' "$want" | grep -c .)
        if [ "$nfail" -eq "$nwant" ] && [ "$want" = "$got" ]; then
            echo "REVERSE $arm [$kind arm] RED on exactly its named checks ($(printf '%s' "$expect" | tr ',' ' ')), the other $(( ncheck - nwant )) pass"
        else
            echo "REVERSE $arm [$kind arm] is not isolated: failing set differs from the row's set ($expect)"
            grep '^CHECK .* FAIL ' "$tmp"; rc=1
        fi
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-mail-failure-keeps-its-own-answer checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
