# implement-unreadable-401-reaches-the-handler

Project: middots. Kind: change.
Base: middots 6db9794

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 6 checks (fail=0); 2 red arms, each isolating exactly one check:

- `scope-failure-is-empty` (text) -> `an-unreadable-scope-reaches-the-handler`
- `read-failure-is-empty` (payload) -> `a-failed-read-reaches-the-handler`

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.

`bash run.sh` runs the baseline, the green fixture and the arms; its last line is the receipt line.
