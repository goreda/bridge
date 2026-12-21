# implement-unreadable-status-is-not-nothing-held

Project: middots. Kind: change.
Base: middots 6db9794

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 6 checks (fail=0); 2 red arms:

- `scope-failure-is-ignored` (text) -> `a-failed-digest-is-flagged`
- `logged-out-is-broken` (payload) -> `a-logged-out-page-stays-quiet`

An arm passes only when the checks it breaks are exactly the ones its row names.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.

`bash run.sh` runs the baseline, the green fixture and the arms; its last line is the receipt line.
