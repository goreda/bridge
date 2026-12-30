#!/bin/bash
# Run the gate in both empty shapes. The defect is that the same fact takes two verdicts, so this compares the two rather
# than trusting either word on its own.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
cd "$repo" || exit 3
gate=tools/check-queue-admission.py
[ -f "$gate" ] || { echo "QUEUE_ONE_VERDICT_NO_GATE $gate - this run measured nothing and says so"; exit 3; }
get() { printf '%s\n' "$1" | grep -oE "verdict=[A-Z]+" | head -1 | cut -d= -f2; }
ref_out=$(timeout 60 python3 "$gate" --ref 2>&1); ref_rc=$?
empty_root=$(mktemp -d)
mkdir -p "$empty_root/tools"; cp "$gate" "$empty_root/tools/"
full_out=$(cd "$empty_root" && timeout 60 python3 tools/check-queue-admission.py 2>&1); full_rc=$?
rm -rf "$empty_root"
ref_v=$(get "$ref_out"); full_v=$(get "$full_out")
echo "QUEUE_ADMISSION_ONE_VERDICT branches=2 empty_ref=${ref_v:-none}/exit$ref_rc full_run=${full_v:-none}/exit$full_rc"
[ -n "$ref_v" ] && [ -n "$full_v" ] || { echo "QUEUE_ADMISSION_ONE_VERDICT_RED a branch printed no verdict"; exit 1; }
[ "$ref_v" = "$full_v" ] || { echo "QUEUE_ADMISSION_ONE_VERDICT_RED empty_ref=$ref_v full_run=$full_v - the same fact takes two verdicts"; exit 1; }
[ "$ref_rc" = "$full_rc" ] || { echo "QUEUE_ADMISSION_ONE_VERDICT_RED exit codes differ: $ref_rc vs $full_rc"; exit 1; }
echo "QUEUE_ADMISSION_ONE_VERDICT_OK branches=2 value=$ref_v empty_ref=$ref_v full_run=$full_v exit_codes=1"
