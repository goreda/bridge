#!/bin/bash
# middots-line-counts: the manifest's `lines` column is the file's newline count.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/middots-lane1-6db9794"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, every row's line count recomputed"
out=$(python3 files/check-line-counts.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "LINES_OK 8/8" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, one line added in a copy that is green first"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
python3 files/check-line-counts.py "$ARM" >/dev/null 2>&1 || { echo "FIXTURE_NOT_GREEN"; fails=$((fails+1)); }
printf '// one more line\n' >> "$ARM/account.js"
out=$(python3 files/check-line-counts.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "lines mismatch account.js 724 != 723" && echo "OK mismatch line" || { echo "MISMATCH_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "LINES_FAIL 7/8" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
