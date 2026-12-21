# implement-interval-walk-starts-at-the-window-edge

Project: gorav. Kind: change.
Base: gorav 052d96f6f

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 7 checks (fail=0); 3 red arms:

- `walk-breaks-before-keeping` (text) -> `the-straddler-is-kept-once`
- `budget-starts-at-zero` (payload) -> `the-gap-to-now-is-in-the-budget`
- `gap-guard-removed` (payload) -> `a-full-window-gap-keeps-nothing`

An arm passes only when the checks it breaks are exactly the ones its row names.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.

`bash run.sh` runs the baseline, the green fixture and the arms; its last line is the receipt line.
