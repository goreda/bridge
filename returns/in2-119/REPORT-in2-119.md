# in2-119 REPORT: Swift 5 copy of the in2-100 expectation file. Bridge last read 08:19 UTC Dec 9 (tip cfad39e2)
Expectation file only. No parser or product file touched. EXECUTED on Linux, Swift 6.0.3 compiler in Swift 5 language mode, stack 2 module (in2-95 M2, 5-mode build): shapes100.swift re-run now; output observed-M2-swift5-rerun.txt equals returns/in2-100/out-shapes-M2-swift5.txt (cmp). NOT_RUN: Darwin.
Same file choice as in2-112 and in2-115 (out-shapes M0 file as "the expectation file"), still unconfirmed.

(a) The eleven row changes (4 of in2-112, 7 of in2-115) applied to out-shapes-M0-swift5.txt: the 4 p-h3-empty-payload rows to ok:3, ok:3, ok:3, ok:2; p-h1-style-space, -style-tab, -region-space, p-h2-unknown-cue-setting, p-h2-empty-name to ok:3; p-h1-region-space-after-cue to err:misplacedBlock@6; p-92-region-lines-zero to ok:1. 11 rows, 22 diff lines.
(b) in2-119.diff, one hunk set, against before-swift5.txt. EXECUTED cmp: forward = after-swift5.txt, reverse = before-swift5.txt.
Equal to the Swift 6 result: yes. after-swift5.txt is byte-equal to returns/in2-115/after-expect-rows.txt (cmp), and the same 11 row names change. The Swift 5 before file was already byte-equal to the Swift 6 before file (cmp), so the diff is the in2-112 plus in2-115 changes in one step.
The whole after file also equals observed-M2-swift5.txt (19 rows).
