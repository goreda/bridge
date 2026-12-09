# in2-141 return: GorAVLogLines + GorAVLogSink (in2-52) fed from the gorav session

Bridge last read: 2026-12-09 21:48 UTC (tip 03aae2ac). Lab in2. Patches only.

## Base tip (flag)
Card names gorav main 81400b46, not on the bridge. Used snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5). Line numbers are against it.

## Finding that changes the card: there are no existing "[gorav] ..." lines to replace
grep for the literal "[gorav" in all Sources and Tests of d323efd5 (product, executables, tests): zero hits. The closest existing text is `VTRECEIPT ...` (L3HardwareDecode.swift:45, a run-report row read by e1-vt-live-gate) and executables printing "opened: codec=..." (gorav-first-frame, frame-dump, playback-test, audio-test). I did not touch those: they are a different contract (ops report, probe output). So this patch FEEDS the new lines from the session; nothing is replaced. Behaviour is unchanged by default.

## Sites changed (all in Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift, macOS-only)
1. :222 to :225 new `public var logSink: GorAVLogSink?` (nil by default = no output) and `decodeLogged`. To print, the host sets `session.logSink = gorAVDefaultLogSink`.
2. :563 `open(path:)` after `onEvent?(.opened)`: `logSink?(GorAVLogLines.openLine(path: path))` -> "[gorav] open <basename>".
3. :898 `openRemote(id:)` after `onEvent?(.opened)`: `openLine(path: nil)` -> "[gorav] open". The remote id is deliberately not logged (could be a URL).
4. :1360 `acceptFirstFrame` calls new `logDecodePlacement()` (about :1362 to :1373 after patch): once per session, after the first presented frame, reads `decoder.l3RunReport(session:)?.hardware` and logs `decodeLine(zeroCopy: vtFramesZeroCopy > 0, reason: fallbackReason)`; no receipt (software file) -> "zero-copy=no reason=none".
Not wired: `GorAVLogLines.presentLine` (the "present p95" line). The pump exposes no per-frame present duration (only livePresentedCount and terminal PumpStats), so there is nothing to feed P95Window. Needs a new pump-side timing source; reported, not invented.

## Files
- new-files/Sources/GorAVCore/GorAVLogLines.swift and GorAVLogSink.swift: byte-identical to returns/in2-52.
- patches/Package.diff: adds both to GorAVCore's explicit `sources:` list; adds the Linux test target gorav-loglines-tests (in2-52 main.swift, unchanged).
- patches/GorAVEmbeddedSession.diff: the four hunks above.

## Judgment calls (flag)
1. Default sink is off (nil), not print: turning logging on by default would add stdout lines to the app. One line to change.
2. Decode line is emitted at first frame, not at open, because zero-copy and fallback reason are only known after decode starts. `vtFramesZeroCopy > 0` is my reading of "zero-copy"; the armed flag (`zeroCopyArmed`) is not on the receipt.
3. `decoder.l3RunReport(session:)` runs `l3OnQueue` (a queue hop) from the main actor in acceptFirstFrame; whether that can block was not checked. UNVERIFIED, compile/run on a Mac.
4. `decodeLogged` is never reset: assumes one open per session object. A re-open on the same object would not log decode again.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + new files + Package patch)
- `swift build --target GorAVCore` complete.
- `swift run gorav-loglines-tests`: TOTAL checks=26 passed=26 failed=0 (LOGLINES-LOG.txt).
- GorAVCore's other test target open-intent-dispatch-tests: 18/18 PASS.
- Patches dry-run apply cleanly to a fresh copy of the d323efd5 files.

## NOT_RUN
- GorAVEmbeddedShell build with the session patch (AppKit/Metal/FFmpeg). Prerequisite: Mac with Xcode + FFmpeg.
- GorAVFFmpegAdapter / admission-tests on Linux: fail on missing libavformat headers (CFFmpeg).
- Any run that prints the lines from a real open.
