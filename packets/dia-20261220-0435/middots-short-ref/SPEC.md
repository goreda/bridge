# middots-short-ref

Project: middots. One claim: The `short:` field MAIN-SHA.txt prints is the prefix of the capture ref printed beside it.

## The gap

The short ref is what every middots packet and card quotes in place of the 40-hex ref. It is a hand-written field: the two values sit three lines apart and nothing compares them, so a capture re-taken with a new ref leaves a short ref that names a different commit, and every card quoting it inherits the wrong one.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `SHORT_OK`, exit 0
- Red: `short: 6db9795` in a copy that is green first -> `short mismatch 6db9795 vs capture 6db97946cd9b`, `SHORT_FAIL`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Pin candidate

- `snapshots/middots-lane1-6db9794/MAIN-SHA.txt:2` anchor `short: 6db9794` - the short field itself, three lines above the capture ref it must prefix

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
