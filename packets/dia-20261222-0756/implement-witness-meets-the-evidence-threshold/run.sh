#!/bin/bash
# implement-witness-meets-the-evidence-threshold: the five synthetic transcripts are the acceptance; no product source and no diff are needed
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
python3 files/check.py files/fixture/witness-correct.txt > /tmp/implement-witness-meets-the-evidence-threshold.correct 2>&1
c=$?
npass=$(grep -c '^CHECK .* PASS' /tmp/implement-witness-meets-the-evidence-threshold.correct || true)
chk $c keeps-the-correct-transcript-is-green "rc=$c pass=$npass"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/witness-$arm.txt" > /tmp/implement-witness-meets-the-evidence-threshold.$arm 2>&1
    got=$(grep '^CHECK .* FAIL ' /tmp/implement-witness-meets-the-evidence-threshold.$arm | awk '{print $2}' | tr '\n' ' ')
    n=$(grep -c '^CHECK .* FAIL ' /tmp/implement-witness-meets-the-evidence-threshold.$arm || true)
    if [ "$n" -eq 1 ] && [ "$got" = "$expect " ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$got"
done < files/arms.tsv
echo "RECEIPT implement-witness-meets-the-evidence-threshold checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
