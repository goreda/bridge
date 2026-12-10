# 1ns-212 SubtitleSidecarPlan: resolve the fonts directory and refuse a path that escapes the config root

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: 1nstinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-fonts-dir` (state none in the M1 gate set), "mpv.conf [global] sub-fonts-dir=~~/fonts"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-sidecar-plan-tests` (exists on gorav main; add cases to `SubtitleSidecarPlanTests.swift`, no new target needed).

Item:
- A pure resolver that turns the configured fonts directory into an absolute path: `~~` expands to the config root passed in, a relative value resolves against that root, an absolute value stays.
- Normalise `.` and `..` and refuse, with a typed refusal added to `SubtitleSidecarPlanRefusal`: the result escapes the config root, the configured value is empty, and the last component is not a directory.
- The directory check is an injected predicate parameter so the function stays pure: no FileManager, no font file opened, no font bytes, nothing shipped. The card is path logic only.

Done: on Linux, `swift build` and `swift run subtitle-sidecar-plan-tests` both green with cases: `~~/fonts` expands; a relative `subs` resolves; an absolute path stays; `~~/../etc` refused; empty refused; predicate false refused; every refusal carries its own case so the caller can tell them apart. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitleSidecarPlan.swift`, `Sources/subtitle-tests/SubtitleSidecarPlanTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/1ns-212/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
