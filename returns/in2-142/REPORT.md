# in2-142 return: DecodePathCounter (in2-55) wired into the decode path

Bridge last read: 2026-12-09 21:58 UTC (tip 03aae2ac). Lab in2. Patches only.

## Base tip (flag)
Card names gorav main 81400b46, not on the bridge. Used snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a (commit d323efd5). Line numbers are against it.

## Call site
Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift, the admitted-frame return in the decode loop: `self.l3DeliveredCount += 1; return .frameDecoded(nf)` at :1341. The zero-copy flag is `zeroCopyVT` (:1195, same block). The open/reset point is :987, where per-session state is cleared (`self.l3DeliveredCount = 0`). Not macOS-only in source (the file builds against CFFmpeg; VT bits are conditional), but it cannot be built on this Linux box: libavformat headers are missing.

## Patch (patches/FFmpegSoftwareDecoder.diff, 3 hunks)
1. :623 new `l3DecodePath = DecodePathCounter()`, `public var decodeLogSink: GorAVLogSink?`, and `decodePathCounts()` returning (zeroCopy, cpu), read under l3OnQueue like the other counters.
2. :987 `l3DecodePath.reset()` next to `l3DeliveredCount = 0` (counts per open, line re-armed; matches in2-55's reset judgment call).
3. :1341 after `l3DeliveredCount += 1`: `note(zeroCopy: zeroCopyVT, reason: l3HW?.receipt.fallbackReason)`; a non-nil line goes to `decodeLogSink?`.
Forbidden calls: the card says "the in2-55 list" but no list is in in2-55's files. I used the banned-API list from returns/1ns-81 (print, Date, ProcessInfo, FileManager, URLSession in product files). The diff and DecodePathCounter.swift have zero hits (grep, EXECUTED). The line goes to an injected sink, nothing prints. If the in2-55 list means something else, tell me which calls.
Counts "readable from the log": the line carries only the first frame's path (in2-55 rule). Totals are readable through `decodePathCounts()`, not from the log. Not invented: no periodic count line was added.

## Conflict with in2-141 (flag)
in2-141's session patch also emits a decode line (after first frame, from the L3 receipt). Apply only one. This card's site is the better one (it sees the frame's real path, in2-141 only the receipt counter). If both go in, drop in2-141's `logDecodePlacement()`; the session should set `decoder.decodeLogSink = session.logSink`.

## Judgment calls
1. Sink is off by default (nil): no behaviour change until a host sets it.
2. `reason` = the receipt's fallbackReason (nil on the hardware path), passed through unchanged as in2-55 requires.
3. A seek does not reset the counter (only open does).

## EXECUTED (Linux, Swift 6.0.3, d323efd5 tree + new files + Package patch)
- `swift build --target GorAVCore` complete (GorAVLogLines, GorAVLogSink, DecodePathCounter in the sources list).
- `swift run decode-path-counter-tests`: TOTAL checks=18 passed=18 failed=0 (DECODEPATH-LOG.txt; in2-55 main.swift unchanged).
- open-intent-dispatch-tests (GorAVCore's other test target): 18/18 PASS.
- Patches dry-run apply cleanly to a fresh copy of the d323efd5 files.

## NOT_RUN
- `swift build --target GorAVFFmpegAdapter` (the call site): fails here before and after my edit: `Sources/CFFmpeg/shim.h:16:10: error: 'libavformat/avformat.h' file not found`. Prerequisite: FFmpeg headers or a Mac. So the decoder hunks are not compiled; `zeroCopyVT` in scope and the Sendable-class property are read from source only.
- Any run that prints the line from a real file.
