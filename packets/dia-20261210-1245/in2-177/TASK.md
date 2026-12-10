# in2-177 SubtitleTypography: the blur radius and the gauss gate that makes it effective

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-blur` (state none in the M1 gate set), "mpv.conf [global] sub-blur=0.2"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-track-tests` (exists on gorav main; add cases to `SubtitleTrackTests.swift`, no new target needed).

Item:
- A value type carrying the blur radius and the gauss radius, with one validation function (both non-negative and finite, else a typed refusal) and one effective-blur rule: the effective blur is zero unless the gauss radius is positive.
- The typography value reports both the configured and the effective radius, so no renderer has to re-derive the rule.
- This configuration is blur 0.2 with gauss 0, so its effective blur is zero; that case must be pinned. One rule, not two: if a gauss card lands later it reuses this function.

Done: on Linux, `swift build` and `swift run subtitle-track-tests` both green with cases: blur>0 with gauss=0 gives effective 0; blur>0 with gauss>0 gives effective = blur; blur 0 gives 0; refusal for negative and for NaN; the effective value is reported alongside the configured one. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleTypography.swift`, `Sources/subtitle-tests/SubtitleTrackTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-177/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
