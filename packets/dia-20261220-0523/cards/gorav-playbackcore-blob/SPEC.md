# gorav-playbackcore-blob

Project: gorav. Kind: guard.

One claim: The first blob record MAIN-SHA.txt carries for PlaybackCore.swift matches the captured file: blob f257ee4d, 91,489 B, 1,690 lines. Only this first record is read; any later record for the same file, the full ref and the file's origin are UNPROVEN.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `MAIN-SHA.txt:29` - `Sources/GorAVPlaybackCore/PlaybackCore.swift  blob f257ee4d22651979548e199d3081aa14f2695edd,`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `BLOB_OK f257ee4d 91489 B 1690 lines`, exit 0.
- Red: the claim moved in a copy that is green first -> `BLOB_FAIL`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Only the first blob record is read, and the negative arm moves size and blob together, so a change that moved one of the three alone is not exercised. The full 40-character ref, the file's origin and any later record for the same file are UNPROVEN; that the captured file is the delivered one is not measured here.
