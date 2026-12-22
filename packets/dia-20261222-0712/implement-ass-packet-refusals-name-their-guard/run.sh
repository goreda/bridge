#!/bin/bash
# implement-ass-packet-refusals-name-their-guard: the packet carries the patch, the witness and the manifest only
set -uo pipefail
cd "$(dirname "$0")" || exit 1
rc=0
fails=0
chk() { if [ "$2" -eq 0 ]; then echo "PASS $1 $3"; else echo "FAIL $1 $3"; fails=$((fails+1)); fi; }
python3 files/check.py | sed 's/^/TEXT /'
tfails=$(python3 files/check.py | grep -c '^CHECK .* FAIL ')
[ "$tfails" -eq 0 ] || fails=$((fails+tfails))
for a in arm1 arm2 arm3; do
    grep -q '^--- a/Sources/GorAVSubtitles/EmbeddedCuePacket.swift' "files/$a.patch" || { echo "FAIL $a patch shape"; fails=$((fails+1)); }
done
n=$(grep -o 'expect("[a-z0-9-]*"' files/witness/main.swift | sort -u | wc -l)
[ "$n" -eq 6 ] && c1=0 || c1=1
chk keeps-the-witness-names-6-checks $c1 "the witness carries 6 checks"
grep -q '^+++ b/Sources/GorAVSubtitles/EmbeddedCuePacket.swift' files/card.patch && c2=0 || c2=1
chk keeps-the-card-patch-touches-the-one-file $c2 "the card patch is one file"
echo "RECEIPT implement-ass-packet-refusals-name-their-guard checks=$((tfails + 2)) fail=$fails"
[ "$fails" -eq 0 ] && exit 0
exit 1
