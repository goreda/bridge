# make-a-cut-status-carry-its-queue-row - a row that says cut and sits on no queue is a card nobody owns

Block dia-20261230-1216, cut by the croupier on 2026-12-30 at 12:16 +03; card `make-a-cut-status-carry-its-queue-row`. Module: bridge desk. Size S3. integrator: desk
target tree: `goreda/bridge`
toolchain: python3, the bridge's own tools
result line: `CUT_QUEUE_ROW_OK cut_rows=<n> unowned=<n> baseline=<n> new=0 cleared=<n>`
runnable: yes - it reads the dispatch column and the desk queue, and compares the difference with a baseline

**The one sentence this card exists for.** Twelve rows say `cut`; five of them name a packet at HEAD and appear on no desk
queue row, so the queue printed `pending=1` while five cut cards stood unowned.

## What was measured, and how

- `docs/DISPATCH.tsv` holds 12 rows whose status is `cut`.
- `QUEUE-DESK.md` carries 24 card ids in the first column of its rows.
- The difference, measured at 2026-12-30 12:16 +03 in this tree: 5 cards. They are named in
  `files/unowned-cut-baseline.txt`, which is the baseline this card carries.
- `tools/queue-state.py` reads the queue rows, not the status column, which is why the queue count did not move when those
  five were cut. That is not a defect in `queue-state.py`: a queue is a queue. The defect is that nothing compared the two.

## What this card asks for, and what it must not do

A gate that scans every `cut` row in the tree, history included, and names by card id each one that has no queue row. The
five already in the tree are the baseline: they are printed as a non-failing number with their date, the way the pin
carriage debt is, and they may only fall. A new unowned `cut` refuses the push, by name.

This is the pattern the locator ceiling and the pin carriage debt already use: a number that only goes down, so that a
history of debt does not turn every push red and a new instance cannot be ignored.

## Acceptance

(a1) The gate reads the status column and the queue rows, and prints both populations - `cut_rows=<n>` and `queued=<n>` -
     because a difference between two counters is never one number.
(a2) Each unowned `cut` row is printed by card id. A bare count does not satisfy this card: the point is to know which card
     is unowned, not how many.
(a3) The baseline is a file of card ids, not a number. A number would let a cleared card hide a new one; an id list cannot.
(a4) A card on the baseline that has since gained a queue row is printed as `cleared=` and drops out of the next baseline.
     This card does not require the baseline file to be rewritten by the gate; it requires the gate to say the number.
(b) The gate refuses only on growth. The five baseline cards never turn a push red.

## Instrument

`bash run.sh` from the packet root: it reads the dispatch column and the queue, prints the unowned card ids, compares them
with `files/unowned-cut-baseline.txt`, and prints the result line.

## Landing condition

Additive: one gate, its baseline file, and its line in the push. No row's status is changed by this card, and no queue row
is invented for a card whose packet nobody owns.
