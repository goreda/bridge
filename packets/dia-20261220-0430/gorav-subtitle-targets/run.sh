#!/bin/bash
# gorav-subtitle-targets: the pin table is well formed, refusals fire by name, and a tree that is not there is refused.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
fails=0; checks=0
CK="python3 files/check-gorav-subtitle-targets.py"

checks=$((checks+1)); echo "case 1: the pin table is well formed and every row is in the card"
out=$($CK files/pins.tsv TASK.md 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "STRUCT_FAILED rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "gorav-subtitle-targets_STRUCT_OK rows=4" && echo "OK structural line" || { echo "STRUCT_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: red arm, a duplicated pin is refused by name"
{ cat files/pins.tsv; sed -n '2p' files/pins.tsv; } > /tmp/gorav-subtitle-targets-dup.tsv
out=$($CK /tmp/gorav-subtitle-targets-dup.tsv TASK.md 2>&1); rc=$?
[ "$rc" -ne 0 ] || { echo "DUP_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^REFUSED DUPLICATE_PIN" && echo "OK duplicate refused" || { echo "DUP_ARM_WRONG_REASON"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: red arm, an empty anchor is refused by name"
awk -F'\t' 'BEGIN{OFS="\t"} NR==2{$3=""} {print}' files/pins.tsv > /tmp/gorav-subtitle-targets-anchor.tsv
out=$($CK /tmp/gorav-subtitle-targets-anchor.tsv TASK.md 2>&1); rc=$?
[ "$rc" -ne 0 ] || { echo "ANCHOR_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^REFUSED EMPTY_ANCHOR" && echo "OK empty anchor refused" || { echo "ANCHOR_ARM_WRONG_REASON"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, a row whose location is not in the card is refused by name"
awk -F'\t' 'BEGIN{OFS="\t"} NR==2{$1=$1 ".missing"} {print}' files/pins.tsv > /tmp/gorav-subtitle-targets-loc.tsv
out=$($CK /tmp/gorav-subtitle-targets-loc.tsv TASK.md 2>&1); rc=$?
[ "$rc" -ne 0 ] || { echo "LOC_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^REFUSED LOCATION_NOT_IN_CARD" && echo "OK location refused" || { echo "LOC_ARM_WRONG_REASON"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 5: a tree that is not there is refused, not passed"
out=$(PRODUCT_TREE=/tmp/gorav-subtitle-targets-no-such-tree $CK files/pins.tsv TASK.md 2>&1); rc=$?
[ "$rc" -ne 0 ] || { echo "TREE_ARM_DID_NOT_FIRE"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^REFUSED FILE_NOT_IN_TREE" && echo "OK missing tree refused" || { echo "TREE_ARM_WRONG_REASON"; fails=$((fails+1)); }

ROOT=$(cd ../../.. && pwd)
checks=$((checks+1)); echo "case 6: anchored run against the bridge tree the desk can read"
out=$(PRODUCT_TREE="$ROOT/snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd" $CK files/pins.tsv TASK.md 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "ANCHORED_FAILED rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "gorav-subtitle-targets_ANCHORS_OK rows=4 checked=4" && echo "OK anchored line" || { echo "ANCHORED_LINE_MISSING"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
