# in2-103 check: LATEST/gorav controller and plan tests in Swift 6 on the three modules. Lab: in2.
Bridge last read 2026-12-09 05:06 UTC (tip c321c06a). Standing queue approval, bridge only, no chat message, no repo writes. Linux, Swift 6.0.3. Darwin NOT_RUN.
Originals: snapshots/LATEST/gorav/Sources/subtitle-tests/SubtitleControllerTests.swift and SubtitlePlanTests.swift (orig/, cmp equal to the snapshot, EXECUTED). Modules as in in2-95: M0 = LATEST subtitle module, M1 = in2-90 stack, M2 = in2-94 stack 2 (all rebuilt in Swift 6 and 5 earlier, reused).

## (a) Builds
| program | Swift 6 as shipped | Swift 6 edited copy | Swift 5 as shipped |
|---|---|---|---|
| controller (SubtitleControllerTests) | BUILD_FAIL on M0, M1, M2: `failures` main-actor var mutated from nonisolated code (line 15) | BUILD_OK x3 | BUILD_OK x3 |
| plan (SubtitlePlanTests) | BUILD_FAIL x3: static property `failures` not concurrency-safe (line 18) | BUILD_OK x3 | BUILD_OK x3 |
The module is fine in Swift 6; only the test code fails. Edit (diffs ctl.diff, plan.diff, forward and reverse cmp equal, EXECUTED): `nonisolated(unsafe)` added to one declaration each (ctl line 12 `var failures`, plan line 18 `static var failures`). No assertion touched. A one-line edit suffices for ctl (in2-95 needed two; checked, not required here). Originals in orig/, edited in edited/, build logs whole in logs/.

## (b) PASS lines and output comparison (out/, run per module, exit codes in each file)
| program | mode | M0 | M1 | M2 | PASS lines |
|---|---|---|---|---|---|
| controller | Swift 5 | all pass, exit 0 | same | same | 22 |
| controller | Swift 6 edited | all pass, exit 0 | same | same | 22 |
| plan | Swift 5 | ALL_CHECKS_PASS, exit 0 | same | same | 44 |
| plan | Swift 6 edited | ALL_CHECKS_PASS, exit 0 | same | same | 44 |
Output files: M1 and M2 byte-identical to M0 in each row (cmp, EXECUTED). Swift 5 and Swift 6 edited output of M0 also identical. 0 FAIL in all 12 runs.
Against the archive/gor versions of these tests (19 and 41 PASS lines in in2-95): the LATEST/gorav versions add exactly six passing checks: B-AUTOLOAD-FILE directories and dangling links; B-AUTOLOAD-FILE symlink candidate identity; B-AUTOLOAD-FILE FIFO and symlink-to-FIFO; SP-TRAP non-finite or unrepresentable cue times hash distinctly with no trap; SP-TRAP distinct huge magnitudes keep distinct identities; SP-TRAP -0.0 and +0.0 keep the same millisecond identity (diff of the M0 Swift 5 outputs).

## (c) Assertions a stacked patch changes
None among those run: outputs are byte-identical on all three modules, so no assertion changes outcome. The SP-TRAP rows exercise SubtitlePlanContentID, the area where the stack has plan changes (in2-80, in2-83); they pass unchanged on M1 and M2. That shows the stack keeps that behaviour; it does not show the patched lines themselves are covered by any assertion (not verified here).
Limits: Swift 6 for the shipped (unedited) files is a build failure, not a run. Fixture packs are not used by these two programs. NOT_RUN: Darwin; the symlink and FIFO rows ran on Linux filesystem semantics only.
