# in2-176 SubtitleTypography: the shadow rect is displaced, not grown

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-shadow-offset` (state none in the M1 gate set), "mpv.conf [global] sub-shadow-offset=0.3"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-track-tests` (exists on gorav main; add cases to `SubtitleTrackTests.swift`, no new target needed).

Item:
- A shadow operation on `SubtitleBlockRect` that displaces the rect by the offset (the row's 0.3) in the direction the manual names, keeping width and height unchanged.
- Placement must keep both the block and its shadow inside the safe rectangle. Negative or non-finite offset is a typed refusal. Same manual rule as in2-175: cite the section, or return BLOCKED_INPUT.

Done: on Linux, `swift build` and `swift run subtitle-track-tests` both green with cases: displacement on x and on y; the shadow stays inside safe at the bottom and right edges; refusal for negative and NaN; existing cases unchanged. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleTypography.swift`, `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-176/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
