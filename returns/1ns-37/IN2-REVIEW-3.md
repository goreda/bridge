# IN2-REVIEW-3 (row 1ns-37): review of returns/in2-36 to in2-40

Lab 1ns. Bridge HEAD e708a5201769d3daa799e50817fbeae772d4b471, public clone, Linux. Read-only on the bridge copies. Every claim below is EXECUTED on Linux (sha256sum, grep, cmp, wc on the clone) unless marked. NOT_RUN: Swift build, swift test, Darwin, any file outside returns/in2-36..40 and the files named in the packet. I read the READMEs, SHA256SUMS, TEST-LOGs and FILE-LIST; I did not re-run any in2 test.

Product file scope used for check (c): every .swift file that is not main.swift or SeekLandingTests.swift (the test files), plus the in2-36 python and sh files for the Date/ProcessInfo/FileManager terms. Pattern: `\bprint\(`, `\bDate\b`, `ProcessInfo`, `FileManager`, also debugPrint( and dump(. For test enums I also looked for `enum ...Test` and XCTest in product files.

## Verdicts

| Check | in2-36 | in2-37 | in2-38 | in2-39 | in2-40 |
|---|---|---|---|---|---|
| (a) sha256sum -c SHA256SUMS | PASS, 28 of 28 OK | PASS, 8 of 8 OK | PASS, 7 of 7 OK | PASS, 9 of 9 OK | PASS, 25 of 25 OK |
| (a2) SHA256SUMS lists every file in the folder | yes (28 files) | yes (8) | yes (7) | yes (9) | yes (25) |
| (b) PASS lines in TEST-LOG equal README count | PASS: 14 (run_ci_tests) and 25 (run_fixtures) equal README 14 and 25 | PASS: 164 equals README 164 | PASS: 35 equals README 35 | PASS: seek 174 equals 174, wire 45 equals 45 | n/a: no PASS count claimed, log has 0 PASS lines, it records two exit-0 builds and a print grep |
| (c) no print/Date/ProcessInfo/FileManager in product files | PASS (see note 1) | PASS: 0 hits in 3 product files | PASS: 0 hits in 2 product files | PASS: 0 hits in 2 product files | PASS with one comment hit (note 2): 0 code hits in 18 files |
| (c) test enum in module files | PASS: n/a (python/sh) | PASS: enum SeekLandingTests is only in SeekLandingTests.swift:17 (extension at :8); none in the 3 product files | PASS: none | PASS: none in seek/ machine | PASS: none in 18 files |
| (d) product/ byte-identical to named source rows | n/a | n/a | n/a | n/a | PASS: 18 of 18 files, table below |

Count line: 5 returns reviewed. (a) 5 of 5 pass, 77 of 77 sums OK. (b) 4 of 4 applicable pass, 1 n/a. (c) 5 of 5 pass, 0 code failures, 1 comment-only mention. (d) 18 of 18 identical to the named row. Failures: 0.

(b) detail: counted lines starting with `PASS` in each log. Lines that only contain the word elsewhere (a table header or "ALL PASS") are not counted. in2-36 logs also contain the word FAIL inside test names (for example "FAIL and WARN lists print"); those are PASS lines, not failures. TEST-LOG-fixtures.txt has 25 PASS lines (matches run_fixtures claim).

## Notes (no failure)

1. in2-36 is python/sh. layer_check.py has print() calls (lines 279 to 408) but that is the tool's normal report output, not a Swift product file. No Date, ProcessInfo, FileManager. layer-check.sh line 28 uses mktemp (shell, not FileManager). ci/layer_check.py and layer_check.py are byte-identical (cmp).
2. in2-40/product/FaceHoldMachine.swift:1 contains the word "Date" in a header comment ("no Date: the clock is ..."). It is a comment saying the file does not use Date. No code use.
3. Stale comment, already known (REACH row in2-37): SeekLandingStateMachine.swift:5 in in2-37, in2-39/seek and in2-40/product still says "Tests ride inside the module (SeekLandingTests.run())". Same line in all three copies. Comment only.
4. in2-40 README says the SeekLandingStateMachine.swift in product/ comes from in2-37 because in2-37 was not on the bridge. At this HEAD in2-37 is on the bridge and the product/ copy is byte-identical to it (sha256 f9c1ff63...).
5. in2-37/SeekLandingTests.swift still needs to stay in the same module as the machine (its README, judgment call 3). Not checked by me beyond the README text.
6. in2-40 has three 0-byte files (build-A.txt, build-A-wmo-c.txt, build-D.txt). They are listed in SHA256SUMS and verify. Empty means "no compiler output" per the README. I did not re-run the builds.

## in2-40 table (d): product/ file, sha256 (first 8), byte-identical copies found on the bridge, named source row

All sha256 values match FILE-LIST.md (full values in in2-40/FILE-LIST.md). "Same" means cmp equal. "Differs" lists same-name files in other rows with other bytes (expected for superseded versions).

| File | sha256 | Named source row in FILE-LIST | Identical copies found | Differs |
|---|---|---|---|---|
| ExactElapsed.swift | fb318c21 | in2-32 | in2-32, in2-37 | none |
| EyeRectResolver.swift | 4b915625 | in2-27, in2-30 | in2-27, in2-30 | none |
| FaceHold.swift | 0de679a5 | in2-12, in2-21, in2-24 | in2-7, 12, 21, 24, 25, 28, 30, 34 | none |
| FaceHoldMachine.swift | 79df2cef | in2-34 | in2-34 | in2-24, 25, 28, 30 |
| GorAVLogLines.swift | 7319dfe8 | in2-19 | in2-19 | in2-15 |
| HandDepthStyle.swift | 484bb30a | in2-12, in2-21, in2-23 | in2-8, 12, 21, 23, 25, 28 | none |
| HandInputChoice.swift | a61cc02e | in2-26, in2-30 | in2-26, in2-30 | none |
| MeshTriangles.swift | b0eba13e | in2-22, in2-23, in2-25 | in2-9-r2, 22, 23, 25, 28 | in2-9 |
| SeekLandingStateMachine.swift | f9c1ff63 | in2-37 (my in2-37 return) | in2-37 | in2-1, 1-r2, 1-r3, 13, 18, 32, 39/seek |
| SeekTagAdapter.swift | bcf004e3 | in2-18, in2-32 | in2-18, 32, 37 | in2-13 |
| StampQuads.swift | 4259449b | in2-31 | in2-31 | none |
| TriangleShade.swift | fda322ed | in2-22, in2-28 | in2-22, in2-28 | none |
| WireCropVariants.swift | 2f0e0a3b | in2-17, in2-21, in2-25 | in2-17, 21, 25, 28 | none |
| WireFrameFill.swift | b24aaacc | in2-28 | in2-28 | in2-38 |
| WireFrameStep.swift | 9327a5d7 | in2-28 | in2-28 | in2-12, 21, 25, 38, 39/wire |
| WireGlyphRun.swift | edd93d50 | in2-23, in2-25, in2-28 | in2-23, 25, 28, 31 | none |
| WireLogCollector.swift | f64dc7a2 | in2-30 | in2-30 | none |
| WireStroker.swift | 00b24cd5 | in2-10, in2-12, in2-21 | in2-10, 12, 21, 23, 25, 28, 31 | none |

Every named source row in FILE-LIST.md appears in the "identical copies" column for its file. 18 of 18. The in2-40 product set matches in2-28 WireFrameStep and WireFrameFill, not the changed versions in in2-38 and in2-39 (as the in2-40 README says).

## Not done / not measured

No Swift compile, no test run, no check that test counts in README equal the number of distinct test cases in main.swift (I counted PASS lines in the logs only). No check against gor delivery tip ffb1ee73. No re-run of in2-36 python tests. Per-file contents of the in2-36 fixtures were not reviewed beyond the SHA256SUMS verify and the PASS count.

Secret scan: clean (only returns text, hashes and file names were handled; no keys, tokens or credentials).
