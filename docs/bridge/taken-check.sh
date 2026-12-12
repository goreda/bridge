#!/bin/sh
# Usage: docs/bridge/taken-check.sh [returns-dir]
#
# Prints the two numbers that are not the same number: how many cards are CUT, and how many the lab
# actually TOOK. A card is taken only when its return directory carries the lab's own `toolchain:` line;
# a card that is cut and not taken is open into silence, which is the state that grows the queue without
# producing anything.
#
# The gate the return is judged by is tools/check-return-evidence.py; this script only counts what that
# gate would accept, so the two cannot disagree.
set -e
RETURNS=${1:-returns}
CUT=0
TAKEN=0
OPEN_SILENT=0
for id in $(grep '| `landed`' QUEUE-IN2TINCT.md | grep -o '^| in2-[0-9a-zA-Z-]*' | sed 's/^| //'); do
    CUT=$((CUT + 1))
    if [ -d "$RETURNS/$id" ] && grep -qs '^toolchain:' "$RETURNS/$id"/* 2>/dev/null; then
        TAKEN=$((TAKEN + 1))
        echo "taken  $id"
    else
        OPEN_SILENT=$((OPEN_SILENT + 1))
        echo "silent $id"
    fi
done
STALE=$(grep -c '| `stale`' QUEUE-IN2TINCT.md || true)
echo "landed=$CUT taken=$TAKEN landed-but-unrun=$OPEN_SILENT stale=$STALE"
