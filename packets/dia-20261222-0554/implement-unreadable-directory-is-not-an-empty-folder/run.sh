#!/bin/bash
# implement-unreadable-directory-is-not-an-empty-folder: an unreadable folder names itself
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
    cp files/candidate/SubtitleAutoLoadDiscovery.swift /tmp/cand.$$.swift
    cp "files/fixture/$arm/SubtitleAutoLoadDiscovery.swift" files/candidate/SubtitleAutoLoadDiscovery.swift
    afails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
    red=$(python3 files/check.py | grep "^CHECK $expect FAIL" | wc -l)
    cp /tmp/cand.$$.swift files/candidate/SubtitleAutoLoadDiscovery.swift
    if [ "$red" -eq 1 ] && [ "$afails" -eq 1 ]; then
        echo "REVERSE $arm RED on its own check only ($expect), 1 of 3"
    else
        echo "REVERSE $arm did not isolate its own check ($expect, red=$red afails=$afails)"
        rc=1
    fi
done < files/arms.tsv
n=$(grep -o 'expect("[a-z-]*"' files/witness/main.swift | sort -u | wc -l)
[ "$n" -eq 7 ] && c1=0 || c1=1
chk keeps-the-witness-names-seven-checks $c1 "the witness carries seven checks"
echo "RECEIPT implement-unreadable-directory-is-not-an-empty-folder checks=$((3 + 1)) fail=$fails"
[ "$rc" -eq 0 ] && [ "$fails" -eq 0 ] && exit 0
exit 1
