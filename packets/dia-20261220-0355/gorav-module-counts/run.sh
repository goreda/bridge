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
printf '%s\n' "$out" | grep -q "^SCOPE FILES.tsv agrees with the disk on 149 Sources paths$" && echo "OK inventory agreement" || { echo "INVENTORY_LINE_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: green, every claimed module count, the total, and the total in the receipt"
printf '%s\n' "$out" | grep -qx "COUNTS_OK 5/5 modules, 149 files total" && echo "OK green line" || { echo "GREEN_LINE_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qx "TOTAL 149 files, claimed 149" && echo "OK positive total line" || { echo "POSITIVE_TOTAL_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red, one file added to a module in a copy whose setup is itself checked"
ARM=$(mktemp -d); cp -r "$SNAP/." "$ARM/"
want=$(find "$SNAP/Sources" -type f | wc -l); got=$(find "$ARM/Sources" -type f | wc -l)
[ "$want" -eq "$got" ] && [ "$want" -gt 0 ] && echo "OK fixture copy holds $got Sources files" || { echo "FIXTURE_SETUP_WRONG $got != $want"; fails=$((fails+1)); }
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

checks=$((checks+1)); echo "case 5: the receipt says what it does not measure"
printf '%s\n' "$out" | grep -q "^WRAPPER unmeasured: the snapshot wrapper itself was not run here" && echo "OK wrapper line" || { echo "WRAPPER_LINE_MISSING"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
