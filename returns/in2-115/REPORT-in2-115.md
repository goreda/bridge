# in2-115 REPORT: align the 7 further stale rows. Bridge last read 07:42 UTC Dec 9 (tip cc040bbc)
Expectation file only. No parser or product file touched. EXECUTED on Linux, Swift 6.0.3, stack 2 module (in2-95 M2): shapes100.swift from returns/in2-100 rebuilt and re-run now; its output equals observed-M2-today.txt (cmp equal). NOT_RUN: Darwin.
Same file choice as in2-112 (out-shapes-M0-swift6.txt as "the expectation file"; still a judgment call, unconfirmed).

(a) The 7 rows of in2-112 note 2, changed to the observed result:
| row | was | now (observed) |
|---|---|---|
| p-h1-style-space | err:badTimingLine@4 | ok:3 |
| p-h1-style-tab | err:badTimingLine@4 | ok:3 |
| p-h1-region-space | err:badTimingLine@4 | ok:3 |
| p-h1-region-space-after-cue | err:badTimingLine@7 | err:misplacedBlock@6 |
| p-h2-unknown-cue-setting | err:badSetting@3 | ok:3 |
| p-h2-empty-name | err:badSetting@3 | ok:3 |
| p-92-region-lines-zero | err:badRegion@4 | ok:1 |

(b) in2-115.diff is on top of in2-112.diff (its "a" side is the in2-112 after file, base-after-in2-112.txt, equal by cmp to returns/in2-112/after-expect-rows.txt). EXECUTED cmp, all equal:
- before + in2-112.diff = base-after-in2-112.txt; + in2-115.diff = after-expect-rows.txt
- reverse of in2-115.diff gives base-after-in2-112.txt; then reverse of in2-112.diff gives before-expect-rows.txt
- after-expect-rows.txt equals observed-M2-today.txt as a whole file (cmp), 19 rows, 0 row names or values differing.

Notes
1. All 19 rows now carry the observed outcome. Rows marked (K) as "still refused" controls that did not change (stylex, known-bad-value, region-lines-3, negative, overflow, unknown-name, k-*) are untouched. p-h1-region-space-after-cue still refuses, but with a new tag and line (misplacedBlock@6): same refusal, different name.
2. The in2-97 open rows (region-lines-overflow, region-unknown-name) are at today's value (err:badRegion@4). A choice on the in2-97 options would change them.
3. The Swift 5 copy of the file (out-shapes-M0-swift5.txt) is not produced; it takes the same changes.
