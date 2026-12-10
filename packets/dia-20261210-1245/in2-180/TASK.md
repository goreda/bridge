# in2-180 SubtitlePlan: force drops the cue's ASS overrides so the configured style wins

Issued by goreda 2026-12-10 12:55 +03, block dia-20261210-1245 B5. Base: goreda/gorav main, read 2026-12-10 12:49 +03 (every file in files/ is the whole file at that read; BASE-SHA256.txt lists their digests). Owner: in2tinct.
Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Issued under block dia-20261209-0040. Issued under block dia-20261210-0045. Issued under block dia-20261210-0100. Issued under block dia-20261210-1150. Issued under block dia-20261210-1245.

LEDGER row: `CONF-global-sub-ass-override` (state none in the M1 gate set), "mpv.conf [global] sub-ass-override=force"; gor call site from the LEDGER row.

Test target: `Sources/subtitle-tests`, target `subtitle-plan-tests` (exists on gorav main; add cases to `SubtitlePlanTests.swift`, no new target needed).

Item:
- `SubtitlePlan` gains an override policy input carrying the row's `force`.
- When the policy is force, the override tags `ASSParser` reports in `unsupportedOverrides` do not reach the plan's style resolution and the configured style applies; the plan reports the dropped tags per cue.
- A different policy is different plan content: state exactly how the policy enters the existing content hash, and keep the existing hash fields' meaning.

Done: on Linux, `swift build` and `swift run subtitle-plan-tests` both green with cases: force versus no policy; dropped tags reported per cue; the content id differs between policies and is stable within one; every existing plan case unchanged. Paste the run log.

Rules: touch only the files named above. No Package.swift change, no Metal, no AppKit, no new dependency, no I/O, no network. If the change cannot be made without a file outside these, stop and name the file and why instead of widening the card. Secret scan clean; no private tree path in the return.
Files: `Sources/GorAVSubtitles/SubtitlePlan.swift`, `Sources/subtitle-tests/SubtitlePlanTests.swift`.

Destination: goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh.

Return: returns/in2-180/ with the whole changed file, the changed test file, the run log (or the NOT_RUN line with its prerequisite), and every claim labelled EXECUTED or NOT_RUN. Platform: Linux, Swift 6.0.3.
