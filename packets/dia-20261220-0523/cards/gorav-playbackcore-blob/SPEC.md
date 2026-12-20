# gorav-playbackcore-blob

Project: gorav. Kind: guard.

One claim: MAIN-SHA.txt names PlaybackCore.swift's blob, size and line count, and all three recompute from the captured file: blob f257ee4d, 91,489 B, 1,690 lines.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The pin

- `MAIN-SHA.txt:29` - `Sources/GorAVPlaybackCore/PlaybackCore.swift  blob f257ee4d22651979548e199d3081aa14f2695edd,`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `BLOB_OK f257ee4d 91489 B 1690 lines`, exit 0.
- Red: the claim moved in a copy that is green first -> `BLOB_FAIL`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

The blob, size and line count recompute from the captured file; that the captured file is the delivered one is not measured here.
