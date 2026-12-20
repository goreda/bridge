#!/bin/bash
# gorav-check-manifest: the checker's green arm, its red arm and its missing-file arm, against the
# snapshot the pins were read from. Every assertion reads the output the checker actually printed;
# none of them greps a constant this script wrote itself.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0
checks=0

checks=$((checks+1)); echo "case 1: the manifest the pins were read from is the one on the bridge"
have=$(sha256sum "$SNAP/FILES.tsv" | cut -d' ' -f1)
[ "$have" = "79712b16a9a82ffc47605f3f2289221f756e1e717ef312d96a4bbc4ad886a4ed" ] && echo "OK FILES.tsv sha256 $have" || { echo "MANIFEST_SHA_CHANGED $have"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: every pin sits on the line it names"
before=$fails
a=$(sed -n "1 p" "$SNAP/FILES.tsv"); case "$a" in *"path"*) ;; *) echo "PIN_NOT_ON_LINE p1 snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:1"; fails=$((fails+1));; esac
a=$(sed -n "6 p" "$SNAP/FILES.tsv"); case "$a" in *"Sources/GorAVCore/Boundary.swift"*) ;; *) echo "PIN_NOT_ON_LINE p2 snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:6"; fails=$((fails+1));; esac
[ "$fails" -eq "$before" ] && echo "OK pins on their lines"

checks=$((checks+1)); echo "case 3: green arm"
out=$(python3 files/check-manifest.py "$SNAP" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_OK 149/149 listed, 0 unlisted" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "UNIQUE 149/149 paths" && echo "OK unique line" || { echo "UNIQUE_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "REF 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce rows agreeing 149/149" && echo "OK ref line" || { echo "REF_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one listed file tampered in a copy"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
printf " " >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "sha256 mismatch Sources/GorAVCore/Boundary.swift" && echo "OK red line 1" || { echo "RED_LINE_1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "MANIFEST_FAIL 148/149 listed, 0 unlisted" && echo "OK red line 2" || { echo "RED_LINE_2_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 5: missing-file arm, one listed file removed from a copy"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
rm -f "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 1 ] || { echo "MISSING_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "missing Sources/GorAVCore/Boundary.swift" && echo "OK missing line" || { echo "MISSING_LINE_ABSENT"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "MANIFEST_FAIL 148/149 listed, 0 unlisted" && echo "OK missing count" || { echo "MISSING_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=5"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
