# in2-172 return: sub-margin-x and sub-margin-y move the safe rectangle
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-172/TASK.md. LEDGER row CONF-global-sub-margin-x (mpv.conf [global] sub-margin-x=100; sub-margin-y=5 per the card).

TREE (flagged deviation, same as in2-168..171): card base goreda/gorav main b2521a2 is private; SubtitleTypography.swift is absent from the public gorav snapshot d323efd5; work is on the bridge-published vendored gorav package (byte-identical across all five gor snapshots). Destination: files under Packages/gorav go to team 2 / goreda-gorav per the card rule.
TEST TARGET ADAPTATION (flagged): subtitle-track-tests compiles Sources/subtitle-tests/SubtitleTrackTests.swift in this tree. No Package.swift change.

UNIT (the card's required manual citation): mpv reference manual, Options > Subtitles section (https://mpv.io/manual/master/#options-sub-margin-x and #options-sub-margin-y): --sub-margin-x "Left and right screen margin for the subs in scaled pixels (see --sub-font-size for details)"; --sub-margin-y "Top and bottom screen margin for the subs in scaled pixels". --sub-font-size defines the unit: "the size in scaled pixels at a window height of 720", scaled with the window height. Not ambiguous; no BLOCKED_INPUT. One scaled pixel = windowHeight/720 actual pixels. The citation is also in a comment in the changed file.

EXECUTED on the vendored tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only. Added subMarginX = 100.0, subMarginY = 5.0 (the rows' configured values), scaledPixelReferenceHeight = 720.0, and safeRectangle(windowWidth:windowHeight:marginX:marginY:) which shrinks the safe rectangle on both sides by the margins converted from scaled pixels. Refusals (nil, never clamped): invalid window size, negative/non-finite margin, or margins that would consume the whole window (no zero/negative safe area).
- JUDGMENT CALL (flagged): SafeRectangle is fixed (its init is unchanged); the margins enter through this constructor-style helper, so every existing SafeRectangle use keeps its meaning. The mpv manual scales with the WINDOW height; the host passes its window (drawable) size.
- Tests: 8 new cases (172 prefix): 720 window is 1:1 pixels (minX 100, minY 5, 1080x710 safe), 1080 window scales margins x1.5, larger x-margin shrinks width only, larger y-margin shrinks height only, invalid window refused, negative/non-finite margin refused (not clamped), consuming margins refuse, and a block placed at position 1.0 inside the moved safe rectangle lands at its bottom edge and stays inside. Existing cases untouched.
- Run: swift build + swift run subtitle-track-tests: 32 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0 (baseline green). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (gor-lane, outside the card's two-file limit).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies of the card files under packets/dia-20261210-1150/in2-172/files/. Verification against them:
- PRODUCT file: the packet's SubtitleTypography.swift is byte-identical to the vendored-tree base v1 used, so the returned changed product file is exactly main-tip + this card's change. No edit needed.
- TEST file: main's SubtitleTrackTests.swift carries a block the vendored tree lacks (2b: vtt sidecar loading, L8). The returned test file is now the MAIN-TIP copy with this card's cases appended (v1's file was the older vendored copy; integrating it would have dropped main's 2b block).
- Run v2 (run-v2.log): 33 PASS, 4 FAIL. Every pre-existing row passes and every in2-172 case passes; the only 4 FAIL rows are main's OWN 2b vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), which cannot pass on any bridge-readable tree: vtt sidecar loading in SubtitleTrack/SubtitleAutoLoad exists only on gorav main (grep-verified absent from both the vendored package and the public snapshot d323efd5). NOT_RUN with prerequisite: the gorav main tree (or its SubtitleTrack.swift/SubtitleAutoLoad.swift on the bridge). The v1 fully-green run on the older vendored test base is kept as run-vendored.log (there the 2b block does not exist).
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
