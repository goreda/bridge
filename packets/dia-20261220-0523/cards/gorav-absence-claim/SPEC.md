# gorav-absence-claim

Project: gorav. Kind: guard.

One claim: MAIN-SHA.txt declares `commitFrameOutcome` and `LookDecodeRefusal` absent, and no captured file names either of them.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The pin

- `MAIN-SHA.txt:35` - `commitFrameOutcome: absent. LookDecodeRefusal: absent.`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `ABSENCE_OK 0 hits in 149 files`, exit 0.
- Red: the claim moved in a copy that is green first -> `present commitFrameOutcome in Sources/GorAVCore/Boundary.swift`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Absence holds in the 150 captured files and only there; a name added later in the product tree would not be seen by this card.
