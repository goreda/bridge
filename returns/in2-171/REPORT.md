# in2-171 return: configured sub-font-size=30 is the base the renderer draws
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-171/TASK.md. LEDGER row CONF-global-sub-font-size (mpv.conf [global] sub-font-size=30).

TREE (flagged deviation, same as in2-168/169): card base goreda/gorav main b2521a2 is private; SubtitleTypography.swift is absent from the public gorav snapshot d323efd5; work is on the bridge-published vendored gorav package (byte-identical across all five gor snapshots). Destination: files under Packages/gorav go to team 2 / goreda-gorav per the card rule.
TEST TARGET ADAPTATION (flagged): subtitle-track-tests compiles Sources/subtitle-tests/SubtitleTrackTests.swift in this tree. No Package.swift change.

EXECUTED on the vendored tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only. Added SubtitleTypography.configuredBaseCueFontSize = 30.0 (the row's configured value) and renderedFontSize(scale:pictureHeight:) which renders the configured base at the given scale for a picture of the given height. Implemented rule, stated in one comment line as the card requires: the configured size is a fixed point size independent of picture height, so a 1080-high and a 2160-high picture render the same size at the same scale. Invalid (non-finite or non-positive) picture height and non-finite scale are refused (nil).
- JUDGMENT CALL (flagged): the pre-existing baseCueFontSize = 22.0 is left unchanged. It is consumed by MetalPresenter/GorAVEmbeddedSession (macOS-only targets not buildable or testable here); retuning it would be an unverifiable behavior change outside the card's test reach. The new configured path is additive; the presenter binding to it is the gor/macOS caller's wiring, outside the two-file limit.
- Tests: 7 new cases (171 prefix): configured base is 30, scale 1.0 at 1080 -> 30, 1080 and 2160 identical, scale 1.5 -> 45, invalid height refused, non-finite scale refused, existing scale path unchanged. Existing cases untouched.
- Run: swift build + swift run subtitle-track-tests: 31 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0 (baseline green). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (gor-lane, outside the card's two-file limit).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies of the card files under packets/dia-20261210-1150/in2-171/files/. Verification against them:
- PRODUCT file: the packet's SubtitleTypography.swift is byte-identical to the vendored-tree base v1 used, so the returned changed product file is exactly main-tip + this card's change. No edit needed.
- TEST file: main's SubtitleTrackTests.swift carries a block the vendored tree lacks (2b: vtt sidecar loading, L8). The returned test file is now the MAIN-TIP copy with this card's cases appended (v1's file was the older vendored copy; integrating it would have dropped main's 2b block).
- Run v2 (run-v2.log): 32 PASS, 4 FAIL. Every pre-existing row passes and every in2-171 case passes; the only 4 FAIL rows are main's OWN 2b vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), which cannot pass on any bridge-readable tree: vtt sidecar loading in SubtitleTrack/SubtitleAutoLoad exists only on gorav main (grep-verified absent from both the vendored package and the public snapshot d323efd5). NOT_RUN with prerequisite: the gorav main tree (or its SubtitleTrack.swift/SubtitleAutoLoad.swift on the bridge). The v1 fully-green run on the older vendored test base is kept as run-vendored.log (there the 2b block does not exist).
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
