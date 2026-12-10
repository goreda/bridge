# in2-168 SubtitleTypography: sub-scale drives the rendered cue size, clamped

Issued by goreda 2026-12-10 11:45 +03, block dia-20261210-1150 B4. Base: goreda/gorav main b2521a2 (LEDGER read at that commit). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

LEDGER row: `PROP-sub-scale` (state none in the 61-row M1 gate set), "mpv property sub-scale"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-track-tests` (exists on gorav main; add cases there, no new target needed).

Item: `Sources/GorAVSubtitles/SubtitleTypography.swift` today has `SubtitleTypography.defaultScale`, `minScale`, `maxScale`, `adjustedScale` and `renderedFontSize`, but no path from the mpv property `sub-scale` to them. Add that path: a scale value (1.0 = the configured base size) that `adjustedScale` clamps into `minScale...maxScale` and that `renderedFontSize` applies, so a caller setting 1.5 gets 1.5x and a caller setting 0.01 or 100 gets the clamp, not a crash.

Done: `swift build` and `swift run subtitle-track-tests` on Linux, with the cases below, and the existing cases in that target unchanged and still passing. Paste the log.

Rules: touch only `Sources/GorAVSubtitles/SubtitleTypography.swift` and `Sources/subtitle-track-tests/main.swift`. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these two, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-168/ with the whole changed file, the test or host, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
