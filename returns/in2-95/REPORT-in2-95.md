# in2-95 report: snapshot test programs on the in2 stack
Bridge last read: 2026-12-09 03:5x UTC (see return message). Linux, Swift 6.0.3. Darwin: NOT_RUN.
Package: snapshots/2ddfc14e/archive/gor/Packages/gorav/Package.swift (tools 5.9, so SwiftPM = Swift 5 language mode).
Test sources are cmp-identical to snapshots/LATEST.

## Modules (all built)
- M0 = LATEST GorAVSubtitles, 13 files, no patches (baseline)
- M1 = in2-90 stack (9 patches, 14 files)
- M2 = in2-94 stack 2
Note: the 2ddfc14e snapshot's own subtitle module is older than LATEST (has SubtitleTypography, lacks SubtitleSidecarPlan). The stack is built on LATEST, tests are the same in both.

## Programs (source under Sources/)
| program | source | S5 M0/M1/M2 | S6 as-is | S6 edited copy M0/M1/M2 |
|---|---|---|---|---|
| subtitle-srt-tests | SRTTests.swift | PASS/PASS/PASS | build FAIL | PASS/PASS/PASS |
| subtitle-ass-tests | ASSTests.swift | PASS x3 | build FAIL | PASS x3 |
| subtitle-track-tests | SubtitleTrackTests.swift | PASS x3 (24 PASS lines) | build FAIL | PASS x3 |
| subtitle-controller-tests | SubtitleControllerTests.swift | PASS x3 (19 lines) | build FAIL | PASS x3 |
| subtitle-plan-tests (bonus, not on card) | SubtitlePlanTests.swift | PASS x3 (41 lines) | build FAIL | PASS x3 |
| vtt-parser-tests | vtt-parser-tests/main.swift | 13 PASS, 1 FAIL x3 | build FAIL | same x3 |
| cue-output-tests | cue-output-tests/* | 74 PASS, 2 FAIL x3 | build FAIL | same x3 |
S5 = Swift 5 mode, no edits. S6 as-is: 21 of 21 builds fail, only on test-code global mutable state (concurrency errors in the tests, module itself is fine).

## Failures (all environmental, none from a patch)
- vtt-parser-tests FAIL "fixtures dir readable": VTT_FIXTURES dir (default kits/vtt-fixtures) is not in the bridge. I ran with an empty dir. The fixture-driven checks (expect.tsv, ok-*.vtt) are NOT_RUN. Prerequisite: the kits/vtt-fixtures dir. Fixtures were not invented.
- cue-output-tests 2 FAIL: "cannot list kits/sidecar-fixtures/expected" and "kits/cue-batch-fixtures/expected". Same cause, dirs absent. Those two fixture rows are NOT_RUN. 74 inline checks PASS.
- Output of every program on M1 and M2 is byte-identical to M0 (diff of the out/ files, both modes). So no stacked patch (in2-67/68/70 ASS, 69/72/74 SRT, 80, 83, 86, 89, 92) changes any result of these tests. No test asserts old behaviour that a patch changes, among the checks that could run. This does not show the patches are covered: the tests do not exercise them, and the fixture-driven checks might.

## Edits (originals untouched, both shipped)
Edited copies in edited/, unified diffs in diffs/. The only change is nonisolated(unsafe) added to static var / top-level var, so Swift 6 compiles. No assertion changed.

## Stubs
- cue-output-tests imports GorAVPlaybackCore only for PlayheadTracker. Stubbed with a one-file slice of the real GorAVPlaybackCore/PlayheadPosition.swift (stub/). Other packages: none needed.

## Judgment calls
- Edited copies, not changing tests, for Swift 6 only; Swift 5 builds are unedited.
- subtitle-plan-tests included as bonus row.
- srt and ass programs print only ALL_CHECKS_PASS, no per-check lines.

## Layout
out/ run output with exit codes; logs/ build logs whole; prog/ binaries not included; scripts buildmod.sh buildprog.sh; src/M0 M1 M2 module sources.
