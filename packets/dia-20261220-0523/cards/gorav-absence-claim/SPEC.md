# gorav-absence-claim

Project: gorav. Kind: guard.

One claim: MAIN-SHA.txt declares `commitFrameOutcome` and `LookDecodeRefusal` absent, and none of the 149 files under Sources names either of them.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `MAIN-SHA.txt:35` - `commitFrameOutcome: absent. LookDecodeRefusal: absent.`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `ABSENCE_OK 0 hits in 149 files`, exit 0.
- Red: the claim moved in a copy that is green first -> `present commitFrameOutcome in Sources/GorAVCore/Boundary.swift`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Absence holds in the 149 files under Sources and only there; a name added later in the product tree would not be seen by this card. A file the checker cannot read is a scope failure, so the search and its denominator are the same 149 files: no file is skipped from the search while staying in the count.
