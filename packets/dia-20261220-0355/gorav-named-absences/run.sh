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
printf '%s\n' "$out" | grep -q "^SCOPE ref [0-9a-f]\{40\}, named in MAIN-SHA.txt and equal to the card's expected revision$" && echo "OK ref line" || { echo "REF_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE inventory [0-9]\+ files under Sources, all readable, equal to FILES.tsv as a path set$" && echo "OK inventory line" || { echo "INVENTORY_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE literal text search over Sources/\*\*/\*.swift; this is not declaration analysis$" && echo "OK literal scope line" || { echo "LITERAL_SCOPE_LINE_MISSING"; fails=$((fails+1)); }

# the three scope arms: each one breaks a different part of the scope and must be refused by name
S1=$(mktemp -d); cp -r "$SNAP/." "$S1/"
# both named fields moved to another full sha: the fields agree with each other, so only the expected-revision binding can catch it
sed -i 's/^gorav main at capture: .*/gorav main at capture: 1111111111111111111111111111111111111111/' "$S1/MAIN-SHA.txt"
sed -i 's/^ref check: \(.*\) -> .*/ref check: \1 -> 1111111111111111111111111111111111111111/' "$S1/MAIN-SHA.txt"
out1=$(python3 files/check-named-absences.py "$S1" 2>&1); rc1=$?
[ "$rc1" -eq 2 ] || { echo "REF_ARM_EXIT_$rc1"; fails=$((fails+1)); }
printf '%s\n' "$out1" | grep -q "^SCOPE FAIL: this card's absence is claimed at 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce, the snapshot names 1111111111111111111111111111111111111111$" && echo "OK a snapshot at another revision is refused by name" || { echo "REF_ARM_SILENT: a snapshot naming another revision passed"; fails=$((fails+1)); }
rm -rf "$S1"

S1B=$(mktemp -d); cp -r "$SNAP/." "$S1B/"
sed -i 's/^gorav main at capture: .*/gorav main at capture: 1111111111111111111111111111111111111111/' "$S1B/MAIN-SHA.txt"
out1b=$(python3 files/check-named-absences.py "$S1B" 2>&1); rc1b=$?
[ "$rc1b" -eq 2 ] || { echo "REFDISAGREE_ARM_EXIT_$rc1b"; fails=$((fails+1)); }
printf '%s\n' "$out1b" | grep -q "^SCOPE FAIL: MAIN-SHA.txt's two ref fields disagree" && echo "OK two ref fields that disagree are refused" || { echo "REFDISAGREE_ARM_SILENT: disagreeing ref fields passed"; fails=$((fails+1)); }
rm -rf "$S1B"

S2=$(mktemp -d); cp -r "$SNAP/." "$S2/"; rm -f "$S2/FILES.tsv"
out2=$(python3 files/check-named-absences.py "$S2" 2>&1); rc2=$?
[ "$rc2" -eq 2 ] || { echo "NOFILES_ARM_EXIT_$rc2"; fails=$((fails+1)); }
printf '%s\n' "$out2" | grep -q "^SCOPE FAIL: FILES.tsv is missing" && echo "OK a missing inventory fails the scope" || { echo "NOFILES_ARM_SILENT: an absent FILES.tsv still produced a verdict"; fails=$((fails+1)); }
rm -rf "$S2"

S3=$(mktemp -d); cp -r "$SNAP/." "$S3/"; chmod 000 "$S3/Sources/GorAVSubtitles"
out3=$(python3 files/check-named-absences.py "$S3" 2>&1); rc3=$?
chmod 755 "$S3/Sources/GorAVSubtitles"
[ "$rc3" -eq 2 ] || { echo "TRAVERSE_ARM_EXIT_$rc3"; fails=$((fails+1)); }
printf '%s\n' "$out3" | grep -q "^SCOPE FAIL: 1 directory/directories could not be read" && echo "OK an unreadable directory is visible, not silent" || { echo "TRAVERSE_ARM_SILENT: an unreadable directory passed as if searched"; fails=$((fails+1)); }
rm -rf "$S3"

checks=$((checks+1)); echo "case 2: the list is complete, non-empty, unique and reasoned"
printf '%s\n' "$out" | grep -q "^LIST 2 identifiers, no repeats, each with a reason$" && echo "OK list line" || { echo "LIST_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: green, both named identifiers are absent, and the search says what it is"
printf '%s\n' "$out" | grep -qx "ABSENT_OK 2/2" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE literal text search over Sources/\*\*/\*.swift; this is not declaration analysis$" && echo "OK literal scope line" || { echo "LITERAL_SCOPE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red, one identifier introduced in a copy whose setup is itself checked"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
# the copy is verified as a path set, not as a count: a copy that lost one file and gained another would pass a count
( cd "$SNAP" && find . -type f | sort ) > /tmp/fixture-want.txt
( cd "$ARM" && find . -type f | sort ) > /tmp/fixture-got.txt
if diff -q /tmp/fixture-want.txt /tmp/fixture-got.txt >/dev/null && [ -s /tmp/fixture-want.txt ]; then
  echo "OK fixture copy holds the same $(wc -l < /tmp/fixture-want.txt) paths as the snapshot"
else
  echo "FIXTURE_SETUP_WRONG: the copy's path list differs from the snapshot's"; diff /tmp/fixture-want.txt /tmp/fixture-got.txt | head -5; fails=$((fails+1))
fi
# the copy check has to be able to fail: a copy missing one file must be caught here, not by the counts later
LOSS=$(mktemp -d); cp -r "$SNAP/." "$LOSS/"; rm -f "$LOSS/Sources/GorAVSubtitles/"*.swift 2>/dev/null || rm -f "$LOSS/Sources/GorAVSubtitles"/*.swift
( cd "$LOSS" && find . -type f | sort ) > /tmp/fixture-loss.txt
if diff -q /tmp/fixture-want.txt /tmp/fixture-loss.txt >/dev/null; then
  echo "FIXTURE_CHECK_BLIND: a copy with files removed compared equal"; fails=$((fails+1))
else
  echo "OK a copy missing files is caught ($(diff /tmp/fixture-want.txt /tmp/fixture-loss.txt | grep -c '^<') paths short)"
fi
rm -rf "$LOSS"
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
