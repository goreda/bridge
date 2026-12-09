# in2-112 REPORT: in2-100 expectation rows for the empty-text cue. Bridge last read 06:54 UTC Dec 9 (tip 01f9bb3f)
EXECUTED on Linux, Swift 6.0.3: shapes100.swift (from returns/in2-100, unchanged) rebuilt against the stack 2 module (in2-95 M2) today; output observed-M2-today.txt equals returns/in2-100/out-shapes-M2-swift6.txt (diff empty). No parser or product file touched. NOT_RUN: Darwin.
JUDGMENT CALL: the card says "the expectation file" of the in2-100 pack. The pack ships no expect.tsv (plan only). The only expectation-shaped file is out-shapes-M0-swift6.txt (row, source, outcome before the stack). I treated it as the expectation file; the Swift 5 M0 file is byte-equal to it (cmp). If goreda means another file, the same 4-row change applies by name.

(a) Rows expecting err:missingText, and what stack 2 returns today:
| row | expects | stack 2 today |
|---|---|---|
| p-h3-empty-payload-first | err:missingText@4 | ok:3 |
| p-h3-empty-payload-last-with-lf | err:missingText@10 | ok:3 |
| p-h3-empty-payload-last-no-newline | err:missingText@10 | ok:3 |
| p-h3-empty-payload-crlf | err:missingText@4 | ok:2 |
(b) in2-112.diff: only those 4 rows change, to the observed result. after-expect-rows.txt is the whole file after.
(c) cmp EXECUTED: patch forward on before-expect-rows.txt equals after-expect-rows.txt; patch -R on the result equals before-expect-rows.txt (both equal).

Notes
1. The same 4 rows are the only ones with missingText in the file; in2-108 had said the same.
2. Other rows in the file still carry pre-stack outcomes and differ from today's observed result (7 rows: p-h1-style-space, p-h1-style-tab, p-h1-region-space, p-h1-region-space-after-cue, p-h2-unknown-cue-setting, p-h2-empty-name, p-92-region-lines-zero). I did not change them: the card scopes the change to the missingText rows. Say if you want them all aligned to observed-M2-today.txt (that file is the full observed set).
3. The Swift 5 copy (out-shapes-M0-swift5.txt) would take the same 4-row change; not produced.
