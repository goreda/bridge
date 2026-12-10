# in2-178 SubtitleTypography: a positive gauss radius with no blur radius changes nothing

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-gauss` (state none in the M1 gate set), "mpv.conf [global] sub-gauss=0"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-track-tests` (exists on gorav main; add cases to `SubtitleTrackTests.swift`, no new target needed).

Item:
- The gauss radius is validated by the same pair type and the same function as in2-177; if that type is not in the tree yet, add it once here and say so in the report.
- The rule this card adds: a positive gauss radius with blur 0 has no effect and reports effective blur 0. Do not add a second validation or a second effective-blur rule.

Done: on Linux, `swift build` and `swift run subtitle-track-tests` both green with cases: gauss>0 with blur=0 gives effective 0; gauss 0 with blur 0 gives 0; refusal for negative and NaN; the function used is the same one in2-177 names. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleTypography.swift`, `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-178/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
