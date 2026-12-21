# implement-interval-walk-starts-at-the-window-edge

Project: gorav. Kind: change.
Base: gorav ed616158

Recut of card 1355 on the landed tree: the interval walk is measured back from now, its own boundary is the budget
comparison rather than a cutoff clock, and the cutoff clock that card 1352 landed for the pts-delta filter stays.
The three harnesses of cards 1352, 1353 and 1355 travel here with their claims scoped to their own regions and run
on the same tree: 7, 6 and 6 checks, none red.

**This image is a changed candidate with its base.** The base bytes were read from gorav `ed616158` and are
byte-identical to the file there (sha256 `3e4fdcc6332baa32511edb05b14016b2164943d2fdb413ee369e3989b9fad98f`, 6772 bytes); the pins name the commit and the
digest. The product is NOT_RUN.

Checks: 9, all green (`bash run.sh`). Fields the claim turns on are in `files/claim-fields.txt`.
