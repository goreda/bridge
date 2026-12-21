#!/bin/bash
# implement-node-source-refusal-witness: the product's own refusals, witnessed; the lab's compile path is files/control.sh
set -uo pipefail
cd "$(dirname "$0")" || exit 1
bash -n files/control.sh || { echo "CONTROL files/control.sh does not parse"; exit 1; }
echo "CONTROL files/control.sh parses; the lab runs it against the product root"
tmp=$(mktemp)
out=$(python3 files/check.py files/slices 2>&1); rc=$?
printf '%s\n' "$out"
checks=$(printf '%s\n' "$out" | grep -c '^CHECK ')
fails=$(printf '%s\n' "$out" | grep -c '^CHECK .* FAIL ')
[ "$rc" -ne 0 ] && echo "MAIN arm failed rc=$rc"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/$arm" > "$tmp" 2>&1; arc=$?
    if grep -q "^CHECK $expect FAIL " "$tmp"; then
        echo "REVERSE $arm RED on its own diagnosis ($expect)"
    else
        echo "REVERSE $arm did not show its own diagnosis ($expect) - any other failure is not this arm's evidence"
        rc=1
    fi
done < files/arms.tsv
rm -f "$tmp"
echo "RECEIPT implement-node-source-refusal-witness checks=$checks fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
