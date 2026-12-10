# 1ns-213 ASSParser: the configured family resolves against the families the renderer has, with a stated fallback

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-font` (state none in the M1 gate set), "mpv.conf [global] sub-font (the row's own family value)"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-ass-tests` (exists on gorav main; add cases to `ASSTests.swift`, no new target needed).

Item:
- Resolve the configured family (the LEDGER row's value) against an injected list of available families: an exact case-insensitive match wins; otherwise the default family is used and the result reports which family it used and why (matched, fallback-absent, fallback-empty-config).
- No font file, no font bytes, no download: the card is name resolution only, and the test data uses the row's own value and a second made-up name.

Done: on Linux, `swift build` and `swift run subtitle-ass-tests` both green with cases: exact match; case-insensitive match; absent family falls back with the reason recorded; empty configuration falls back with its own reason; the result names the family that will be used. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/ASSParser.swift`, `Sources/subtitle-tests/ASSTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-213/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
