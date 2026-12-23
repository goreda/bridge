#!/bin/bash
# the acceptance measures each of the four path fixtures green, then each arm red on its own check alone
set -uo pipefail
cd "$(dirname "$0")" || exit 1
CARD=$(basename "$(pwd)")
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "${2:-1}" = "0" ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
work=$(mktemp -d "${TMPDIR:-/tmp}/card.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT

for f in log-tests log-early1 log-early2 log-early3; do
  out=$(python3 files/check.py "files/fixtures/$f.txt" --markers files/markers.sample.txt); rc=$?
  printf '%s\n' "$out" | sed "s/^/[$f] /"
  if [ "$rc" -eq 0 ]; then c=0; else c=1; fi
  chk "path-$f-passes" $c "$f passes: a marker from the supplied list or suites, and one totals line"
done

while IFS=$'\t' read -r arm breaks mutation; do
  [ "$arm" = "arm" ] && continue
  python3 files/mutate.py "$mutation" > "$work/$arm.txt"
  a=$(python3 files/check.py "$work/$arm.txt" --markers files/markers.sample.txt)
  if printf '%s\n' "$a" | grep -q "^$breaks FAIL"; then own=0; else own=1; fi
  chk "arm-$arm-red-on-$breaks" $own "$arm turns $breaks red"
  others=$(printf '%s\n' "$a" | grep ' FAIL ' | grep -v "^$breaks FAIL" | wc -l | tr -d ' ')
  if [ "${others:-1}" = "0" ]; then oth=0; else oth=1; fi
  chk "arm-$arm-only-$breaks" $oth "$arm leaves the other checks green"
done < files/arms.tsv

echo "RECEIPT $CARD wrapper_checks=$checks fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
