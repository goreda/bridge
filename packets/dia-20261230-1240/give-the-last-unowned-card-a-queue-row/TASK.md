# give-the-last-unowned-card-a-queue-row - one card says cut and sits on no queue

Block dia-20261230-1240, cut by the croupier on 2026-12-30 at 12:40 +03; card `give-the-last-unowned-card-a-queue-row`. Module: bridge desk. Size S1. integrator: desk
target tree: `goreda/bridge`
toolchain: python3, the bridge's own tools
result line: `LAST_UNOWNED_OK unowned=<n> card=<id> queue=<file>`
runnable: yes - it runs the ownership gate and reads the one card it names

**The one sentence this card exists for.** One card in the dispatch says `cut` and has no table row in any of the
three queue files: `implement-a-return-reaches-custody-on-arrival`. It is not a list of twenty; twenty was a parser's
arithmetic, and after the parser learned the three dialects the list is one card long.

## The measurement

`tools/check-a-cut-has-an-owner.py`, at the dispatch blob it pins: cut with no queue row across all three queue files is
1, and the card is named. The same gate reads the queue files in their own three dialects - no padding, backticked state,
backticked card name - so this number does not depend on how a file was typed.

## What this card asks for, and what it does not

This is a routing decision, not a measurement. The card either gains a table row in the queue of the lab that will work
it, with the reason it is there, or it is withdrawn with the reason it will not be worked. What it may not do is stay as
it is: a card that says cut and sits on no queue is a card the desk has already decided to forget.

The card does not choose the lab. The desk does not own product work; the lab that takes it writes its own row, and the
row carries the reason so that a reader six months from now can see why the card is there.

## Acceptance

(a1) The ownership gate reports zero unowned cards for the word `cut`, or the card's row explains why it remains.
(a2) The row is written in the queue file's own dialect; the three files are not unified for this card. Teaching one
     parser three dialects was the fix; teaching three files one dialect is three hands' work and the next hand brings a
     fourth.
(a3) The row carries a reason with a date, so that the queue is a record and not a list.
(b) If the card is withdrawn instead, the withdrawal names why, and the ownership gate's count drops for that reason.

## Instrument

`bash run.sh` from the packet root: it runs the ownership gate and prints the unowned count and the card it names.

## Landing condition

Additive: one queue row, or one withdrawal with a reason. No gate is changed by this card.
