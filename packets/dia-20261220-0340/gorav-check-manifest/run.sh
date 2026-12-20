#!/bin/bash
# gorav-check-manifest: the checker's green arm, its red arm and its missing-file arm, against the
# snapshot the pins were read from. Every assertion reads the output the checker actually printed;
# every case prints the lines it captured and the exit status it observed, so the receipt carries
# the evidence and not only the verdict.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
REF_EXPECT="4b651d8d8ff6ae24b576a7ca4522f1fafb867bce"
fails=0
checks=0

show() {  # print a captured output and its exit status, so the receipt carries both
  printf '%s\n' "$1" | sed 's/^/  out| /'
  echo "  exit=$2"
}

checks=$((checks+1)); echo "case 1: the manifest the pins were read from is the one on the bridge"
have=$(sha256sum "$SNAP/FILES.tsv" | cut -d' ' -f1)
echo "  have=$have"
[ "$have" = "79712b16a9a82ffc47605f3f2289221f756e1e717ef312d96a4bbc4ad886a4ed" ] && echo "OK FILES.tsv sha256 $have" || { echo "MANIFEST_SHA_CHANGED $have"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: every pin sits on the line it names, matched on the whole first field"
before=$fails
for spec in "p1 1 path" "p2 6 Sources/GorAVCore/Boundary.swift"; do
  set -- $spec
  pin=$1; line=$2; want=$3
  got=$(sed -n "${line} p" "$SNAP/FILES.tsv" | cut -f1)
  echo "  $pin field1=[$got] want=[$want]"
  [ "$got" = "$want" ] || { echo "PIN_NOT_ON_LINE $pin snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:$line"; fails=$((fails+1)); }
done
[ "$fails" -eq "$before" ] && echo "OK pins on their lines"

checks=$((checks+1)); echo "case 3: green arm"
out=$(python3 files/check-manifest.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_OK 149/149 listed, 0 unlisted" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "UNIQUE 149/149 paths" && echo "OK unique line" || { echo "UNIQUE_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "REF $REF_EXPECT rows agreeing 149/149" && echo "OK ref line" || { echo "REF_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one listed file tampered in a copy"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
printf " " >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "sha256 mismatch Sources/GorAVCore/Boundary.swift" && echo "OK red line 1" || { echo "RED_LINE_1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_FAIL 148/149 listed, 0 unlisted" && echo "OK red line 2" || { echo "RED_LINE_2_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 5: missing-file arm, one listed file removed from a copy"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
rm -f "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "MISSING_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "missing Sources/GorAVCore/Boundary.swift" && echo "OK missing line" || { echo "MISSING_LINE_ABSENT"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_FAIL 148/149 listed, 0 unlisted" && echo "OK missing count" || { echo "MISSING_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 6: no capture ref means the checker itself fails"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
rm -f "$ARM/MAIN-SHA.txt"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "NO_REF_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ref unmeasured: MAIN-SHA.txt names no capture ref" && echo "OK no-ref line" || { echo "NO_REF_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_FAIL 149/149 listed, 0 unlisted" && echo "OK no-ref count" || { echo "NO_REF_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 7: a malformed capture ref fails as malformed, not as absent"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
sed -i 's/^gorav main at capture: .*/gorav main at capture: 4b651d8dZZZZ/' "$ARM/MAIN-SHA.txt"
out=$(python3 files/check-manifest.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "MALFORMED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ref malformed 4b651d8dZZZZ" && echo "OK malformed line" || { echo "MALFORMED_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "MANIFEST_FAIL 149/149 listed, 0 unlisted" && echo "OK malformed count" || { echo "MALFORMED_COUNT_WRONG"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ref unmeasured: MAIN-SHA.txt names no capture ref" && { echo "MALFORMED_READ_AS_ABSENT"; fails=$((fails+1)); } || echo "OK not read as absent"
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
