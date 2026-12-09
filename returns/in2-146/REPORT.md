# in2-146 return: PresentSampler (in2-56) at the presenter call site

Bridge last read: 2026-12-09 21:58 UTC (tip 03aae2ac). Lab in2. Patches only.

## Base tip (flag)
Card names gorav main 81400b46, not on the bridge. Used snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5). Line numbers are against it.

## Does the tree already have a present p95 line? No.
grep of Sources and Tests for p95 / percentile / PresentSampler / "present p95": the only hits are the D8 gate print in Sources/session-venue-tests/main.swift:134-143 (a test host computing its own p95 from D8Probes rows, #if GORAV_D8_PROBES, CPU submission boundaries only) and none in product code. So the "stop" branch does not apply; I wired it.

## Call site
Sources/GorAVMetalPresenter/core/MetalRenderer.swift, MetalRenderer: `cb.present(drawable)` at :1496 (issue time) and the command buffer's `addCompletedHandler` at :1534 with the `status == .completed` branch (completion). macOS-only (AppKit, Metal): patch for team 2, Mac build NOT_RUN.

## Patch (patches/MetalRenderer.diff)
1. `import GorAVCore` (GorAVMetalPresenter already depends on GorAVCore in Package.swift).
2. New members next to `lock` (:238): `presentStatsLock`, `presentSampler`, `presentLastHeartbeat`, `public var presentLogSink: GorAVLogSink?`, and `notePresentCompleted(issued:)`.
3. After `cb.present(drawable)`: `let presentIssuedAt = ProcessInfo.processInfo.systemUptime`.
4. In the completed handler, `.completed` branch only: `notePresentCompleted(issued: presentIssuedAt)`. It adds the sample, expires old ones, and, if a sink is set and 10 s have passed since the last line, sends `heartbeatLine(now:)` ("[gorav] present p95=... over 10 s") to the sink, outside the lock.
patches/Package.diff: PresentSampler.swift (plus GorAVLogLines/GorAVLogSink, as in in2-52) in GorAVCore's explicit `sources:` and the Linux target present-sampler-tests.

## Judgment calls (flag)
1. Sink is nil by default: no line, no behaviour change, until a host sets `presentLogSink` (for example to gorAVDefaultLogSink).
2. "completed" = the Metal completion handler time (GPU command buffer done), not scanout. Same limit the D8 probes state. issued and completed use one clock (systemUptime, as D8Probes and :1284 do), as in2-56 requires. Errored buffers are not sampled.
3. Heartbeat every 10 s, matching the 10 s window; in2-56 does not fix a cadence. It fires only when a present completes (no timer), so a stalled presenter prints nothing.
4. in2-56 judgment call 1 kept: the window timestamp is the completion time.

## Merge note
in2-141, in2-142 and in2-146 each edit the same `sources:` list of the GorAVCore target in Package.swift (all add GorAVLogLines.swift and GorAVLogSink.swift). Their Package.diff files will not apply one after the other; merge by hand: one list with GorAVLogLines.swift, GorAVLogSink.swift, DecodePathCounter.swift, PresentSampler.swift, SeekTarget.swift.

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + new files + Package patch)
- `swift build --target GorAVCore` complete.
- `swift run present-sampler-tests`: TOTAL checks=19 passed=19 failed=0 (PRESENTSAMPLER-LOG.txt; in2-56 main.swift unchanged).
- open-intent-dispatch-tests (GorAVCore's other test target): 18/18 PASS.
- Patches dry-run apply cleanly to a fresh copy of the d323efd5 files.

## NOT_RUN
- GorAVMetalPresenter build with the renderer patch and gorav-metal-check (macOS only). Prerequisite: Mac with Xcode. `ProcessInfo` use in the renderer is outside the pure-file rule; the pure files (PresentSampler, GorAVLogLines) have none.
- Any run that prints the line from a real presenter.
