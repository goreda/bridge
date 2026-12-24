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
[ -s QUEUE-IN2TINCT.md ] || { echo "TAKEN_NO_QUEUE QUEUE-IN2TINCT.md is missing or empty, so every count below would be zero over nothing" >&2; exit 1; }
RETURNS=${1:-returns}
CUT=0
TAKEN=0
OPEN_SILENT=0
for id in $(grep '| `recorded`' QUEUE-IN2TINCT.md | grep -o '^| in2-[0-9a-zA-Z-]*' | sed 's/^| //'); do
    CUT=$((CUT + 1))
    CLAIMED=0
    if [ -f docs/bridge/CLAIMS.tsv ] && grep -qs "^$id	" docs/bridge/CLAIMS.tsv; then CLAIMED=1; fi
    if [ "$CLAIMED" = "1" ] || { [ -d "$RETURNS/$id" ] && grep -qs '^toolchain:' "$RETURNS/$id"/* 2>/dev/null; }; then
        TAKEN=$((TAKEN + 1))
        echo "taken  $id"
    else
        OPEN_SILENT=$((OPEN_SILENT + 1))
        echo "silent $id"
    fi
done
# A row's state word is written at cut time and is never revised when the card lands, so the queue text
# cannot tell "delivered" from "landed". Every count below is therefore derived from MAIN, not from the word:
#   git cat-file -e origin/main:<the packet TASK.md the row names>
# `mislabelled` is a diagnostic, not a separate bucket - a row whose word disagrees with main is still
# counted, because a counter that SEES the mistake and does not COUNT the card is only half a counter
# (2026-12-12: it printed `landed-on-main=5` while 25 packets were on main, because all 20 `recorded` rows
# fell out of the count).
LANDED_ON_MAIN=0
MISLABELLED=0
NOT_LANDED=0
for id in $(grep -E '^\| in2-[0-9]+ \| `(recorded|cut)`' QUEUE-IN2TINCT.md | grep -o '^| in2-[0-9]*' | sed 's/^| //'); do
    row=$(grep "^| $id |" QUEUE-IN2TINCT.md | head -1)
    pkt=$(printf '%s\n' "$row" | grep -o 'packets/[^`]*TASK.md' | head -1)
    case "$row" in *'`cut`'*) word=cut ;; *) word=recorded ;; esac
    if [ -n "$pkt" ] && git cat-file -e "origin/main:$pkt" 2>/dev/null; then
        LANDED_ON_MAIN=$((LANDED_ON_MAIN + 1))
        if [ "$word" = "cut" ]; then
            MISLABELLED=$((MISLABELLED + 1))
            echo "mislabelled  $id  row says cut, origin/main has $pkt (counted)"
        fi
    else
        NOT_LANDED=$((NOT_LANDED + 1))
        echo "not-on-main  $id  row says $word, origin/main has no $pkt"
    fi
done
STALE=$(grep -c '| `stale`' QUEUE-IN2TINCT.md || true)
# Cards the lab claims in its own words (docs/bridge/CLAIMS.tsv), counted whether or not the row's state word says
# `recorded`. A card the solver says it took IS taken; a return directory we cannot find does not undo its words.
CLAIMED_N=0
if [ -f docs/bridge/CLAIMS.tsv ]; then
  for cid in $(awk -F'\t' '!/^#/{print $1}' docs/bridge/CLAIMS.tsv); do
    if grep -q "^| $cid |" QUEUE-IN2TINCT.md; then CLAIMED_N=$((CLAIMED_N + 1)); echo "claimed $cid"; fi
  done
fi
echo "claimed=$CLAIMED_N landed-on-main=$LANDED_ON_MAIN mislabelled=$MISLABELLED not-on-main=$NOT_LANDED recorded=$CUT taken=$TAKEN recorded-but-unrun=$OPEN_SILENT stale=$STALE"

