# middots-manifest-row

Project: middots. Kind: guard.

One claim: The FILES.tsv row for app.js describes the file: its lines column is the file's line count, its bytes column is the file's size, and its git_blob is the sha1 of the file's blob.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `FILES.tsv:3` - `app.js`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `ROW_OK 8/8 rows recomputed`, exit 0.
- Red: the claim moved in a copy that is green first -> `ROW_FAIL 7/8 rows recomputed`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

The row is recomputed from the captured bytes only; that the captured bytes are what the lane serves is not measured here.
