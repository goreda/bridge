# IN2-REVIEW-4 (row 1ns-42): review of returns/in2-41 to in2-45

Lab 1ns. Bridge HEAD 99ac858a4eb007d14660b447a4eee01d6abb544c, public clone, Linux. Read-only on the bridge copies. EXECUTED = run on Linux with sha256sum, grep, cmp, wc, python3 hashlib on the clone. NOT_RUN: Swift build, swift test, Darwin, any re-run of an in2 test, any file outside returns/in2-41..45 and the files named in the packet. I did not open any held file. TASK.md names base 8a7b3c7a; the clone HEAD is the one above (EXECUTED: git rev-parse).

Product file scope for (c): every .swift file that is not main.swift (test main). in2-41: WireDrawList.swift. in2-42: FaceHoldMachine, WireFrameFill, WireFrameStep. in2-43: 18 files in product/. in2-45: WireDefaults.swift. in2-44 is python/sh, no Swift product file. Pattern: `\bprint\(`, `\bdebugPrint\(`, `\bdump\(`, `\bDate\b`, ProcessInfo, FileManager. Test enum pattern: `enum ...Test(s)`, XCTest, `func run(`.

## Verdicts

| Check | in2-41 | in2-42 | in2-43 | in2-44 | in2-45 |
|---|---|---|---|---|---|
| (a) sha256sum -c SHA256SUMS (run from returns/, paths carry the in2-NN/ prefix) | PASS, 4 of 4 OK | PASS, 9 of 9 OK | PASS, 22 of 22 OK | PASS, 12 of 12 OK | PASS, 6 of 6 OK |
| (a2) SHA256SUMS lists every file in the folder | yes (4) | yes (9) | yes (22) | yes (12) | yes (6) |
| (b) lines starting with PASS in logs vs README claim | PASS: test.log 18, README 18 | PASS: test.log 9, README 9; earlier-checks 59 (in2-34), 35 (in2-38), 45 (in2-39 wire), all equal README | n/a: README claims no test; build.txt and build-c.txt are 0 lines (0 PASS) | PASS: TEST-LOG-fixtures 30, README 30; TEST-LOG 14, README 14 | PASS: test.log 18, README 18; mutation.log 17 PASS plus 1 FAIL line, as README says (FAIL "default leave count 3", exit 1) |
| (c) print/Date/ProcessInfo/FileManager in product files | PASS: 0 hits in 1 file | PASS with one comment hit (note 1): 0 code hits in 3 files | PASS with one comment hit (note 1): 0 code hits in 18 files | PASS: no Date/ProcessInfo/FileManager in py/sh; print( only in the python tool, normal report output (note 2) | PASS: 0 hits in 1 file |
| (c) test enum in product files | PASS: none | PASS: none | PASS: none (one `static func run(` in WireGlyphRun.swift:52 is a product function with arguments, not a test entry) | n/a | PASS: none |
| (d) product hashes vs FILE-LIST and newest return | n/a | n/a | PASS 18 of 18 vs FILE-LIST; see table; one newest-return mismatch, note 3 | n/a | n/a |

Count line: 5 returns reviewed. (a) 5 of 5 pass, 53 of 53 sums OK. (b) 4 of 4 applicable pass, 1 n/a. (c) 5 of 5 pass, 0 code failures, 2 comment-only mentions (same line in two copies). (d) 18 of 18 product hashes equal FILE-LIST and every named source row; 17 of 18 equal the newest other return holding the name, 1 differs (SeekLandingStateMachine, note 3). Failures: 0.

(b) detail: counted lines starting with `PASS`. The word FAIL appears inside PASS lines of in2-44 (for example "PASS default mode exits 1 when FAIL present"); those are PASS lines, not failures. in2-44 TEST-LOG-fixtures also has table lines "FAIL present, default 1" and "FAIL present, report-only 0"; they are exit-code table rows, not results.

## in2-43 table (d)

Columns: file, sha256 first 8 (product/ equals FILE-LIST sha256 in full), named source rows (all cmp equal to product/), newest other return holding the same name by number (excluding in2-43), same bytes there.

| File | sha256 | Named source rows: cmp | Newest other return holding the name | Same bytes |
|---|---|---|---|---|
| ExactElapsed.swift | fb318c21 | in2-32: same | in2-40/product | same |
| EyeRectResolver.swift | 4b915625 | in2-27, in2-30: same | in2-40/product | same |
| FaceHold.swift | 0de679a5 | in2-12, 21, 24: same | in2-40/product | same |
| FaceHoldMachine.swift | 79df2cef | in2-34: same | in2-42 | same |
| GorAVLogLines.swift | 7319dfe8 | in2-19: same | in2-40/product | same |
| HandDepthStyle.swift | 484bb30a | in2-12, 21, 23: same | in2-40/product | same |
| HandInputChoice.swift | a61cc02e | in2-26, in2-30: same | in2-40/product | same |
| MeshTriangles.swift | b0eba13e | in2-22, 23, 25: same | in2-40/product | same |
| SeekLandingStateMachine.swift | 4e991b5c | in2-39/seek: same | in2-40/product | DIFFERS (in2-40 holds f9c1ff63, the in2-37 version) |
| SeekTagAdapter.swift | bcf004e3 | in2-18, in2-32: same | in2-40/product | same |
| StampQuads.swift | 4259449b | in2-31: same | in2-40/product | same |
| TriangleShade.swift | fda322ed | in2-22, in2-28: same | in2-40/product | same |
| WireCropVariants.swift | 2f0e0a3b | in2-17, 21, 25: same | in2-40/product | same |
| WireFrameFill.swift | 86caf35c | in2-38: same | in2-42 | same |
| WireFrameStep.swift | 2b6705a6 | in2-39/wire: same | in2-42 | same |
| WireGlyphRun.swift | edd93d50 | in2-23, 25, 28: same | in2-40/product | same |
| WireLogCollector.swift | f64dc7a2 | in2-30: same | in2-40/product | same |
| WireStroker.swift | 00b24cd5 | in2-10, 12, 21: same | in2-40/product | same |

in2-45/PRODUCT-FILE-LIST-in2-43.md is byte-identical to in2-43/FILE-LIST.md (cmp). Full sha256 values are in in2-43/FILE-LIST.md.

## Notes (no failure)

1. FaceHoldMachine.swift line 1 contains the word "Date" in a header comment ("no Date: the clock is ..."). Same line in in2-42 and in2-43/product. Comment only, no code use.
2. in2-44/layer_check.py has 21 print( calls: the tool's report output, not a Swift product file. Date, ProcessInfo, FileManager: none in layer_check.py, ci/, run_ci_tests.py, run_fixtures.py.
3. SeekLandingStateMachine.swift: in2-40/product still holds the older in2-37 version (f9c1ff63). It is the newest-numbered return other than in2-43 holding that name, and it differs from in2-43. The in2-43 file equals in2-39/seek, as FILE-LIST and README say (in2-43 README: replaced versus in2-40). So in2-43 is correct against its named row; in2-40/product is the stale copy. The header comment in the in2-43 file still says tests ride inside the module (in2-43 README states this and that SeekLandingTests.swift is not in the product set).
4. Test mains (in2-41, in2-45 main.swift) contain print( as expected for tests; they are outside the product scope.
5. No held file name (Sensing.swift, Eyes.swift, photon-grain.lua, PhotonGrain*, fonts, Tests/GrainReliability) appears in in2-41..45 (EXECUTED: find with name patterns, 0 hits). I opened none.

## Not done / not measured

- NOT_RUN: Swift compile, swift test, any in2 test re-run, Darwin. Prerequisite: Swift 6.0.3 toolchain, not used in this row.
- NOT_RUN: count of distinct test cases in main.swift against README counts; I counted PASS lines in logs only.
- NOT_RUN: in2-44 python tests re-run; contents of in2-44 fixtures read only through sha256 verify and log PASS counts.
- NOT_RUN: comparison against the gor delivery tip.
- NOT_RUN: any check of in2-45 mutation beyond reading mutation.log.
- No push done.

secret scan: clean
