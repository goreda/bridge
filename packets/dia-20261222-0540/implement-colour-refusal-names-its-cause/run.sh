#!/bin/bash
# implement-colour-refusal-names-its-cause: a colour refusal names its cause; the shipped read is unchanged
set -uo pipefail
cd "$(dirname "$0")" || exit 1
if [ ! -f files/candidate/ASSParserColour.swift ]; then
  # 2026-12-25: without this the run printed a receipt and exited on a witness check, while the acceptance test could
  # not execute at all - the "runnable thing nobody runs" shape, with the run itself missing.
  echo "REFUSED implement-colour-refusal-names-its-cause CANDIDATE_SOURCE_ABSENT files/candidate/ASSParserColour.swift"
  echo "  2026-12-25: the source this packet tests was deleted by 07174882 (bridge privacy: the last product source"
  echo "  leaves the public bridge, 2,570 files in one commit). The public bridge does not carry product source;"
  echo "  run this packet against the delivery tree, where that source lives. Nothing here was checked."
  exit 2
fi
rc=0
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    cp files/candidate/ASSParserColour.swift /tmp/cand.$$.swift
    cp "files/fixture/$arm/ASSParserColour.swift" files/candidate/ASSParserColour.swift
    afails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
    red=$(python3 files/check.py | grep "^CHECK $expect FAIL" | wc -l)
    cp /tmp/cand.$$.swift files/candidate/ASSParserColour.swift
    if [ "$red" -eq 1 ] && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own check only ($expect), 1 of 3"
    else
        echo "REVERSE $arm did not isolate its own check ($expect, red=$red afails=$afails)"
        rc=1
    fi
done < files/arms.tsv
c1=0; chk keeps-the-witness-names-seven-cases "$(grep -c '^expect(' files/witness/main.swift | grep -q '^7$' && echo 0 || echo 1)" "the witness carries seven cases"
echo "RECEIPT implement-colour-refusal-names-its-cause checks=$((3 + tfails * 0 + 1)) fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
