#!/bin/bash
# implement-ass-packet-refusals-name-their-guard: the four synthetic captures are the acceptance; no product source and no diff are needed
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
python3 files/check.py files/fixtures/correct.txt > /tmp/implement-ass-packet-refusals-name-their-guard.correct 2>&1
c=$?
nfail=$(grep -c '^CHECK .* FAIL ' /tmp/implement-ass-packet-refusals-name-their-guard.correct || true)
npass=$(grep -c '^CHECK .* PASS' /tmp/implement-ass-packet-refusals-name-their-guard.correct || true)
chk $c keeps-the-correct-capture-is-green "rc=$c pass=$npass fail=$nfail"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixtures/$arm.txt" > /tmp/implement-ass-packet-refusals-name-their-guard.$arm 2>&1
    got=$(grep '^CHECK .* FAIL ' /tmp/implement-ass-packet-refusals-name-their-guard.$arm | awk '{print $2}' | tr '\n' ' ')
    n=$(grep -c '^CHECK .* FAIL ' /tmp/implement-ass-packet-refusals-name-their-guard.$arm || true)
    if [ "$n" -eq 1 ] && [ "$got" = "$expect " ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$got"
done < files/arms.tsv
echo "RECEIPT implement-ass-packet-refusals-name-their-guard checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
