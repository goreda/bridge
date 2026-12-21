# implement-mail-family-guards-the-other-three-reads

Project: middots. Kind: change.
Base: middots 6db9794

Recut 2: the caller is measured where it breaks (`join`'s own answer carries the config refusal, and still sends no `/join`
request), a non-ok consume body with no message yields a defined one, and the summary sentence points at the 404/429 exception.

Checks: the pinned baseline answers 6 checks (fail=0); the patched bytes answer 30 checks (fail=0); 4 red arms:

- `config-trusts-any-shape` (payload) -> 3 of 30: `the-config-read-checks-the-shape`, `a-null-config-is-unavailable`, `an-array-config-is-unavailable`
- `consume-parse-is-unguarded` (payload) -> 7 of 30: `the-consume-read-checks-the-shape`, `a-non-json-consume-keeps-its-status`, `a-200-non-json-consume-is-not-a-success`, `a-null-consume-body-is-not-a-success`, `an-array-consume-body-is-not-a-success`, `a-consume-error-keeps-its-service-message`, `a-consume-error-without-a-message-names-the-status`
- `join-drops-the-status` (payload) -> 3 of 30: `a-non-json-join-keeps-its-status-and-says-answered`, `a-null-join-body-keeps-its-status`, `an-array-join-body-keeps-its-status`
- `join-collapses-the-config-refusal` (payload) -> 4 of 30: `the-join-answer-carries-the-config-status`, `a-config-refusal-reaches-the-join-answer`, `a-broken-config-reaches-the-join-answer`, `a-join-whose-config-never-answered-is-silence`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
