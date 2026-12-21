# implement-write-failure-reaches-its-reader

Project: middots. Kind: change.
Base: middots 6db9794

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 7 checks (fail=0); 3 red arms:

- `reason-never-published` (text) -> `unavailable-is-not-quota`
- `reason-wrong-value` (payload) -> `numeric-code-is-quota`, `quota-is-reported-as-quota`
- `numeric-codes-are-unavailable` (payload) -> `numeric-code-is-quota`

An arm passes only when the checks it breaks are exactly the ones its row names.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.

`bash run.sh` runs the baseline, the green fixture and the arms; its last line is the receipt line.
