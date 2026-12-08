# in2-53 return: seek-landing test host builds under Swift 6 (G-013, Swift 6 follow-up F2). Lab: in2.
Packet: packets/dia-20261207-1415/in2-53/TASK.md (bridge tip 02a6d68f, treated as data). LAB-BOARD / QUEUE-IN2TINCT last read 2026-12-08 12:34 UTC.

## Reconciliation first (the packet premise is already met)
The packet asks to remove the in-module SeekLandingTests from SeekLandingStateMachine.swift. Current source: that move was done in in2-37, and returns/in2-49/SeekLandingStateMachine.swift (sha256 555c9dcba3abe27d..., the base the packet names) has no test code and no print; its only mention of SeekLandingTests is the line 5 comment. So the machine file needs no change. I return it byte-identical (same sha256), with no diff file because there is nothing to diff.
What actually fails under -swift-version 6 on the current inputs (in2-49 machine file, in2-37 ExactElapsed, SeekTagAdapter, SeekLandingTests, in2-39/seek main.swift) is the failure counters, four mutable globals. Exact errors in swift6-errors-before.txt:
- SeekLandingTests.swift:18 `private static var failures`: not concurrency-safe.
- main.swift:3 `var failures`, :173 `var table4`, :249 `var table5`: main actor-isolated, mutated from a nonisolated function.

## Files (whole)
- SeekLandingTests.swift: one line changed, `nonisolated(unsafe) private static var failures = 0` (SeekLandingTests.diff).
- main.swift: three lines changed, `nonisolated(unsafe)` on failures, table4, table5 (main.diff). This is the test host of the seek-landing-tests target.
- SeekLandingStateMachine.swift: unchanged, byte-identical to returns/in2-49.
- Inputs not repeated, unchanged: ExactElapsed.swift (sha256 fb318c21...) and SeekTagAdapter.swift (bcf004e3...) from returns/in2-37, byte-identical to what I built with.
- Logs: run-swift6.log, run-plain.log, run-swift5.log (after), run-before-swift5.log (before), swift6-errors-before.txt.

## EXECUTED (Linux Swift 6.0.3)
`swiftc [-swift-version N] -module-name SeekHost -o h ExactElapsed.swift SeekLandingStateMachine.swift SeekTagAdapter.swift SeekLandingTests.swift main.swift && ./h`
- forced -swift-version 6: builds with no error and no warning, ALL PASS (r4), 174 PASS, 0 FAIL, exit 0.
- plain (6.0.3 default, which is Swift 5 mode): same. -swift-version 5: same.
- Case count before (unchanged inputs, swift 5 mode, same module name): 174 PASS. After, all three modes: 174 PASS. The four logs are byte-identical to each other (cmp), so the list of cases and every printed line are unchanged. The unchanged inputs do not build at all in Swift 6 mode (errors above).
NOT_RUN: Darwin / macOS and Xcode toolchains (prerequisite: `nonisolated(unsafe)` needs Swift 5.10 or later); the 20-file module build with the Package.swift test target; copying into the gorav tree (goreda's, no Package.swift touched).

## Judgment calls
1. Reported the stale premise instead of editing the machine file; nothing was removed.
2. Used `nonisolated(unsafe)` (the packet allows it or a final class). It is the smallest change and leaves every call site as it was. It is safe here because the host is single threaded; a final class counter is the alternative if goreda prefers no unsafe annotation.
3. The test target hosts SeekLandingTests via main.swift calling SeekLandingTests.run(), as in in2-39; no new file layout.
