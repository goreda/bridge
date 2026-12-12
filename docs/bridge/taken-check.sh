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
# A row's state word is written at cut time and is never revised when the card lands. So the queue text
# alone cannot tell "delivered" from "landed": on 2026-12-12 it said four cards were `cut` while three of
# them were already on `origin/main`. The measurement therefore asks MAIN, not the row -
#   git cat-file -e origin/main:<the packet TASK.md the row names>
# - and a row whose word disagrees with main is reported as `mislabelled`, so the row gets fixed instead
# of the number getting explained. A number measured against the desk's own base lags a turn and then gets
# written into the queue as fact.
LANDED_ON_MAIN=0
NOT_LANDED=0
for id in $(grep '| `cut`' QUEUE-IN2TINCT.md | grep -o '^| in2-[0-9a-zA-Z-]*' | sed 's/^| //'); do
    pkt=$(grep "^| $id |" QUEUE-IN2TINCT.md | grep -o 'packets/[^`]*TASK.md' | head -1)
    if [ -n "$pkt" ] && git cat-file -e "origin/main:$pkt" 2>/dev/null; then
        LANDED_ON_MAIN=$((LANDED_ON_MAIN + 1))
        echo "mislabelled  $id  row says cut, origin/main has $pkt"
    else
        NOT_LANDED=$((NOT_LANDED + 1))
        echo "delivered    $id  not on origin/main"
    fi
done
STALE=$(grep -c '| `stale`' QUEUE-IN2TINCT.md || true)
echo "recorded=$CUT taken=$TAKEN recorded-but-unrun=$OPEN_SILENT landed-on-main=$LANDED_ON_MAIN delivered-not-landed=$NOT_LANDED stale=$STALE"
