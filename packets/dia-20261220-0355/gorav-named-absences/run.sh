#!/bin/bash
# gorav-named-absences: the identifiers MAIN-SHA.txt declares absent are still absent.
# Revision 2: the scope is proven before the absence is claimed, the list is checked as a list, the search is
# labelled literal text, and the fixture copy's own success is asserted before its result is believed.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: the scope exists before any absence is claimed"
out=$(python3 files/check-named-absences.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "SCOPE_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE ref [0-9a-f]\{40\}$" && echo "OK ref line" || { echo "REF_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE inventory [0-9]\+ .swift files under Sources, all readable$" && echo "OK inventory line" || { echo "INVENTORY_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE FILES.tsv agrees with the disk on all [0-9]\+ Sources paths$" && echo "OK agreement line" || { echo "AGREEMENT_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the list is complete, non-empty, unique and reasoned"
printf '%s\n' "$out" | grep -q "^LIST 2 identifiers, no repeats, each with a reason$" && echo "OK list line" || { echo "LIST_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: green, both named identifiers are absent, and the search says what it is"
printf '%s\n' "$out" | grep -qx "ABSENT_OK 2/2" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE literal text search over Sources/\*\*/\*.swift; this is not declaration analysis$" && echo "OK literal scope line" || { echo "LITERAL_SCOPE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red, one identifier introduced in a copy whose setup is itself checked"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
want=$(find "$SNAP" -name '*.swift' | wc -l); got=$(find "$ARM" -name '*.swift' | wc -l)
[ "$want" -eq "$got" ] && [ "$want" -gt 0 ] && echo "OK fixture copy holds $got .swift files" || { echo "FIXTURE_SETUP_WRONG $got != $want"; fails=$((fails+1)); }
printf '\npublic func commitFrameOutcome() -> Bool { true }\n' >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-named-absences.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "present commitFrameOutcome in Sources/GorAVCore/Boundary.swift" && echo "OK present line" || { echo "PRESENT_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "ABSENT_FAIL 1/2" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 5: the receipt says what it does not measure"
printf '%s\n' "$out" | grep -q "^WRAPPER unmeasured: the snapshot wrapper itself was not run here" && echo "OK wrapper line" || { echo "WRAPPER_LINE_MISSING"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
