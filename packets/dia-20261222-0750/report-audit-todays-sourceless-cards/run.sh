#!/bin/bash
# report-audit-todays-sourceless-cards: the lab audits the four sourceless cards and says which may go to a lab
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
out=$(python3 files/check.py); orc=$?
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^bad-arm FAIL (a)' && c1=0 || c1=1
chk adds-an-arm-that-does-not-turn-its-check-red-is-caught $c1 "the bad-arm card is caught on (a)"
printf '%s\n' "$out" | grep -q '^claim-mismatch FAIL (b)' && c2=0 || c2=1
chk adds-a-check-that-asserts-another-claim-is-caught $c2 "the claim-mismatch card is caught on (b)"
printf '%s\n' "$out" | grep -q '^tautology FAIL (c)' && c3=0 || c3=1
chk keeps-a-tautological-check-is-caught $c3 "the tautology card is caught on (c)"
printf '%s\n' "$out" | grep -q '^honest PASS' && c4=0 || c4=1
chk keeps-an-honest-card-passes $c4 "the honest card passes"
[ "$orc" -eq 0 ] || fails=$((fails+1))
n=$(($(wc -l < files/cards.tsv) - 1))
[ "$n" -eq 4 ] && c5=0 || c5=1
chk keeps-the-card-list-names-four-cards $c5 "four cards in files/cards.tsv"
echo "RECEIPT report-audit-todays-sourceless-cards checks=5 fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
