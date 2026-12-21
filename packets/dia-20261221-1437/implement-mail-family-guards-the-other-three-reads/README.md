# implement-mail-family-guards-the-other-three-reads

Project: middots. Kind: change.
Base: middots 6db9794

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 21 checks (fail=0); 3 red arms:

- `config-trusts-any-shape` (payload) -> `the-config-read-checks-the-shape`, `a-null-config-is-unavailable`, `an-array-config-is-unavailable`
- `consume-parse-is-unguarded` (payload) -> `the-consume-read-checks-the-shape`, `a-non-json-consume-keeps-its-status`, `a-200-non-json-consume-is-not-a-success`, `a-null-consume-body-is-not-a-success`, `an-array-consume-body-is-not-a-success`
- `join-drops-the-status` (payload) -> `a-non-json-join-keeps-its-status`, `a-null-join-body-keeps-its-status`, `an-array-join-body-keeps-its-status`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
