# in2-54 return: SeekTarget relative seek resolution (G-014). Lab: in2.
Packet: packets/dia-20261207-1415/in2-54/TASK.md (bridge tip 02a6d68f, treated as data). LAB-BOARD / QUEUE-IN2TINCT last read 2026-12-08 12:33 UTC.

## Files (whole)
- SeekTarget.swift: `public enum SeekTarget { public static func resolve(current:delta:duration:) -> Double }`. Rule: current + delta, clamped to [0, duration]; duration nil clamps at 0 only; non-finite current, delta or duration returns current.
- main.swift: test host, imports GorAVCore. 32 checks, each prints a PASS or FAIL line with got and want.
- run-swift6.log, run-swift5.log: executed logs.

## EXECUTED (Linux Swift 6.0.3)
Built as a module (`swiftc -swift-version N -parse-as-library -module-name GorAVCore -emit-module -c SeekTarget.swift -wmo`, then `swiftc -swift-version N -I . main.swift GorAVCore.o`). N=6 and N=5: exit 0, 32 checks, 32 passed, 0 failed, ALL PASS.
Cases: -20 at 5 s gives 0; +60 past the end gives duration; nil duration clamps only at 0 (and has no upper bound); NaN delta, +inf, -inf give current; NaN, +inf, -inf current give current; NaN and +inf duration give current; delta 0 inside the range; current already past duration (delta 0, -10, -80, +10); exact boundaries 0 and duration; zero duration; negative current; huge deltas.
NOT_RUN: placing the file in the gorav tree and any Package.swift change (goreda's); Darwin / macOS.

## Judgment calls (the packet is silent on these; one-line changes if goreda wants otherwise)
1. current + delta overflows to a non-finite sum (for example 1e308 + 1e308): returns current. Without this guard a nil duration would return +inf.
2. Negative duration (not a real duration): the range [0, duration] is empty, the result is 0.
3. Current already past duration with delta 0 returns duration, as the clamp rule says (not current). This is the packet's rule applied literally; a caller that wants "no move when past the end" must handle it.
4. The non-finite current returns current as is, including NaN and infinities (the packet says return current).
