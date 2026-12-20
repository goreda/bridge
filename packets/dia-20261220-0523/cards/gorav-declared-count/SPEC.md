# gorav-declared-count

Project: gorav. Kind: guard.

One claim: MAIN-SHA.txt declares 102 files under Sources/GorAVPlaybackCore, the tree holds 102, and the five module counts sum to the 149 files the same file declares in total.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The pin

- `MAIN-SHA.txt:12` - `Sources/GorAVPlaybackCore     102 files`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COUNTS_OK 102 = 102, total 149`, exit 0.
- Red: the claim moved in a copy that is green first -> `COUNTS_FAIL 102 = 103, total 149`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

The counts are file counts on the captured tree; that the tree is the product's build input is not measured here.
