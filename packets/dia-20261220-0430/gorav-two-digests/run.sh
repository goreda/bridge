#!/bin/bash
# gorav-two-digests: the manifest's two digests both describe the file they sit on.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: green, both digests recomputed for every row"
out=$(python3 files/check-two-digests.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "DIGESTS_OK 149/149" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red, one file tampered in a copy that is green first"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
python3 files/check-two-digests.py "$ARM" >/dev/null 2>&1 || { echo "FIXTURE_NOT_GREEN"; fails=$((fails+1)); }
printf " " >> "$ARM/Sources/GorAVCore/Boundary.swift"
out=$(python3 files/check-two-digests.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "sha256 mismatch Sources/GorAVCore/Boundary.swift" && echo "OK sha line" || { echo "SHA_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^blob mismatch Sources/GorAVCore/Boundary.swift manifest=" && echo "OK blob line" || { echo "BLOB_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "DIGESTS_FAIL 148/149" && echo "OK red count" || { echo "RED_COUNT_WRONG"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
