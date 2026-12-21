# implement-mail-failure-keeps-its-own-answer

Project: middots. Kind: change.
Base: middots 6db9794

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 6 checks (fail=0); 2 red arms:

- `guard-is-removed` (text) -> `a-non-json-error-keeps-its-status`
- `silence-loses-its-status` (payload) -> `silence-is-still-silence`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
