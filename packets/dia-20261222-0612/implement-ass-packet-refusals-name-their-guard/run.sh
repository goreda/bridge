#!/bin/bash
# implement-ass-packet-refusals-name-their-guard: the ASS packet refusal names the guard that refused
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
while IFS="$(printf '\t')" read -r arm expect; do
    [ "$arm" = "arm" ] && continue
    cp files/candidate/EmbeddedCuePacket.swift /tmp/cand.$$.swift
    cp "files/fixture/$arm/EmbeddedCuePacket.swift" files/candidate/EmbeddedCuePacket.swift
    afails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
    red=$(python3 files/check.py | grep "^CHECK $expect FAIL" | wc -l)
    cp /tmp/cand.$$.swift files/candidate/EmbeddedCuePacket.swift
    if [ "$red" -eq 1 ] && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own check only ($expect), 1 of 3"
    else
        echo "REVERSE $arm did not isolate its own check ($expect, red=$red afails=$afails)"
        rc=1
    fi
done < files/arms.tsv
n=$(grep -o 'expect("[a-z0-9-]*"' files/witness/main.swift | sort -u | wc -l)
[ "$n" -eq 6 ] && c1=0 || c1=1
chk keeps-the-witness-names-six-checks $c1 "the witness carries six checks"
echo "RECEIPT implement-ass-packet-refusals-name-their-guard checks=4 fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
