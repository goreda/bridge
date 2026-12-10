# in2-175 SubtitleTypography: the outline grows the block rect on every side

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-border-size` (state none in the M1 gate set), "mpv.conf [global] sub-border-size=0.5"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-track-tests` (exists on gorav main; add cases to `SubtitleTrackTests.swift`, no new target needed).

Item:
- An outline operation on `SubtitleBlockRect` that grows the rect by the border size on all four sides (the row's 0.5).
- `SubtitlePositionBounds.propose` must use the outlined rect, so the outline itself never leaves the safe rectangle.
- Negative or non-finite border size is a typed refusal. Take the unit from the mpv manual and cite the section in a comment; if the manual leaves it ambiguous, return BLOCKED_INPUT naming the key instead of choosing a unit.

Done: on Linux, `swift build` and `swift run subtitle-track-tests` both green with cases: growth by 0.5 on each side; placement with the outlined rect stays inside safe at the bottom edge; refusal for negative and for NaN; existing cases unchanged. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleTypography.swift`, `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-175/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
