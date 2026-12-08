# in2-52 return: GorAVLogLines public API and GorAVLogSink seam (G-001, M1a-1). Lab: in2.
Packet: packets/dia-20261207-1415/in2-52/TASK.md (bridge tip 02a6d68f, treated as data). LAB-BOARD / QUEUE-IN2TINCT last read 2026-12-08 12:32 UTC.

## Files (whole)
- GorAVLogLines.swift: the in2-19 r2 file (returns/in2-19, byte-identical to returns/in2-40/product) with visibility changes only: `public` on the enum, openLine(path:), decodeLine(zeroCopy:reason:placeholder:), presentLine(window:now:), P95Window, init, add, expire, inWindow, p95Milliseconds, ==, and `public private(set)` on samples and droppedCount.
- GorAVLogLines.visibility.diff: unified diff against the input. 13 changed lines, each only adds `public `. Check: stripping `public ` from the new file reproduces the input exactly (done, no difference).
- GorAVLogSink.swift: `public typealias GorAVLogSink = @Sendable (String) -> Void` and `public let gorAVDefaultLogSink: GorAVLogSink = { print($0) }`.
- main.swift: test host for the new target gorav-loglines-tests. It imports GorAVCore only (plus Foundation).
- run-swift6.log, run-swift5.log: executed logs. regression-in2-19-main.log: the in2-19 test host run unchanged against the new file.

## EXECUTED (Linux Swift 6.0.3, swiftc)
- Built as a real module: `swiftc -swift-version N -parse-as-library -module-name GorAVCore -emit-module -c GorAVLogLines.swift GorAVLogSink.swift -wmo`, then `swiftc -swift-version N -I . main.swift GorAVCore.o`. N=6 and N=5: both exit 0, 26 checks, 26 passed, 0 failed, ALL PASS. Because the test host is a separate module, it also shows that every needed symbol is reachable through the public API.
- Cases: sink receives exactly the formatter strings (3 lines, in order, byte equal); default sink writes string plus one newline to stdout (stdout redirected to a temp file); open with nil, empty and only-slash path, a path and a bare name; decode yes and no with nil reason and with a token reason, placeholder "-", empty reason passes through; present line absent on an empty window; nearest-rank p95 for n=1 (12.0), n=10 (10.0), n=100 (95.0); sample of age exactly 10 s excluded (9.999 s still in); expire frees it; drops counted; == usable.
- Regression: the in2-19 main.swift compiled with the new GorAVLogLines.swift (`swiftc GorAVLogLines.swift main.swift`): 52 PASS lines, ALL PASS, same as the in2-19 return.

## NOT_RUN
- The git mv into Sources/GorAVCore, Package.swift (GorAVCore sources list, the gorav-loglines-tests target), the path-keyed policy or ledger rows, and any wiring of a sink into GorAVEmbeddedShell: goreda's, not compiled here (no Package.swift edited).
- Darwin / macOS.
- Prerequisite: the formatter file "as it stands in the gorav tree" is the in2-19 / in2-40 copy I hold; I did not have the gorav tree. If the tree copy has drifted from returns/in2-19, the visibility diff will not apply cleanly; re-apply the 13 `public` additions.

## Judgment calls (flag, none decided for goreda)
1. openLine() (no argument) and basename(_:) and windowSeconds stay internal: the packet lists openLine(path:) only. Making openLine() public is one word if wanted.
2. The default sink name gorAVDefaultLogSink and its form (a global `let`) are the lab's pick. @Sendable as the packet states; it builds in Swift 6 and 5 modes.
3. The stdout redirect in the sink test uses dup2 and fflush(nil), POSIX, Linux and Darwin both.
