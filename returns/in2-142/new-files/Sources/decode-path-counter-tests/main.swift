import Foundation
import GorAVCore

final class Counter: @unchecked Sendable { var passes = 0; var failures = 0 }
let counter = Counter()
func check(_ c: Bool, _ n: String, _ d: String = "") {
    print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)")
    if c { counter.passes += 1 } else { counter.failures += 1 }
}

// 1 first frame zero-copy: line with yes
var a = DecodePathCounter()
check(a.zeroCopyFrames == 0 && a.cpuFrames == 0, "new counter is at zero")
let l1 = a.note(zeroCopy: true, reason: nil)
check(l1 == "[gorav] decode vt zero-copy=yes reason=none", "first frame yes: line with zero-copy=yes", "\(String(describing: l1))")
check(l1 == GorAVLogLines.decodeLine(zeroCopy: true, reason: nil), "line equals the formatter output byte for byte")
// 2 second frame nil
check(a.note(zeroCopy: true, reason: nil) == nil, "second frame: nil")
check(a.note(zeroCopy: false, reason: "vt-unavailable-platform") == nil, "third frame (cpu, with a reason): still nil, no second line")
check(a.zeroCopyFrames == 2 && a.cpuFrames == 1, "counters exact after three frames (2 zero-copy, 1 cpu)")

// 3 first frame no: line with the token reason
var b = DecodePathCounter()
let l2 = b.note(zeroCopy: false, reason: "vt-native-payload-refused")
check(l2 == "[gorav] decode vt zero-copy=no reason=vt-native-payload-refused", "first frame no: line with zero-copy=no and the token reason", "\(String(describing: l2))")
check(b.note(zeroCopy: true, reason: nil) == nil, "a later zero-copy frame does not print a second line")
check(b.zeroCopyFrames == 1 && b.cpuFrames == 1, "counters exact (1, 1)")

// 4 nil reason prints the default
var c = DecodePathCounter()
check(c.note(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none", "first frame no with nil reason: default placeholder none")
// the reason belongs to the first frame only: a first frame yes keeps yes even if a reason is given
var c2 = DecodePathCounter()
check(c2.note(zeroCopy: true, reason: "x-token") == "[gorav] decode vt zero-copy=yes reason=x-token", "reason is passed through unchanged, even with zero-copy yes")
var c3 = DecodePathCounter()
check(c3.note(zeroCopy: false, reason: "") == "[gorav] decode vt zero-copy=no reason=", "empty reason is passed through, not replaced")

// 5 reset then first frame emits again, counters cleared
a.reset()
check(a.zeroCopyFrames == 0 && a.cpuFrames == 0, "reset clears both counters")
let l3 = a.note(zeroCopy: false, reason: "vt-unavailable-platform")
check(l3 == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform", "after reset the first frame emits a line again (this time no)", "\(String(describing: l3))")
check(a.note(zeroCopy: false, reason: nil) == nil, "and only that first frame")
a.reset(); a.reset()
check(a.note(zeroCopy: true, reason: nil) != nil, "reset twice in a row is the same as once: next frame emits")

// 6 counters exact after a mixed run
var m = DecodePathCounter()
var lines = 0
let pattern: [Bool] = [false, true, true, false, false, true, true, true, false, true]
for z in pattern { if m.note(zeroCopy: z, reason: z ? nil : "t") != nil { lines += 1 } }
check(m.zeroCopyFrames == 6 && m.cpuFrames == 4 && lines == 1, "mixed run of 10 frames: 6 zero-copy, 4 cpu, exactly one line", "\(m.zeroCopyFrames),\(m.cpuFrames),\(lines)")
var big = DecodePathCounter()
var bigLines = 0
for i in 0..<10_000 { if big.note(zeroCopy: i % 3 != 0, reason: nil) != nil { bigLines += 1 } }
check(big.zeroCopyFrames + big.cpuFrames == 10_000 && big.cpuFrames == 3334 && bigLines == 1, "10000 frames: counts add up (6666 zero-copy, 3334 cpu), one line")

print("")
print("TOTAL checks=\(counter.passes + counter.failures) passed=\(counter.passes) failed=\(counter.failures)")
print(counter.failures == 0 ? "ALL PASS" : "FAILURES")
exit(counter.failures == 0 ? 0 : 1)
