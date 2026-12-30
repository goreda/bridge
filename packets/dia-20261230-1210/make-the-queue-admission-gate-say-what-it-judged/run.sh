#!/bin/bash
# Run the gate three ways and read what each verdict says about how much it judged. A pass that judged nothing is the
# defect, so this counts silent greens rather than trusting the word OK.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
cd "$repo" || exit 3
gate=tools/check-queue-admission.py
[ -f "$gate" ] || { echo "QUEUE_REF_NO_GATE $gate - this run measured nothing and says so"; exit 3; }
count() { grep -oE "$1=[0-9]+" | head -1 | cut -d= -f2; }
bare_out=$(timeout 60 python3 "$gate" --ref 2>&1); bare_rc=$?
head_out=$(timeout 60 python3 "$gate" --ref HEAD 2>&1); head_rc=$?
pkt=$(ls -d packets/*/*/ 2>/dev/null | head -1)
dir_out=$(timeout 60 python3 "$gate" --ref "${pkt%/}" 2>&1); dir_rc=$?
bare_j=$(printf '%s\n' "$bare_out" | count judged); bare_j=${bare_j:-0}
head_j=$(printf '%s\n' "$head_out" | count judged); head_j=${head_j:-0}
dir_j=$(printf '%s\n' "$dir_out" | count judged); dir_j=${dir_j:-0}
silent=0
[ "$head_j" -eq 0 ] && [ "$head_rc" -eq 0 ] && silent=$((silent+1))
[ "$dir_j" -eq 0 ] && [ "$dir_rc" -eq 0 ] && silent=$((silent+1))
head_state=$([ "$head_j" -gt 0 ] && echo judged || { [ "$head_rc" -ne 0 ] && echo refused || echo silent_green; })
echo "QUEUE_ADMISSION_REF bare=$bare_j head=$head_state dir=$dir_j silent_green=$silent"
echo "detail: bare judged=$bare_j exit=$bare_rc | HEAD judged=$head_j exit=$head_rc | packet judged=$dir_j exit=$dir_rc"
[ "$silent" -eq 0 ] || { echo "QUEUE_ADMISSION_REF_RED silent_green=$silent - a pass that judged nothing"; exit 1; }
[ "$bare_j" -gt 0 ] || { echo "QUEUE_ADMISSION_REF_RED bare=$bare_j - the push's own call judged nothing"; exit 1; }
echo "QUEUE_ADMISSION_REF_OK bare=$bare_j head=$head_state dir=$dir_j silent_green=0"
