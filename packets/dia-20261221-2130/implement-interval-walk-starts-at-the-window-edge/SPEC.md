# implement-interval-walk-starts-at-the-window-edge

Project: gorav. Kind: change.
Base: gorav ed616158

One claim, scoped to this walk: `expire(now:)` measures its interval window back from now - the budget starts with the
gap between the newest completion and now, a gap of a full window keeps nothing, and the interval that straddles the
edge is kept once and put back in its original order. This walk does not begin at `firstCompleted`, and its own
boundary is the budget comparison rather than a cutoff clock; a cutoff clock stays in the file for the pts-delta
filter that card 1352 landed, and that is its region, not this one.

## Why this is a recut, and what changed

The 1355 cut was written against the pre-landing file. Cards 1352 and 1353 landed on gorav, and on the landed tree
three harnesses each reported one failure, all from absolute wording rather than from the code: this card said no
cutoff clock is left in the file (1352 leaves one for the pts filter), and 1352 and 1353 each said the interval walk
is unchanged (this card rewrites it). The recut keeps one behaviour and narrows three claims:

- this card: the walk's own boundary is not a cutoff, and a cutoff clock may remain for the pts filter;
- 1352: its pts rule holds whatever walk the file carries, and it no longer claims the walk;
- 1353: its two printed lines keep their own counts, and it no longer claims the expiry body.

`files/harness/` carries the three harnesses with those scopes, and `files/check.py` runs them on the same tree.

## The base bytes

The base bytes were read from gorav `ed616158` and are byte-identical to the file there: sha256
`3e4fdcc6332baa32511edb05b14016b2164943d2fdb413ee369e3989b9fad98f`, 6772 bytes, and `diff` against the live tree at that commit is empty. `files/pins.tsv` names the commit and the
digest. A lab that finds the tree moved from `ed616158` says so before applying anything, and the card is re-cut on the
tree's own bytes.

## What this packet checks, and what it does not

Nine checks: the ten carried files against their pins; the defect present in the base (the interval-walk harness in
baseline mode, 4 of 4); the candidate through each of the three harnesses (7, 6 and 6 checks, none red); three arms
that each break their own harness's named checks (5 of 7, 2 of 6, 2 of 6) and leave the other two harnesses green.

The checks read the walk's own shape as text. The printed FRAME-INTERVAL line's survival across expiries is the
lab's Swift run, named as the product acceptance below; the product is NOT_RUN here.

## Product acceptance (NOT_RUN)

- After a full window passes with no new completion, the FRAME-INTERVAL line carries no interval from before the gap.
- The interval that straddles the window edge is counted once, and the samples keep their order.
- The pts-delta filter that 1352 landed still drops a delta by the completion time it was accepted at.
- The FRAME-WORK line still prints its own sample count, as 1353 landed it.

## The claim's fields

`files/claim-fields.txt` names the fields this claim turns on - `interval-walk`, `cadence-window`, `work-line`,
`patched`, `baseline` - and `files/check.py` reads each of them as it drives the three harnesses over the carried
bytes.

**Deliverable.** One patch, `implement-interval-walk-starts-at-the-window-edge.patch`, applicable to the base above,
carrying the walk change, the acceptance tests named above, and exactly one LEDGER row.

**What this image is.** A changed candidate, with its base: the packet carries the landed file as it stands at
`ed616158` (byte-identical, sha256 in `files/pins.tsv`) and the candidate that rewrites the walk, the three harnesses scoped to their own regions, and three red arms. The product is
NOT_RUN.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `ed616158`, the acceptance tests named above, and one LEDGER row.
