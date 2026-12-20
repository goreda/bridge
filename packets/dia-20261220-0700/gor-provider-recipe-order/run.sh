#!/bin/bash
# gor-provider-recipe-order: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5"
fails=0; checks=0
CK="python3 files/check-gor-provider-recipe-order.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECIPE_OK flags=34 disable_everything=7 enables_before=1 after=27 verify=2" && echo "OK claim line 1" || { echo "claim line 1_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - a copy of the tree is green"
BASE=$(mktemp -d); cp -r "$TREE/." "$BASE/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECIPE_OK flags=34 disable_everything=7 enables_before=1 after=27 verify=2" && echo "OK green base line 1" || { echo "green base line 1_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
sed -i 's/--disable-autodetect --disable-everything/--disable-autodetect --enable-videotoolbox --disable-everything/' "$BASE/archive/gor/tools/build-export-provider-macos.sh"
sed -i 's/^    --enable-videotoolbox --enable-encoder=hevc_videotoolbox/    --enable-encoder=hevc_videotoolbox/' "$BASE/archive/gor/tools/build-export-provider-macos.sh"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "RECIPE_FAIL flags=34 disable_everything=8 enables_before=2 after=26 verify=2" && echo "OK exact red summary 1" || { echo "exact red summary 1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "ENABLE_BEFORE --enable-ffprobe,--enable-videotoolbox" && echo "OK red reason 1" || { echo "red reason 1_MISSING"; fails=$((fails+1)); }
rm -rf "$BASE"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
