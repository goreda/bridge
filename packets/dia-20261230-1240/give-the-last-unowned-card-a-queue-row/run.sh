#!/bin/bash
# Run the ownership gate and read the one card it names for the word cut. The count is not the point; the card is.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
cd "$repo" || exit 3
[ -f tools/check-a-cut-has-an-owner.py ] || { echo "LAST_UNOWNED_NO_GATE - this run measured nothing and says so"; exit 3; }
out=$(timeout 90 python3 tools/check-a-cut-has-an-owner.py 2>&1); rc=$?
printf '%s\n' "$out" | grep -E 'UNOWNED_COUNT|UNOWNED_WIRING'
card=$(printf '%s\n' "$out" | awk '/^UNOWNED card=.*word=cut/{sub(/^UNOWNED card=/,""); sub(/ word=cut.*/,""); print; exit}')
n=$(printf '%s\n' "$out" | awk '/^UNOWNED_COUNT word=cut/{for(i=1;i<=NF;i++) if($i ~ /^unowned=/){sub("unowned=","",$i); print $i}}')
[ -n "$n" ] || { echo "LAST_UNOWNED_NO_COUNT - the gate printed no count for the word cut"; exit 3; }
if [ "$n" = "0" ]; then
    echo "LAST_UNOWNED_OK unowned=0 card=- queue=-"
    exit 0
fi
echo "LAST_UNOWNED_OPEN unowned=$n card=$card - the card still sits on no queue row"
exit 1
