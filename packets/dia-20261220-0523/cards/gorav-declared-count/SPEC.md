# gorav-declared-count

Project: gorav. Kind: guard.

One claim: MAIN-SHA.txt declares 102 files under Sources/GorAVPlaybackCore and the directory holds 102 on disk. The other four module counts and the 149-file total are UNPROVEN here: this card counts one directory.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `MAIN-SHA.txt:12` - `Sources/GorAVPlaybackCore     102 files`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COUNTS_OK 102 = 102`, exit 0.
- Red: the claim moved in a copy that is green first -> `COUNTS_FAIL 102 = 103`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Only the GorAVPlaybackCore count is measured, as a disk count on the captured tree. The other four module counts, their sum and the 149-file total are UNPROVEN in this card, and that the captured tree is the product's build input is not measured either.
