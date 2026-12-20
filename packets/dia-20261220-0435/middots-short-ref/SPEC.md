# middots-short-ref
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: middots. One claim: The `short:` field MAIN-SHA.txt prints is the prefix of the capture ref printed beside it.

## The gap

The short ref is what every middots packet and card quotes in place of the 40-hex ref. It is a hand-written field: the capture ref is line 1 and the short field is line 2, and nothing compares them, so a capture re-taken with a new ref leaves a short ref that names a different commit, and every card quoting it inherits the wrong one.

## The line order, as the file has it

Line 1 is the capture ref, `middots lane at capture: 6db97946cd9b8c7259b32967a625376397b3632c`. Line 2 is the short field, `short: 6db9794`, which is the first seven characters of line 1. An earlier revision of this card described the two lines the other way round; the tree has never had it that way.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `SHORT_OK`, exit 0
- Red: `short: 6db9795` in a copy that is green first -> `short mismatch 6db9795 vs capture 6db97946cd9b`, `SHORT_FAIL`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Pin candidate

- `snapshots/middots-lane1-6db9794/MAIN-SHA.txt:2` anchor `short: 6db9794` - the short field itself, on the line after the capture ref it must prefix
- `snapshots/middots-lane1-6db9794/MAIN-SHA.txt:1` anchor `middots lane at capture: 6db97946cd9b8c7259b32967a625376397b3632c` - the capture ref, line 1: the short field on line 2 must be its first seven characters

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
