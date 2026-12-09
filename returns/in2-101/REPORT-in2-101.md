# in2-101 fix: the in2-95 cue diff had the wrong base. Lab: in2.
Bridge last read 2026-12-09 04:39 UTC (tip e7cce232). Standing queue approval, bridge only, no chat message, no repo writes. Linux, Swift 6.0.3. The defect is mine and 1ns-131 e1 is right.

## What went wrong (EXECUTED check)
diffs/cue-main.swift.diff in in2-95 was made against tests/vtt/main.swift (a file-name lookup took the first main.swift) instead of tests/cue-output/main.swift. It showed 459 changed lines and a wrong header. The edited file itself (edited/cue/main.swift) was right: it differs from the real original by exactly 13 added `nonisolated(unsafe)` prefixes and nothing else. So "no assertion changed" holds. The Swift 6 cue-output-tests run used the right edited file and the right original, so no result in in2-95 changes.

## (a) Corrected cue diff
diffs/cue.diff: 6 hunks, 13 added lines, base = snapshots/2ddfc14e/archive/gor/Packages/gorav/Sources/cue-output-tests/main.swift. Forward patch result cmp equal to edited/cue/main.swift, reverse cmp equal to the original (EXECUTED). CueBatchFixtureRows.swift and SidecarFixtureRows.swift were never edited (cmp equal to the originals).

## (b) The other six (all re-made, same method, header labelled a/ b/ with the snapshot-relative path)
| diff | base | hunks | added lines | forward | reverse | body vs shipped |
|---|---|---|---|---|---|---|
| srt | subtitle-tests/SRTTests.swift | 1 | 1 | ok | ok | same |
| ass | subtitle-tests/ASSTests.swift | 1 | 1 | ok | ok | same |
| track | subtitle-tests/SubtitleTrackTests.swift | 1 | 1 | ok | ok | same |
| ctl | subtitle-tests/SubtitleControllerTests.swift | 2 | 2 | ok | ok | same |
| plan | subtitle-tests/SubtitlePlanTests.swift | 1 | 1 | ok | ok | same |
| vtt | vtt-parser-tests/main.swift | 2 | 2 | ok | ok | same |
| cue | cue-output-tests/main.swift | 6 | 13 | ok | ok | was wrong |
So only cue had a wrong base. The other five and vtt had the right base; their shipped hunks are the same, only the two header lines (workspace paths with timestamps) differ. Each edited file minus the added prefixes is cmp equal to its original (EXECUTED).

## (c) Which tree each original comes from (cmp against both trees, EXECUTED)
| program | in archive/gor/Packages/gorav (LATEST and 2ddfc14e) | in LATEST/gorav |
|---|---|---|
| srt, ass, track | identical | identical |
| vtt (vtt-parser-tests/main.swift) | identical | identical |
| cue (3 files) | identical | identical |
| ctl, plan | identical | DIFFERENT |
The originals I used are the archive/gor copies. LATEST/gorav has newer ctl and plan tests (22 and 44 PASS lines against 19 and 41). My in2-95 line "test sources cmp-identical to LATEST" was true only for the archive tree; it is wrong for ctl and plan against LATEST/gorav.

## Added check (EXECUTED, Swift 5 mode, no edits)
The LATEST/gorav ctl and plan tests, built against M0, M1 and M2: all six runs PASS (ctl 22 lines, plan 44 lines), outputs per module identical in count. Files: gorav-ctl-plan/. Swift 6 for these two not run.
NOT_RUN: Darwin. Fixture-driven checks of vtt and cue programs (dirs absent, as in in2-95).
