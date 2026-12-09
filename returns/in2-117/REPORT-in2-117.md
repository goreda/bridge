# in2-117 REPORT: sidecar plan test file and Package target. Bridge last read 07:42 UTC Dec 9 (tip cc040bbc)
Tests and Package.swift only. No module file touched. Base = snapshots/LATEST/gorav (goreda/gorav 07091c9c). Swift 6.0.3, Linux.

(a) New file Sources/subtitle-tests/SubtitleSidecarPlanTests.swift holds D1 to D11 of in2-114 (same inputs, same expected strings): noSidecars x3, requestedTagAbsent x2, duplicateTag x4, two controls (D5, D7). It uses no mutable global: the counter is local to a function, so it builds in Swift 5 and Swift 6 mode with no shim (unlike in2-114).
(b) Diffs: SubtitleSidecarPlanTests.swift.diff (new file against /dev/null) and Package.swift.diff (one new executableTarget "subtitle-sidecar-plan-tests", same shape as the plan-tests target, sources only the new file). EXECUTED cmp: Package.swift forward = after/Package.swift, reverse = LATEST copy; new file forward = after file, reverse removes it.
(c) Runs (EXECUTED, run/):
| build | result |
|---|---|
| swiftc, Swift 6 mode, stack 2 module (in2-95 M2) | 11 PASS, 0 FAIL, exit 0 |
| swiftc, Swift 5 mode, stack 2 module | 11 PASS, 0 FAIL, exit 0 |
| swift build --target and --product subtitle-sidecar-plan-tests, with the patched Package.swift in a copy of the LATEST tree | builds; binary 11 PASS, 0 FAIL, exit 0. This links the LATEST GorAVSubtitles, not stack 2. SubtitleSidecarPlan.swift is byte-equal in stack 2 and LATEST (cmp), so the rows do not depend on the stack |
| swift package dump-package on the patched Package.swift | exit 0, target present |
| negative control (D9 expected EN changed to en, not shipped) | FAIL D9, 1 FAIL, exit 1 |
Existing tests unchanged: no LATEST test file edited (run/existing-tests-sha256.txt lists the five).

Notes
1. Not added to the Package `products:` list: the neighbouring subtitle-controller-tests and subtitle-plan-tests targets are not listed there either. Adding a product is one more line if wanted.
2. If this lands, D1 to D11 at the end of SubtitleControllerTests.swift (in2-114 diff) would duplicate these rows. Land one of the two.
3. The swift build used a scratch copy of the LATEST tree only to prove the target; the copy is not shipped.
4. NOT_RUN: Darwin, the full package build (only this target and its module were built), CI.
