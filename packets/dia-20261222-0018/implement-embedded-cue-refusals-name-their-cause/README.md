# implement-embedded-cue-refusals-name-their-cause

Project: gorav. Kind: implement.
Base: gorav 1351be55

`parseASS` answers four payload refusals and one parser refusal with the same `nil`. This card gives each its own case
in `ASSRefusal`, makes `parseASS` answer a `Result`, and adds `assRefusal(payload:)` so a caller can read the cause
without parsing. The public entry point `cues(payload:pts:duration:)` keeps its shipped behaviour: a refusal is still
`[]`.

The desk's candidate is a reference, not the lab's patch. The witness needs the module's own surfaces -
`SubtitleController.Slot`, `SubtitleController.CueIdentity`, `CueOutputEvent`, `SubtitleCue`, and `ASSParser`'s
`parse`/`splitFields` - so the lab compiles it against its own stub set. Desk wrapper, module build and product runtime
are NOT_RUN here.

Checks: 6 (`bash run.sh`). Fields the claim turns on: `ASSRefusal`, `assRefusal`, and the four payload refusal cases -
`files/claim-fields.txt`, read by `files/check.py`.
