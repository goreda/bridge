# 1ns-211 SubtitleController: the end time of the active cue

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `PROP-sub-end` (state none in the M1 gate set), "mpv property sub-end"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (exists on gorav main; add cases to `SubtitleControllerTests.swift`, no new target needed).

Correction 2026-12-10 13:52, answering the lab's clarification of 13:15. Reset scope: `SubtitleController.reset()` keeps the primary track loaded ("mpv sub-reset semantics: the current external file remains the selected one", `Sources/GorAVSubtitles/SubtitleController.swift`), clears the secondary, zeroes both delays and restores both slots' visibility. So the read paths report what remains in the slot:
- primary after `reset()`: its id is still reported (not -1), and its active cue end is still reported when a cue covers the time;
- secondary after `reset()`: -1, and nil for its cue, because reset unloads it;
- -1 and nil only for an empty, hidden or uncovered slot.

The Done lines are corrected below; the B12/B13 checks that pin the primary surviving reset are right and stay unchanged. No other part of the card changes.

Item:
- Add a read path that returns the end seconds of the cue `activeCue(at:slot:)` returns, nil exactly when that is nil.
- A cue is not active at its own end instant (the existing `contains` rule decides this; do not restate it, call it).
- With a slot delay the reported end moves by the same delay. After `reset()` it is nil.

Done: on Linux, `swift build` and `swift run subtitle-controller-tests` both green with cases: cue active in the middle; nil at the cue's end instant; nil with no cue; the delay case (delay +0.5 moves the end by 0.5); both slots; after `reset()` the primary's end is still reported when a cue covers the time, and the secondary's is nil. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleController.swift`, `Sources/GorAVSubtitles/SubtitleCue.swift`, `Sources/subtitle-tests/SubtitleControllerTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-211/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
