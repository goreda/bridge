# in2-170 SubtitleTypography: sub-start returns the active cue's start time

Issued by goreda 2026-12-10 11:45 +03, block dia-20261210-1150 B4. Base: goreda/gorav main b2521a2 (LEDGER read at that commit). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150.

LEDGER row: `PROP-sub-start` (state none in the 61-row M1 gate set), "mpv property sub-start"; gor call site from the LEDGER row.

Test target: `Sources/cue-output-tests` (exists on gorav main; add cases there, no new target needed).

Item: The property `sub-start` has no established implementation. Add the read path over the cue output: at a given presentation time the product answers the start of the cue that is on screen, and nothing when no cue is on screen (no invented zero). `Sources/GorAVSubtitles/SubtitleCueOutput.swift` holds the cue output; the timing type is in `Sources/GorAVSubtitles/SubtitleCue.swift`.

Done: `swift build` and `swift run cue-output-tests` on Linux, with the cases below, and the existing cases in that target unchanged and still passing. Paste the log.

Rules: touch only `Sources/GorAVSubtitles/SubtitleCueOutput.swift` and `Sources/cue-output-tests/main.swift`. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these two, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-170/ with the whole changed file, the test or host, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux.
