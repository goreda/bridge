# in2-168 return: sub-scale property path drives the rendered cue size, clamped
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-168/TASK.md at that tip. LEDGER row PROP-sub-scale.

TREE (flagged deviation, same class as in2-166, accepted there): the card base goreda/gorav main b2521a2 is private (auth prompt on ls-remote; cards forbid private trees). The named product file Sources/GorAVSubtitles/SubtitleTypography.swift does NOT exist on the public gorav snapshot d323efd5 (predates it). It DOES exist, with every symbol the card names (defaultScale, minScale, maxScale, adjustedScale, renderedFontSize, SafeRectangle, SubtitleBlockRect, SubtitlePlacement), in the bridge-published vendored gorav package at snapshots/*/archive/gor/Packages/gorav - byte-identical (sha256 1712349e...) across all five gor snapshots on the bridge. Work is on that vendored package; destination per the card's own rule: files under Packages/gorav go to team 2 / goreda-gorav and land on goreda/gorav main. in2-98 previously returned this same file from the same tree.
TEST TARGET ADAPTATION (flagged): the card names Sources/subtitle-track-tests (its layout on gorav main). In this tree the subtitle-track-tests target compiles Sources/subtitle-tests/SubtitleTrackTests.swift (Package.swift line 78). That is the file changed; no Package.swift change.

EXECUTED on the vendored tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only. Added SubtitleTypography.subScale(_:) (the mpv sub-scale property path: 1.0 = the configured base size; finite out-of-range values CLAMP into minScale...maxScale; non-finite refused nil, never a crash) and SubtitleTypography.renderedFontSize(subScale:) (clamped scale applied to baseCueFontSize).
- SEMANTIC NOTE (flagged): the existing add/reset adjustedScale refuses out-of-range (typed refusal, never a silent clamp) and is kept byte-identical; the card's clamp requirement ("a caller setting 0.01 or 100 gets the clamp, not a crash") is implemented on the new property path only, so the two semantics coexist and both are pinned by tests.
- Tests: 11 new cases in SubtitleTrackTests.swift (168 prefix): 1.5 -> 1.5x, 1.0 -> default, 0.01 -> minScale clamp, 100 -> maxScale clamp, nan/inf/-inf refused, rendered size applies 1.5x and both clamps, refused value -> nil, existing scale path unchanged, adjustedScale refusal unchanged. Existing cases untouched.
- Run: swift build + swift run subtitle-track-tests: 35 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0 (baseline before the change also ALL_CHECKS_PASS). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (LEDGER row caller is gor-lane, outside the card's two-file limit).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file, Sources/subtitle-tests/SubtitleTrackTests.swift), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies of the card files under packets/dia-20261210-1150/in2-168/files/. Verification against them:
- PRODUCT file: the packet's SubtitleTypography.swift is byte-identical to the vendored-tree base v1 used, so the returned changed product file is exactly main-tip + this card's change. No edit needed.
- TEST file: main's SubtitleTrackTests.swift carries a block the vendored tree lacks (2b: vtt sidecar loading, L8). The returned test file is now the MAIN-TIP copy with this card's cases appended (v1's file was the older vendored copy; integrating it would have dropped main's 2b block).
- Run v2 (run-v2.log): 36 PASS, 4 FAIL. Every pre-existing row passes and every in2-168 case passes; the only 4 FAIL rows are main's OWN 2b vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), which cannot pass on any bridge-readable tree: vtt sidecar loading in SubtitleTrack/SubtitleAutoLoad exists only on gorav main (grep-verified absent from both the vendored package and the public snapshot d323efd5). NOT_RUN with prerequisite: the gorav main tree (or its SubtitleTrack.swift/SubtitleAutoLoad.swift on the bridge). The v1 fully-green run on the older vendored test base is kept as run-vendored.log (there the 2b block does not exist).
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
