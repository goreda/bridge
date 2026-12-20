# gorav-look-count

Project: gorav. Kind: guard.

One claim: The declared count in LookParameters.swift equals the number of entries in the table beside it: `count = 127` and 127 `LookParameter(name:` entries.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The pin

- `Sources/GorAVPlaybackCore/LookParameters.swift:52` - `public static let count = 127`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `COUNT_OK 127 = 127`, exit 0.
- Red: the claim moved in a copy that is green first -> `COUNT_FAIL 127 = 126`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

That the 127 entries are the right entries is not measured; only that the declared count equals the number of entries.
