#!/bin/bash
# delivery-manifest-selfcheck: the pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/."
fails=0; checks=0
CK="python3 files/check-delivery-manifest-selfcheck.py"

checks=$((checks+1)); echo "case 1: the pin sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the bridge tree as it stands"
out=$($CK "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "MANIFEST_OK deliveries/gor-inventory-provenance-20261219" && echo "OK claim line 1" || { echo "claim line 1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "MANIFEST_OK deliveries/gor-inventory-provenance-20261219-r2" && echo "OK claim line 2" || { echo "claim line 2_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - a copy of the tree is green"
BASE=$(mktemp -d); mkdir -p "$BASE/deliveries"; cp -r "$TREE/deliveries/gor-inventory-provenance-20261219" "$TREE/deliveries/gor-inventory-provenance-20261219-r2" "$BASE/deliveries/"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "MANIFEST_OK deliveries/gor-inventory-provenance-20261219" && echo "OK green base line 1" || { echo "green base line 1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "MANIFEST_OK deliveries/gor-inventory-provenance-20261219-r2" && echo "OK green base line 2" || { echo "green base line 2_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 4: red arm, one thing moved in that green copy"
sed -i $'3s/\t5872\t/\t5871\t/' "$BASE/deliveries/gor-inventory-provenance-20261219-r2/MANIFEST.tsv"
out=$($CK "$BASE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -4
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qxF "MANIFEST_FAIL deliveries/gor-inventory-provenance-20261219-r2 findings=1" && echo "OK exact red summary 1" || { echo "exact red summary 1_MISSING"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "BYTES deliveries/gor-inventory-provenance-20261219-r2 PROVENANCE.md 5871 5872" && echo "OK red reason 1" || { echo "red reason 1_MISSING"; fails=$((fails+1)); }
rm -rf "$BASE"

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
