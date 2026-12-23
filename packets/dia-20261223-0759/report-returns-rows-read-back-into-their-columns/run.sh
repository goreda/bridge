#!/bin/bash
# report-returns-rows-read-back-into-their-columns: the lab reads 45 mangled return rows and says what each one says
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
out=$(python3 files/check.py); orc=$?
printf '%s\n' "$out"
for pair in "widened:widened" "short:short" "legacy:legacy" "honest:ok" "no-date:short"; do
  name=${pair%%:*}; want=${pair##*:}
  printf '%s\n' "$out" | grep -q "^$name PASS $want$" && c=0 || c=1
  chk "classifies-$name" $c "$name lands in $want"
done
[ "$orc" -eq 0 ] || fails=$((fails+1))
n=$(($(wc -l < files/rows.tsv) - 1))
[ "$n" -eq 45 ] && c5=0 || c5=1
chk "keeps-the-row-list-names-forty-five" $c5 "45 rows in files/rows.tsv"
echo "RECEIPT report-returns-rows-read-back-into-their-columns checks=6 fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
