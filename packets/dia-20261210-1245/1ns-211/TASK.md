# 1ns-211 SubtitleController: the end time of the active cue

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `PROP-sub-end` (state none in the M1 gate set), "mpv property sub-end"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-controller-tests` (exists on gorav main; add cases to `SubtitleControllerTests.swift`, no new target needed).

Item:
- Add a read path that returns the end seconds of the cue `activeCue(at:slot:)` returns, nil exactly when that is nil.
- A cue is not active at its own end instant (the existing `contains` rule decides this; do not restate it, call it).
- With a slot delay the reported end moves by the same delay. After `reset()` it is nil.

Done: on Linux, `swift build` and `swift run subtitle-controller-tests` both green with cases: cue active in the middle; nil at the cue's end instant; nil with no cue; the delay case (delay +0.5 moves the end by 0.5); both slots; nil after reset. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleController.swift`, `Sources/GorAVSubtitles/SubtitleCue.swift`, `Sources/subtitle-tests/SubtitleControllerTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-211/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
