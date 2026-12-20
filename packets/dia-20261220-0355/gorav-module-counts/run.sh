#!/bin/bash
# gorav-module-counts: the per-module counts and the total MAIN-SHA.txt claims, recounted.
# Revision 2: one required total, module lines proven unique, the inventory measured independently of the claim,
# the positive total printed in the receipt, and the fixture copy's own success asserted.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
SNAP="$ROOT/snapshots/main-bytes/gorav-4b651d8d-modules"
fails=0; checks=0
show() { printf '%s\n' "$1" | sed 's/^/  out| /'; echo "  exit=$2"; }

checks=$((checks+1)); echo "case 1: one total claim, and module lines that do not repeat"
out=$(python3 files/check-module-counts.py "$SNAP" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 0 ] || { echo "SCOPE_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -q "^SCOPE 5 module lines, no repeats, one total claim (149)$" && echo "OK scope line" || { echo "SCOPE_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the inventory is measured independently of the claim"
printf '%s\n' "$out" | grep -q "^SCOPE FILES.tsv equals the disk as a path set, 149 Sources paths$" && echo "OK inventory agreement" || { echo "INVENTORY_LINE_MISSING"; fails=$((fails+1)); }

# the inventory arms: a missing FILES.tsv fails the scope, and a swapped path at an unchanged count is still caught
S1=$(mktemp -d); cp -r "$SNAP/." "$S1/"; rm -f "$S1/FILES.tsv"
out1=$(python3 files/check-module-counts.py "$S1" 2>&1); rc1=$?
[ "$rc1" -eq 2 ] || { echo "NOFILES_ARM_EXIT_$rc1"; fails=$((fails+1)); }
printf '%s\n' "$out1" | grep -q "^SCOPE FAIL: FILES.tsv is missing" && echo "OK a missing inventory fails the scope" || { echo "NOFILES_ARM_SILENT: an absent FILES.tsv still produced a verdict"; fails=$((fails+1)); }
rm -rf "$S1"

S2=$(mktemp -d); cp -r "$SNAP/." "$S2/"
# one real path swapped for a path that is not on disk: the count is unchanged, so only a set comparison can see it
SWAPPED=$(awk -F'\t' '$1 ~ /^Sources\/GorAVCore\// {print $1; exit}' "$S2/FILES.tsv")
[ -n "$SWAPPED" ] || { echo "SWAP_ARM_SETUP: no GorAVCore path to swap"; fails=$((fails+1)); }
awk -F'\t' -v p="$SWAPPED" 'BEGIN{OFS="\t"} $1==p{$1="Sources/GorAVCore/NotOnDisk.swift"} {print}' "$S2/FILES.tsv" > "$S2/FILES.tsv.new" && mv "$S2/FILES.tsv.new" "$S2/FILES.tsv"
out2=$(python3 files/check-module-counts.py "$S2" 2>&1); rc2=$?
[ "$rc2" -eq 2 ] || { echo "SWAP_ARM_EXIT_$rc2"; fails=$((fails+1)); }
printf '%s\n' "$out2" | grep -qF "SCOPE FAIL: FILES.tsv and the disk disagree on Sources: 1 missing (first Sources/GorAVCore/NotOnDisk.swift), 1 extra (first $SWAPPED)" && echo "OK a swapped path is named, not counted" || { echo "SWAP_ARM_SILENT: a path set that differed at an equal count passed"; fails=$((fails+1)); }
rm -rf "$S2"

checks=$((checks+1)); echo "case 3: green, every claimed module count, the total, and the total in the receipt"
printf '%s\n' "$out" | grep -qx "COUNTS_OK 5/5 modules, 149 files total" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "TOTAL 149 files, claimed 149" && echo "OK positive total line" || { echo "POSITIVE_TOTAL_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red, one file added to a module in a copy whose setup is itself checked"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
( cd "$SNAP" && find . -type f | sort ) > /tmp/mc-want.txt
( cd "$ARM" && find . -type f | sort ) > /tmp/mc-got.txt
if diff -q /tmp/mc-want.txt /tmp/mc-got.txt >/dev/null && [ -s /tmp/mc-want.txt ]; then
  echo "OK fixture copy holds the same $(wc -l < /tmp/mc-want.txt) paths as the snapshot"
else
  echo "FIXTURE_SETUP_WRONG: the copy's path list differs from the snapshot's"; diff /tmp/mc-want.txt /tmp/mc-got.txt | head -5; fails=$((fails+1))
fi
: > "$ARM/Sources/GorAVCore/Added.swift"
# the manifest is regenerated for the added file, so the copy stays self-consistent and only the claimed
# breakdown is wrong: that is the case this arm is for
printf 'Sources/GorAVCore/Added.swift\t0\tda39a3ee5e6b4b0d3255bfef95601890afd80709\t0\t%s\n' "$(head -2 "$SNAP/FILES.tsv" | tail -1 | cut -f5)" >> "$ARM/FILES.tsv"
out=$(python3 files/check-module-counts.py "$ARM" 2>&1); rc=$?
show "$out" "$rc"
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "count mismatch GorAVCore 23 != 22" && echo "OK mismatch line" || { echo "MISMATCH_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "total mismatch 150 != 149" && echo "OK total line" || { echo "TOTAL_LINE_MISSING"; fails=$((fails+1)); }
rm -rf "$ARM"

# the total arm: a file added outside every module leaves all five module counts right, so a total read from the
# declared module list would pass here. Only a total taken from the on-disk inventory can see it.
T1=$(mktemp -d); cp -r "$SNAP/." "$T1/"
printf '' > "$T1/Sources/Stray.txt"
printf 'Sources/Stray.txt\t0\tda39a3ee5e6b4b0d3255bfef95601890afd80709\t0\t%s\n' "$(head -2 "$SNAP/FILES.tsv" | tail -1 | cut -f5)" >> "$T1/FILES.tsv"
outT=$(python3 files/check-module-counts.py "$T1" 2>&1); rcT=$?
[ "$rcT" -eq 1 ] || { echo "TOTAL_ARM_EXIT_$rcT"; fails=$((fails+1)); }
printf '%s\n' "$outT" | grep -qx "total mismatch 150 != 149" && printf '%s\n' "$outT" | grep -qx "COUNTS_FAIL 5/5 modules, 150 files total" \
  && echo "OK the total comes from the inventory on disk, not from the module list" \
  || { echo "TOTAL_ARM_SILENT: a total taken from the module list passed with 150 files on disk"; fails=$((fails+1)); }
rm -rf "$T1"

checks=$((checks+1)); echo "case 5: the receipt says what it does not measure"
printf '%s\n' "$out" | grep -q "^WRAPPER unmeasured: the snapshot wrapper itself was not run here" && echo "OK wrapper line" || { echo "WRAPPER_LINE_MISSING"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
