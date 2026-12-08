# in2-55 return: DecodePathCounter (G-002, M1a counter 1). Lab: in2.
Packet: packets/dia-20261207-1415/in2-55/TASK.md (bridge tip 2818cd0d, treated as data). LAB-BOARD / QUEUE-IN2TINCT last read 2026-12-08 12:42 UTC.
Input: returns/in2-52 GorAVLogLines.swift and GorAVLogSink.swift from the bridge (sha256 9189f43f... and 02b300ed..., byte-identical to what I built with). Not changed, not returned again.

## Files (whole)
- DecodePathCounter.swift: `public struct DecodePathCounter` with `public private(set) var zeroCopyFrames, cpuFrames`, `public init()`, `public mutating func note(zeroCopy:reason:) -> String?`, `public mutating func reset()`. The line comes from GorAVLogLines.decodeLine; first admitted frame after an open gives the line, later frames nil; zero-copy=yes only if that frame took the zero-copy path. The reason is the caller's, passed through unchanged (nil prints the formatter default none).
- main.swift: test host of its own (in2-52's main.swift untouched), imports GorAVCore.
- run-swift6.log, run-swift5.log.

## EXECUTED (Linux Swift 6.0.3)
Built as a GorAVCore module (GorAVLogLines + GorAVLogSink + DecodePathCounter, `-parse-as-library -module-name GorAVCore -emit-module -wmo`), test host linked against it. -swift-version 6 and 5: exit 0, 18 checks, 18 passed, 0 failed, ALL PASS; the two logs are byte-identical.
Cases: first frame yes gives a line with zero-copy=yes; second frame nil (also a later cpu frame with a reason: nil); first frame no gives the token reason; nil reason prints none; empty reason passed through; reset then first frame emits again (also reset twice); counters exact after a mixed run (10 frames: 6 zero-copy, 4 cpu, one line) and after 10000 frames.
NOT_RUN: Package.swift, test target registration, shell call sites (team 2, M1a-2); Darwin / macOS.

## Judgment call (the packet is silent)
reset() clears the two counters as well as re-arming the line. The packet says reset is called on every open and the counters are checked after a mixed run, so I read "counts per open". If the counters should survive an open (whole-session totals), reset() would only re-arm the line: remove the two assignments.
