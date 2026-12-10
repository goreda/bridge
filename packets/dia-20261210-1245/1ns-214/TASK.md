# 1ns-214 ASSParser: the four-component colour parses into RGBA with typed refusals

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-color` (state none in the M1 gate set), "mpv.conf [global] sub-color=0.85/0.8/0.75/0.95"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-ass-tests` (exists on gorav main; add cases to `ASSTests.swift`, no new target needed).

Item:
- Parse mpv's colour syntax `r/g/b/a` (four decimals in 0...1) into an RGBA value with typed refusals: wrong component count, non-numeric, out of range, non-finite, empty.
- `primaryColourARGB` and this value are the same colour in two encodings: provide both conversions and a case proving the round trip for the row's 0.85/0.8/0.75/0.95. The 8-bit ASS channel decides the tolerance; state the tolerance you use and why.
- One colour type in the module, added here: name it once and use it from every later card that needs a colour instead of adding a second.

Done: on Linux, `swift build` and `swift run subtitle-ass-tests` both green with cases per refusal, the round trip within the stated tolerance, alpha preserved. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/ASSParser.swift`, `Sources/subtitle-tests/ASSTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-214/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
