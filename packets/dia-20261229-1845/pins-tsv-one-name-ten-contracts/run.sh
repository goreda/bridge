#!/bin/bash
# The desk's own measurement of the tree as it stands. This card asks for work that is not here yet, so every arm
# measures an ABSENCE and passes when the absence is real. An arm that fails means the tree already carries part of
# the card, and the card's claim about the base is then out of date - not that the work is done.
set -uo pipefail
cd "$(dirname "$0")" || exit 1
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "RUN_NO_TREE not inside a git worktree"; exit 2; }
gate="$root/tools/check-pins-carriage.py"
fails=0; checks=0
chk() { checks=$((checks+1)); if [ "$1" -eq 0 ]; then echo "CHECK $2 PASS $3"; else echo "CHECK $2 FAIL $3"; fails=$((fails+1)); fi; }

# arm 1: the gate still reads column position, not column name
grep -q 'f\[1\]\.strip()' "$gate"; chk $? A1 "the gate still takes f[1] rather than a named shipped-file column"

# arm 2: no header it cannot place is named
grep -q 'PINS_HEADER_UNPLACED' "$gate"; [ $? -ne 0 ]; chk $? A2 "no PINS_HEADER_UNPLACED: a header it cannot place is not named"

# arm 3: no unread row count is printed
grep -q 'PINS_UNREAD' "$gate"; [ $? -ne 0 ]; chk $? A3 "no PINS_UNREAD: rows it did not read are not named"

# arm 4: the debt line does not carry the population it was read over
python3 "$gate" 2>/dev/null | grep -q 'unread'; [ $? -ne 0 ]; chk $? A4 "the debt line does not say how many rows were unread"

echo "RUN checks=$checks fails=$fails"
[ "$fails" -eq 0 ] || exit 1
