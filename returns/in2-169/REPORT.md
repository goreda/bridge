# in2-169 return: sub-pos property path places the cue block between the safe margins
Bridge tip 27d01ab3 (round 112 pull, read 08:43 UTC). Card read from packets/dia-20261210-1150/in2-169/TASK.md. LEDGER row PROP-sub-pos.

TREE (flagged deviation, same as in2-168): card base goreda/gorav main b2521a2 is private; the named file is absent from the public gorav snapshot d323efd5; work is on the bridge-published vendored gorav package (snapshots/*/archive/gor/Packages/gorav, byte-identical across all five gor snapshots), which carries SafeRectangle, SubtitleBlockRect, SubtitlePlacement and SubtitlePositionBounds exactly as the card describes. Destination per the card rule: files under Packages/gorav go to team 2 / goreda-gorav.
TEST TARGET ADAPTATION (flagged): the subtitle-track-tests target compiles Sources/subtitle-tests/SubtitleTrackTests.swift in this tree; that is the file changed. No Package.swift change.

EXECUTED on the vendored tree (Linux, Swift 6.0.3):
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only. Added SubtitlePositionBounds.propose(safe:block:subPos:): the mpv sub-pos property path in percent - 0 puts the block at the top safe edge, 100 at the bottom safe edge, finite values outside 0...100 CLAMP to the nearer edge, non-finite keeps the typed refusal (.invalidPosition). It delegates to the existing placement math, so containment is unchanged: the block stays inside SafeRectangle at every step.
- SEMANTIC NOTE (flagged): the normalized propose(safe:block:position:) refusal contract (p outside [0,1] refuses, never clamps) is kept byte-identical; the card's clamp behaviour lives on the new property path only. Both pinned by tests.
- Tests: 8 new cases (169 prefix): 0 -> top edge, 100 -> bottom edge, 50 -> centered, -5 -> clamps to top, 105 -> clamps to bottom, non-finite refused, containment sweep from -20 to 120 in 7.5 steps (block inside safe at every step), normalized path refusal unchanged. Existing cases untouched.
- Run: swift build + swift run subtitle-track-tests: 32 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0 (baseline before the change also ALL_CHECKS_PASS). Full log in run.log.

NOT_RUN: the commands on goreda/gorav main b2521a2 itself (prerequisite: access to the private repo); gor call-site wiring (gor-lane, outside the card's two-file limit).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log.
Secret scan: clean; no private tree path.

## ROUND 112c RE-BASE (v2, supersedes v1)
Round 112c (bridge tip bea4c9c7, read 08:53 UTC) published the gorav-main tip copies of the card files under packets/dia-20261210-1150/in2-169/files/. Verification against them:
- PRODUCT file: the packet's SubtitleTypography.swift is byte-identical to the vendored-tree base v1 used, so the returned changed product file is exactly main-tip + this card's change. No edit needed.
- TEST file: main's SubtitleTrackTests.swift carries a block the vendored tree lacks (2b: vtt sidecar loading, L8). The returned test file is now the MAIN-TIP copy with this card's cases appended (v1's file was the older vendored copy; integrating it would have dropped main's 2b block).
- Run v2 (run-v2.log): 33 PASS, 4 FAIL. Every pre-existing row passes and every in2-169 case passes; the only 4 FAIL rows are main's OWN 2b vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), which cannot pass on any bridge-readable tree: vtt sidecar loading in SubtitleTrack/SubtitleAutoLoad exists only on gorav main (grep-verified absent from both the vendored package and the public snapshot d323efd5). NOT_RUN with prerequisite: the gorav main tree (or its SubtitleTrack.swift/SubtitleAutoLoad.swift on the bridge). The v1 fully-green run on the older vendored test base is kept as run-vendored.log (there the 2b block does not exist).
- The card's done-when on main itself remains NOT_RUN (prerequisite: private repo access), as in v1.
