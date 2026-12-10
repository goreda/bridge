# 1ns-210 SubtitleController: the secondary id, and selecting secondary leaves primary untouched

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `PROP-secondary-sid` (state none in the M1 gate set), "mpv property secondary-sid"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (exists on gorav main; add cases to `SubtitleControllerTests.swift`, no new target needed).

Correction 2026-12-10 13:52, answering the lab's clarification of 13:15. Reset scope: `SubtitleController.reset()` keeps the primary track loaded ("mpv sub-reset semantics: the current external file remains the selected one", `Sources/GorAVSubtitles/SubtitleController.swift`), clears the secondary, zeroes both delays and restores both slots' visibility. So the read paths report what remains in the slot:
- primary after `reset()`: its id is still reported (not -1), and its active cue end is still reported when a cue covers the time;
- secondary after `reset()`: -1, and nil for its cue, because reset unloads it;
- -1 and nil only for an empty, hidden or uncovered slot.

The Done lines are corrected below; the B12/B13 checks that pin the primary surviving reset are right and stay unchanged. No other part of the card changes.

Item:
- The same id read path for the secondary slot, in the form the `secondary-sid` property reports.
- The invariant this card exists for: `selectSecondary` must not change the primary's id, delay, visibility or active cue, and the two slots may hold the same content with independent identities.

Done: on Linux, `swift build` and `swift run subtitle-controller-tests` both green with cases: secondary -1 before selection; non-negative after `selectSecondary`; the primary id, delay, visibility and active cue are identical before and after; both slots on the same content report the same id and still behave independently; after `reset()` the secondary reports -1 while the primary keeps its id. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleController.swift`, `Sources/subtitle-tests/SubtitleControllerTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-210/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
