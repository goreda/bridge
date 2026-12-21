# implement-geometry-refusal-names-its-reason

Project: gorav. Kind: change.
Base: gorav 052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd

These are text arms: Metal runs on macOS and the desk runs Linux, so nothing here executes the renderer. The checks read the two
source files the card names; the lab's own run is the witness for behaviour.

Checks: the pinned baseline answers 4 checks (fail=0); the patched bytes answer 7 checks (fail=0); 4 red arms:

- `refusal-not-counted` (payload) -> `the-refusal-is-counted`, `the-count-is-under-the-lock`
- `field-not-in-counters` (payload) -> `the-counters-struct-carries-the-field`
- `present-counter-reused` (payload) -> `the-refusal-is-counted`, `the-count-is-under-the-lock`, `the-counts-this-card-leaves-alone`
- `every-error-is-a-geometry-refusal` (payload) -> `the-refusal-is-counted`, `the-count-is-under-the-lock`, `another-error-still-returns-false`

An arm passes only when the checks it breaks are exactly the ones its row names.
The claim's fields are listed in `files/claim-fields.txt` and rule 177's gate proves the checker reads every one of them.

These numbers are copied from `bash run.sh`'s own output when this README is generated; they are never written by hand.
