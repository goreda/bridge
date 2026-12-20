#!/bin/bash
# gor-vendor-verify-pack-gate: the seam pin, the claim, then a red arm that starts from GREEN and moves exactly one thing.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
ROOT=$(cd ../../.. && pwd)
TREE="$ROOT/snapshots/ec7aa855e-vendor-provision"
FIX="files/fixture"
fails=0; checks=0
CK="python3 files/check-verify-pack.py"

checks=$((checks+1)); echo "case 1: the seam sits on the line it names"
out=$(python3 files/check-pins.py files/pins.tsv SPEC.md "$TREE" 2>&1); rc=$?
printf '%s\n' "$out" | tail -3
[ "$rc" -eq 0 ] || { echo "PINS_FAILED rc=$rc"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 2: the claim on the capture as it stands"
out=$($CK green "$TREE" "$FIX" 2>&1); rc=$?
printf '%s\n' "$out"
[ "$rc" -eq 0 ] || { echo "CLAIM_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "VERIFY_PACK OK rows=3 ok=2 missing=1 mismatch=0 unverifiable=0 required_fail=0 exit=0" && echo "OK claim line 1" || { echo "claim line 1_MISSING"; fails=$((fails+1)); }

checks=$((checks+1)); echo "case 3: the green base - a fresh stage is green"
BASE=$(mktemp -d); cp -r "$FIX" "$BASE/fixture"
out=$($CK green "$TREE" "$BASE/fixture" 2>&1); rc=$?
printf '%s\n' "$out" | tail -1
[ "$rc" -eq 0 ] || { echo "BASE_NOT_GREEN rc=$rc"; fails=$((fails+1)); }
rm -rf "$BASE"

checks=$((checks+1)); echo "case 4: red arm, one byte moved in that green stage"
out=$($CK red "$TREE" "$FIX" 2>&1); rc=$?
printf '%s\n' "$out" | tail -2
[ "$rc" -eq 1 ] || { echo "RED_ARM_EXIT_$rc"; fails=$((fails+1)); }
printf '%s\n' "$out" | grep -qF "VERIFY_PACK FAIL changed_byte ok=1 missing=2 required_fail=1 exit=0" && echo "OK exact red summary 1" || { echo "exact red summary 1_MISSING"; fails=$((fails+1)); }

echo "checks=$checks fails=$fails"
if [ "$fails" -eq 0 ]; then echo "ALL_CHECKS_PASS n=$checks"; exit 0; fi
echo ALL_CHECKS_FAIL; exit 1
