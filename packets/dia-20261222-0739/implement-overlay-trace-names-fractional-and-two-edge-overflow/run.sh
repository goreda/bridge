#!/bin/bash
# implement-overlay-trace-names-fractional-and-two-edge-overflow: the seven synthetic lines are the acceptance; no diff and no product source are needed
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "PASS $2 $3"; else echo "FAIL $2 $3"; fails=$((fails+1)); fi; }
python3 files/check.py files/fixture/expected.txt > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.correct 2>&1
c=$?
npass=$(grep -c '^CHECK .* PASS' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.correct || true)
chk $c keeps-the-correct-lines-are-green "rc=$c pass=$npass"
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    python3 files/check.py "files/fixture/expected-$arm.txt" > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm 2>&1
    got=$(grep '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm | awk '{print $2}' | tr '\n' ' ')
    n=$(grep -c '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.$arm || true)
    if [ "$n" -eq 1 ] && [ "$got" = "$expect " ]; then r=0; else r=1; fi
    chk $r "reverse-$arm-red-on-its-own-check-only" "expected=$expect got=$got"
done < files/arms.tsv
python3 files/check.py files/fixture/expected-empty.txt > /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty 2>&1
ec=$?
nred=$(grep -c '^CHECK .* FAIL ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty || true)
ntot=$(grep -c '^CHECK ' /tmp/implement-overlay-trace-names-fractional-and-two-edge-overflow.empty || true)
if [ "$ec" -ne 0 ] && [ "$nred" -eq "$ntot" ] && [ "$ntot" -gt 0 ]; then r=0; else r=1; fi
chk $r "keeps-an-empty-transcript-is-red-on-every-check" "rc=$ec red=$nred of $ntot"
echo "RECEIPT implement-overlay-trace-names-fractional-and-two-edge-overflow checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
