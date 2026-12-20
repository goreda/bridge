#!/bin/bash
# middots-main-sha-blobs: the three blob sha1s MAIN-SHA.txt claims, recomputed from the bytes.
# Revision 2: the claim list is checked as a list, the scope is printed before the answer, the method
# is labelled as a literal byte comparison, and the fixture copy's own green is asserted before its
# red result is believed.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/middots-lane1-6db9794"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, the three claimed blobs recomputed"
out=$(python3 files/check-main-sha-blobs.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "SCOPE claims 3 blob sha1 lines parsed from MAIN-SHA.txt, expected 3" && echo "OK claim-list line" || { echo "CLAIM_LIST_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE method git blob sha1 computed from the bytes" && echo "OK method line" || { echo "METHOD_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "BLOBS_OK 3/3" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim list itself, two claims instead of three"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
sed -i '/magic-link-routes.mjs/d' "$ARM/MAIN-SHA.txt"
out=$(python3 files/check-main-sha-blobs.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "SHORT_LIST_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "claim count 2 != 3" && echo "OK short-list line" || { echo "SHORT_LIST_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

checks=$((checks+1)); echo "case 3: red, one claimed file tampered in a copy that is green first"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
out=$(python3 files/check-main-sha-blobs.py "$ARM" 2>&1); rc=$?
[ "$rc" -eq 0 ] || { echo "FIXTURE_NOT_GREEN_$rc"; fails=$((fails+1)); echo "  the copy is not green before the tamper; a red result from it would prove nothing"; }
printf " " >> "$ARM/app.js"
out=$(python3 files/check-main-sha-blobs.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^blob mismatch app.js claim=acc818c4f77206723561def6bab9fdf883cd1a7e computed=" && echo "OK mismatch line" || { echo "MISMATCH_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "BLOBS_FAIL 2/3" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
