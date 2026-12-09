# in2-114 REPORT: test rows for the in2-111 refusals, as diffs on test copies. Bridge last read 07:10 UTC Dec 9 (tip 1079bc9a)
Tests only. No module or product file touched. Base = snapshots/LATEST/gorav/Sources/subtitle-tests (snapshot of goreda/gorav 07091c9c). Swift 6.0.3, Linux, stack 2 module (in2-95 M2).
CORRECTION: in2-111 has 20 ROW lines (5 ASS, 4 SRT, 11 sidecar), not 19 as its README and the card say. All 20 are turned into rows here.

| test file (LATEST copy) | diff | rows added | run on stack 2 (EXECUTED) |
|---|---|---|---|
| ASSTests.swift | ASSTests.diff | n9, n10, n11, n12 (missingEventsFormat at lines 6, 6, 7, 7), n13 control (loads 1 cue) | ALL_CHECKS_PASS, no FAIL line, exit 0 |
| SRTTests.swift | SRTTests.diff | n9, n10 (missingBlockSeparator line 4), p5 (number line + plain text = text of the same cue, no throw), p6 control (2 cues) | ALL_CHECKS_PASS, exit 0 |
| SubtitleControllerTests.swift | SubtitleControllerTests.diff | D1 to D11: noSidecars x3, requestedTagAbsent x2, duplicateTag x4, two controls (D5 case-insensitive tag, D7 selectPreferred falls to auto) | 22 PASS before, 33 PASS 0 FAIL after |

(b) Forward and reverse cmp, EXECUTED for all three: patch on the LATEST copy equals after/<file>; patch -R equals the LATEST copy.
(c) Base copies also run clean on the same module (ASS, SRT ALL_CHECKS_PASS; controller 22 PASS). run/ holds the outputs; run/aft-*.swift are the after files as built.
Negative control (EXECUTED, not shipped): one expected value changed to a wrong one per file (SRT n9 line 4->5, ASS n12 line 7->6, controller D9 EN->en). Each run then printed a FAIL and exited 1, so the rows can fail.

Notes
1. Build step, not in the diffs: Swift 6 needs `nonisolated(unsafe)` on the `failures` var of each file (in2-103). run/aft-*.swift carry that one-line edit; the diffs and after/ files do not. Swift 5 is the snapshot's mode, not run here.
2. No LATEST test file exercises SubtitleSidecarPlan. I put D1 to D11 at the end of SubtitleControllerTests.swift (the only subtitle test file that drives sidecar discovery by script, top-level check() style). Judgment call: a new test file would need a Package.swift target, which the card does not allow.
3. ASS and SRT tests print only ALL_CHECKS_PASS or FAIL lines, so those 9 rows show as a pass by the absence of FAIL; the negative control above is the evidence they are live.
4. n-numbers continue each file's own series. in2-111 ids: ass-a to ass-d = n9 to n12, ass-ok = n13, srt-a = n9, srt-b = n10, srt-c = p5, srt-ok = p6.
5. NOT_RUN: Darwin, Swift 5 mode, SwiftPM targets (built with swiftc against the module objects). vtt and cue programs unchanged.
