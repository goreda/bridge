# in2-56 return: PresentSampler (G-003, M1a counter 2). Lab: in2.
Packet: packets/dia-20261207-1415/in2-56/TASK.md (bridge tip 2818cd0d, treated as data). LAB-BOARD / QUEUE-IN2TINCT last read 2026-12-08 12:43 UTC.
Input: returns/in2-52 GorAVLogLines.swift and GorAVLogSink.swift from the bridge (sha256 9189f43f... and 02b300ed..., byte-identical to what I built with). Not changed, not returned again.

## Files (whole)
- PresentSampler.swift: `public struct PresentSampler` wrapping GorAVLogLines.P95Window. `noteSubmit(issued:completed:)` adds one sample, duration = completed - issued, timestamp = completed (seconds). `heartbeatLine(now:) -> String?` is GorAVLogLines.presentLine on the window, nil when empty. `droppedCount` (from the window) counts negative and non-finite samples, which are not added. Also `window` (read only) and `expire(now:)`.
- main.swift: test host of its own (in2-52's main.swift untouched), imports GorAVCore.
- run-swift6.log, run-swift5.log.

## EXECUTED (Linux Swift 6.0.3)
Built as a GorAVCore module (GorAVLogLines + GorAVLogSink + PresentSampler, `-parse-as-library -module-name GorAVCore -emit-module -wmo`), host linked against it. -swift-version 6 and 5: exit 0, 19 checks, 19 passed, 0 failed, ALL PASS; logs byte-identical.
Cases: one sample per accepted present (count, timestamp, duration, order, zero duration valid); heartbeat nil on an empty window and when all samples aged out; p95 values (n=1 250.0, n=10 500.0, n=100 95.0) and line equal to the formatter output; window expiry at exactly 10 s (age 10 s excluded, 10 s minus 1 ms in, expire frees it, mixed pair); drops: negative duration, NaN issued, NaN completed, +inf completed, -inf issued, inf minus inf: none added, exactly 6 counted; a valid sample after drops counts and the drop count stays 6.
NOT_RUN: Package.swift, test target registration, presenter call sites (team 2, M1a-3); Darwin / macOS.

## Judgment calls (the packet is silent)
1. The window timestamp is `completed` (the moment the present finished), not `issued`.
2. No automatic expiry: samples stay until the caller calls expire(now:) (once per heartbeat is enough). Auto-expiry inside noteSubmit is possible but would change what an out-of-order query sees; left to goreda.
3. I added `window` (read only) and `expire(now:)` beyond the two functions the packet names, so the tests and the presenter can read the samples and free memory. Delete them if the surface must stay at two functions plus droppedCount.
