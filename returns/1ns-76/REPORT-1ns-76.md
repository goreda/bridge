# 1ns-76 second-reader review of returns/in2-52, in2-53, in2-54 (+ 1ns-46 status)

Lab 1ns. Bridge HEAD 0ed1f8e1, public clone, Linux. Read-only on the bridge
copies. EXECUTED = sha256sum, grep, sed, cmp, diff, wc on the clone.
NOT_RUN: Swift build/test, Darwin, any re-run of an in2 test (prerequisite:
swift toolchain; not needed, this is a re-read of existing logs).
Product-file scope for (c)/(d): the ported product sources (in2-52:
GorAVLogLines.swift, GorAVLogSink.swift; in2-53: SeekLandingStateMachine.swift;
in2-54: SeekTarget.swift). Test hosts (main.swift, SeekLandingTests.swift) may
print. I did not open any held file.

| Check | in2-52 | in2-53 | in2-54 |
|---|---|---|---|
| (a) sha256sum -c SHA256SUMS (run in the return dir) | PASS, 8 of 8 OK (9 files, sums exclude themselves) | PASS, 11 of 11 OK (12 files) | PASS, 5 of 5 OK (6 files) |
| (b) PASS lines vs README claim | PASS: regression-in2-19-main.log 52 = README 52 (run-swift5/6.log 26 each) | PASS: 174 in run-plain/run-swift5/run-swift6, README 174 | PASS: 32 in run-swift5 and run-swift6, README 32 |
| (c) print/Date/ProcessInfo/FileManager/URLSession in product files | 1 code hit, note 1 | PASS: 0 hits | PASS: 0 hits |
| (d) test enum/helper in product files | PASS: none | PASS: none | PASS: none |
| (e) identity claims | PASS: sed 's/public //g' GorAVLogLines.swift cmp-equal to in2-19's; visibility.diff 13 added / 13 removed (unified diff, content lines) | PASS: SeekLandingStateMachine.swift cmp-equal to in2-49's; SeekLandingTests.swift and main.swift equal in2-37's and in2-39/seek's once 'nonisolated(unsafe) ' removed | n/a |
| (f) rule vs card case list | n/a | n/a | no contradiction, two flagged extensions, note 2 |

Note 1 (in2-52, (c)): GorAVLogSink.swift:12
`public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`.
A print in a product file, but it is the packet-declared default log sink
whose documented purpose is writing to stdout (README bullet: "public let
gorAVDefaultLogSink ... = { print($0) }"). Reported as a hit with that
context, not counted as a failure.

Note 2 (in2-54, (f)): every case in the card's case list is implemented per
the text (card: current+delta clamped to [0, duration]; nil duration clamps
at 0 only; non-finite current/delta/duration returns current; -20 at 5 s,
+60 past end, NaN/+inf/-inf inputs, delta 0, current past duration — all
present in main.swift's 32 checks and in SeekTarget.swift's guards). Two
extensions beyond the card text, both marked "lab's call" in the file
header: (1) a finite current+delta whose sum overflows to non-finite returns
current (a literal reading of the card's clamp would give duration for +inf);
(2) a negative duration yields 0 (card silent). No case where code and text
contradict.

Count line: 3 returns reviewed. (a) 3 of 3 pass, 24 of 24 sums OK.
(b) 3 of 3 pass (52, 174, 32). (c) 2 of 3 clean, 1 declared-default-sink
print hit. (d) 3 of 3 pass. (e) 2 of 2 applicable pass (4 identity checks).
(f) 1 of 1 reviewed: 0 contradictions, 2 flagged extensions. Failures: 0.

## 1ns-46 status (g)

Not started (never delegated to this worker). Inputs checked and complete:
returns/1ns-9 exists (CameraPipLayoutChecks.swift, CameraWireframeChecks.swift,
CameraPipChecks.swift) and packets/dia-20261207-1415/1ns-21 holds
Wireframe.swift, Pose.swift, PipLayer.swift. Nothing in the inputs blocks;
only staffing.

## Not done

No Swift compile or test run (NOT_RUN, re-read of existing logs only).
No review of 1ns-46 itself (per card). in2-53's main.diff and
SeekLandingTests.diff read only as far as the (e) identities required.

secret scan: clean
