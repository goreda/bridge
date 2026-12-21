# implement-push-refusal-names-why-it-did-not-land

Project: middots. Kind: change.
Base: middots 6db9794

Recut 4: `ack` is its own signal, set only by a valid ACK whose local confirm path completed, carried apart from settlement; the button says the save landed only for `ack && unsent`, and the leave guard stays strict. Each non-ACK class - a 200 carrying HTML, a 200 with a wrong rev, a save that could not be recorded after the response - is driven through the real button and shown not to say landed, with zero leaves; a 201 ACK with a newer change pending is driven through it too and does say landed.

Checks: the pinned baseline answers 3 checks (fail=0); the patched bytes answer 37 checks (fail=0), 33 running code and 4 reading source text; 9 red arms:

- `fixed` (green) -> 1 of 37: `-`
- `parse-is-unguarded` (payload) -> 2 of 37: `the-push-parse-is-guarded`, `a-500-with-a-broken-body-keeps-its-status`
- `refusal-drops-the-status` (payload) -> 6 of 37: `the-push-answer-carries-a-status`, `a-500-with-a-broken-body-keeps-its-status`, `a-service-refusal-keeps-its-own-message`, `a-409-with-a-null-state-is-a-refusal`, `a-409-with-a-state-that-is-not-a-record-is-a-refusal`, `a-409-with-a-broken-body-is-a-refusal`
- `button-leaves-twice` (payload) -> 3 of 37: `the-button-does-not-call-leave-itself`, `a-settled-push-leaves-once`, `a-settled-201-leaves-once`
- `note-ignores-the-status` (payload) -> 6 of 37: `a-500-refusal-names-its-status-and-does-not-leave`, `a-merge-shows-another-device`, `a-200-with-a-broken-body-does-not-say-landed`, `a-200-whose-rev-is-not-an-integer-does-not-say-landed`, `an-error-after-the-response-does-not-say-landed`, `a-201-ack-with-a-newer-change-says-landed`
- `silence-on-a-response` (payload) -> 2 of 37: `a-response-that-arrived-is-not-silence`, `an-error-after-the-response-is-not-an-ack`
- `landed-named-as-refused` (payload) -> 3 of 37: `a-save-that-landed-with-a-newer-change-says-so`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-push-with-a-later-change-does-not-leave`
- `not-ready-named-as-sign-in` (payload) -> 1 of 37: `a-not-ready-push-says-not-ready`
- `lands-and-leaves-anyway` (payload) -> 3 of 37: `a-save-that-landed-with-a-newer-change-says-so`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-push-with-a-later-change-does-not-leave`
- `status-read-as-ack` (payload) -> 5 of 37: `a-200-with-a-broken-body-does-not-say-landed`, `a-200-whose-rev-is-not-an-integer-does-not-say-landed`, `an-error-after-the-response-does-not-say-landed`, `a-201-ack-with-a-newer-change-says-landed`, `a-settled-201-leaves-once`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
