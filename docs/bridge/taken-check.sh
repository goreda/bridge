#!/bin/sh
# Usage: docs/bridge/taken-check.sh [returns-dir]
#
# Prints the two numbers that are not the same number: how many cards are RECORDED in the bridge, and how
# many the lab actually TOOK. The state word is `recorded` (rule 72): the queue stopped saying `landed`
# because a bridge commit is not a product landing, and a tool that still printed `landed=` would keep the
# old meaning alive in its own output. A card is taken only when its return directory carries the lab's own `toolchain:` line;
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
for id in $(grep '| `recorded`' QUEUE-IN2TINCT.md | grep -o '^| in2-[0-9a-zA-Z-]*' | sed 's/^| //'); do
    CUT=$((CUT + 1))
    if [ -d "$RETURNS/$id" ] && grep -qs '^toolchain:' "$RETURNS/$id"/* 2>/dev/null; then
        TAKEN=$((TAKEN + 1))
        echo "taken  $id"
    else
        OPEN_SILENT=$((OPEN_SILENT + 1))
        echo "silent $id"
    fi
done
DELIVERED=$(grep -c '| `cut`' QUEUE-IN2TINCT.md || true)
STALE=$(grep -c '| `stale`' QUEUE-IN2TINCT.md || true)
echo "recorded=$CUT taken=$TAKEN recorded-but-unrun=$OPEN_SILENT delivered-not-landed=$DELIVERED stale=$STALE"
