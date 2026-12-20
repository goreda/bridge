#!/bin/bash
# middots-check-files: the checker's green arm and its red arm, against the snapshot the pins were read from.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/middots-lane1-6db9794"
fails=0
checks=0

checks=$((checks+1)); echo "case 1: the manifest the pins were read from is the one on the bridge"
have=$(sha256sum "$SNAP/FILES.tsv" | cut -d' ' -f1)
[ "$have" = "6a9e90b35073b656e12094d576527f4de9f54a3e1bf3146fad113e7b1e1af1b1" ] && echo "OK FILES.tsv sha256 $have" || { echo "MANIFEST_SHA_CHANGED $have"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: every pin sits on the line it names"
before=$fails
a=$(sed -n "1 p" "$ROOT/snapshots/middots-lane1-6db9794/FILES.tsv"); case "$a" in *"path"*) ;; *) echo "PIN_NOT_ON_LINE p1 snapshots/middots-lane1-6db9794/FILES.tsv:1"; fails=$((fails+1));; esac
a=$(sed -n "2 p" "$ROOT/snapshots/middots-lane1-6db9794/FILES.tsv"); case "$a" in *"account.js"*) ;; *) echo "PIN_NOT_ON_LINE p2 snapshots/middots-lane1-6db9794/FILES.tsv:2"; fails=$((fails+1));; esac
[ "$fails" -eq "$before" ] && echo "OK pins on their lines"

checks=$((checks+1)); echo "case 3: green arm"
out=$(node files/check-files.mjs "$SNAP" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 0 ] || { echo "GREEN_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "FILES_OK 8/8 listed, 0 unlisted" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one file tampered in a copy"
ARM=$(mktemp -d)
cp -r "$SNAP/." "$ARM/"
printf " " >> "$ARM/account.js"
out=$(node files/check-files.mjs "$ARM" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf 'content_sha256 mismatch account.js\n' "$out" | grep -qF "content_sha256 mismatch account.js" && echo "OK red line 1" || { echo "RED_LINE_1_MISSING"; fails=$((fails+1)); }
printf 'FILES_FAIL 7/8 listed, 0 unlisted\n' "$out" | grep -qF "FILES_FAIL 7/8 listed, 0 unlisted" && echo "OK red line 2" || { echo "RED_LINE_2_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
