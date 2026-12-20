# gorav-look-count

Project: gorav. Kind: guard.

One claim: The declared count in LookParameters.swift equals the number of `LookParameter(name:` marker lines in the same file: `count = 127` and 127 marker lines. Membership of a table is UNPROVEN: this card counts marker lines, and a marker line is not proof that an entry is registered.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `Sources/GorAVPlaybackCore/LookParameters.swift:52` - `public static let count = 127`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COUNT_OK 127 = 127`, exit 0.
- Red: the claim moved in a copy that is green first -> `COUNT_FAIL 127 = 126`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Membership is UNPROVEN: the card counts `LookParameter(name:` marker lines in one file and does not show that the markers are registered anywhere or that the list is reachable at runtime.
