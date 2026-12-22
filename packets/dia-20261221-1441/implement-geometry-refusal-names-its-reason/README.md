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

## Correction, 2026-12-22: the run was never dispatched, so the witness is unmeasured

This card closed on the line "the runner has been offline since 07:01Z, the run is queued - so this card is closing, the run is tracked separately". That line is withdrawn.

- `mac-metal-geometry-witness` (workflow id 462886425) has no runs at all: `total_count` 0 for every status, checked 2026-12-22 22:33 +03 against the workflow's own run list. A queued job is a run with status `queued`, and it shows in that list even while the runner is offline. There is no such row, so nothing was dispatched and nothing is waiting.
- The witness is therefore **unmeasured**, not pending. Everything else in this card stands: the refusal site (`MetalRenderer.swift:2268` catching the throw from `StagePass.swift:135`), the CLI's geometry-refusal section, the design notes, and the `geometryRefusals` / `geometryRejections` distinction are untouched by the run status being wrong.
- The check should have been: **list the runs, not the queue.** "Queued" is a state a run can be in; it is not a state a card can be in without a run. A dispatch refused before it becomes a run leaves no trace anywhere, which is exactly how this card could close on nothing.
- Do not dispatch one to settle this now: 1441's runtime entry point is being redefined on 2026-12-23, so a witness run today would measure a surface about to change. When it is dispatched, the record to write is the run id and its log, not a queue position.
