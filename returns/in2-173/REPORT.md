# in2-173 return: sub-line-spacing and sub-spacing change the block metrics
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-173/TASK.md. LEDGER row CONF-global-sub-line-spacing (mpv.conf [global] sub-line-spacing=-15; sub-spacing=-0.25 per the card).

TREE (flagged deviation, same as in2-168..172): card base goreda/gorav main b2521a2 is private; SubtitleTypography.swift is absent from the public gorav snapshot d323efd5; work is on the bridge-published vendored gorav package (byte-identical across all five gor snapshots). Destination: files under Packages/gorav go to team 2 / goreda-gorav per the card rule.
TEST TARGET ADAPTATION (flagged): subtitle-track-tests compiles Sources/subtitle-tests/SubtitleTrackTests.swift in this tree. No Package.swift change.

EXECUTED on the vendored tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only. SubtitleBlockRect gains configuredLineSpacing = -15.0 and configuredLetterSpacing = -0.25 (the rows' values) plus two pure metric inputs: applying(lineSpacing:lineCount:) changes the measured height by (lineCount-1) gaps (negative tightens, never grows) and applying(letterSpacing:glyphCount:) changes the measured width by (glyphCount-1) gaps. Both preserve the untouched fields bit-for-bit and refuse (nil, never clamp) non-finite spacing, a count below 1, or a result that would collapse the block to zero/negative extent.
- JUDGMENT CALL (flagged): the spacing values are applied in the block's caller-declared coordinate space (the file's coordinate contract); the adapter converts the configured value before calling, so no unit is invented in the pure layer. The card (unlike in2-172) does not order a manual citation and none is asserted.
- Tests: 8 new cases (173 prefix): -15 over 3 lines tightens height 80 -> 50 with x/y/width untouched, positive line spacing grows, zero leaves unchanged, -0.25 over 40 glyphs tightens width 800 -> 790.25, positive letter spacing grows, non-finite/zero-count refusals for both, collapse-refusal (never clamps). Existing cases untouched.
- Run: swift build + swift run subtitle-track-tests: 32 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0 (baseline green). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (gor-lane, outside the card's two-file limit).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies of the card files under packets/dia-20261210-1150/in2-173/files/. Verification against them:
- PRODUCT file: the packet's SubtitleTypography.swift is byte-identical to the vendored-tree base v1 used, so the returned changed product file is exactly main-tip + this card's change. No edit needed.
- TEST file: main's SubtitleTrackTests.swift carries a block the vendored tree lacks (2b: vtt sidecar loading, L8). The returned test file is now the MAIN-TIP copy with this card's cases appended (v1's file was the older vendored copy; integrating it would have dropped main's 2b block).
- Run v2 (run-v2.log): 33 PASS, 4 FAIL. Every pre-existing row passes and every in2-173 case passes; the only 4 FAIL rows are main's OWN 2b vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), which cannot pass on any bridge-readable tree: vtt sidecar loading in SubtitleTrack/SubtitleAutoLoad exists only on gorav main (grep-verified absent from both the vendored package and the public snapshot d323efd5). NOT_RUN with prerequisite: the gorav main tree (or its SubtitleTrack.swift/SubtitleAutoLoad.swift on the bridge). The v1 fully-green run on the older vendored test base is kept as run-vendored.log (there the 2b block does not exist).
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
