#!/bin/bash
# middots-short-ref: the short field MAIN-SHA.txt prints is the prefix of the capture ref beside it.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/middots-lane1-6db9794"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, the short field is the capture ref's prefix"
out=$(python3 files/check-short-ref.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "SHORT_OK" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, a short field that no longer matches, in a copy that is green first"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
python3 files/check-short-ref.py "$ARM" >/dev/null 2>&1 || { echo "FIXTURE_NOT_GREEN"; fails=$((fails+1)); }
sed -i 's/^short: .*/short: 6db9795/' "$ARM/MAIN-SHA.txt"
out=$(python3 files/check-short-ref.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^short mismatch 6db9795 vs capture 6db97946cd9b" && echo "OK mismatch line" || { echo "MISMATCH_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
