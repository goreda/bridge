# implement-aspect-fit-publishes-one-fit

Project: gorav. Kind: change (preparation, rule 172).
Base: gorav 052d96f6f

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 7 checks (fail=0); 2 red arms:

- `leftover-goes-left` (text) -> `the-leftover-goes-right-and-bottom`
- `scale-is-the-unrounded-fit` (payload) -> `both-descriptions-come-from-one-rounding`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
