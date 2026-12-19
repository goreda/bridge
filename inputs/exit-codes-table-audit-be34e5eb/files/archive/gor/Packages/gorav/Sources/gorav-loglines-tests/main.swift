// gorav-loglines-tests: Linux-runnable vectors for GorAVLogLines and
// DecodePathCounter. Exit code is the failure count.
import Foundation
import GorAVCore

var failures = 0
let check: (Bool, String) -> Void = { cond, name in
    if cond { print("PASS \(name)") } else { failures += 1; print("FAIL \(name)") }
}

// Formatter strings exact.
check(GorAVLogLines.openLine(path: "/media/clip one.mkv") == "[gorav] open clip one.mkv", "open line basename")
check(GorAVLogLines.openLine(path: nil) == "[gorav] open", "open line nil path")
check(GorAVLogLines.openLine(path: "") == "[gorav] open", "open line empty path")
check(GorAVLogLines.openLine(path: "///") == "[gorav] open", "open line slashes only")
check(GorAVLogLines.openLine(path: "plain.mkv") == "[gorav] open plain.mkv", "open line bare name")
check(GorAVLogLines.openLine(path: "/a/b/") == "[gorav] open b", "open line trailing slashes")
check(GorAVLogLines.decodeLine(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none", "decode yes nil reason")
check(GorAVLogLines.decodeLine(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none", "decode no nil reason")
check(GorAVLogLines.decodeLine(zeroCopy: false, reason: "vt-unsupported") == "[gorav] decode vt zero-copy=no reason=vt-unsupported", "decode no token reason")
check(GorAVLogLines.decodeLine(zeroCopy: true, reason: "vt-native-payload-refused") == "[gorav] decode vt zero-copy=yes reason=vt-native-payload-refused", "decode yes token reason")

// Empty window: present line absent.
check(GorAVLogLines.presentLine(window: GorAVLogLines.P95Window(), now: 100) == nil, "present empty window absent")

// Nearest-rank n=1: that sample.
var w1 = GorAVLogLines.P95Window()
w1.add(timestamp: 0, duration: 0.004)
check(GorAVLogLines.presentLine(window: w1, now: 5) == "[gorav] present p95=4.0 over 10 s", "present n=1 sample")

// Nearest-rank n=10: the maximum.
var w10 = GorAVLogLines.P95Window()
for i in 1...10 { w10.add(timestamp: 0, duration: Double(i) / 1000) }
check(GorAVLogLines.presentLine(window: w10, now: 5) == "[gorav] present p95=10.0 over 10 s", "present n=10 max")

// Nearest-rank n=100: the 95th smallest.
var w100 = GorAVLogLines.P95Window()
for i in 1...100 { w100.add(timestamp: 0, duration: Double(i) / 1000) }
check(GorAVLogLines.presentLine(window: w100, now: 5) == "[gorav] present p95=95.0 over 10 s", "present n=100 rank95")

// A sample whose age is exactly 10 s is excluded; 9.999 s is still in.
var wAge = GorAVLogLines.P95Window()
wAge.add(timestamp: 90, duration: 0.005)
check(GorAVLogLines.presentLine(window: wAge, now: 100) == nil, "age exactly 10 s excluded")
var wAge2 = GorAVLogLines.P95Window()
wAge2.add(timestamp: 90.001, duration: 0.005)
check(GorAVLogLines.presentLine(window: wAge2, now: 100) == "[gorav] present p95=5.0 over 10 s", "age 9.999 s in window")

// Dropped samples: non-finite timestamp, negative duration.
var wDrop = GorAVLogLines.P95Window()
check(wDrop.add(timestamp: .nan, duration: 0.1) == false && wDrop.droppedCount == 1, "non-finite timestamp dropped")
check(wDrop.add(timestamp: 1, duration: -0.1) == false && wDrop.droppedCount == 2, "negative duration dropped")

// DecodePathCounter: first frame yes emits, second frame nil, counts exact.
var c = DecodePathCounter()
check(c.note(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none", "counter first frame emits yes")
check(c.note(zeroCopy: false, reason: nil) == nil, "counter second frame nil")
check(c.zeroCopyFrames == 1 && c.cpuFrames == 1, "counter counts exact")

// First frame no with a token reason.
var c2 = DecodePathCounter()
check(c2.note(zeroCopy: false, reason: "vt-unsupported") == "[gorav] decode vt zero-copy=no reason=vt-unsupported", "counter first frame no token reason")

// reset() then first frame again emits; counters cleared.
c2.reset()
check(c2.note(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none", "counter reset re-emits")
check(c2.zeroCopyFrames == 1 && c2.cpuFrames == 0, "counter reset clears counts")

// M1a open record for the product seam: shape, basename rule, placeholder.
check(GorAVLogLines.openLine(path: "/media/clip one.mkv", candidate: "sw") == "[gorav] open file=clip one.mkv candidate=sw", "seam open line basename")
check(GorAVLogLines.openLine(path: "/a/b/", candidate: "vt") == "[gorav] open file=b candidate=vt", "seam open line trailing slashes")
check(GorAVLogLines.openLine(path: nil, candidate: "sw") == "[gorav] open file=- candidate=sw", "seam open line nil path placeholder")
check(GorAVLogLines.openLine(path: "///", candidate: "sw") == "[gorav] open file=- candidate=sw", "seam open line slashes only placeholder")
check(GorAVLogLines.openLine(path: "b.mkv", candidate: "vt") != GorAVLogLines.openLine(path: "b.mkv"), "seam open line is not the shell shape")

// M1a first-frame line: exact format, the one-shot gate, and no invented number.
check(GorAVFirstFrameLine.line(milliseconds: 0) == "[gorav] first-frame ms=0.0", "first-frame zero")
check(GorAVFirstFrameLine.line(milliseconds: 12.34) == "[gorav] first-frame ms=12.3", "first-frame one decimal")
check(GorAVFirstFrameLine.line(milliseconds: 1234.56) == "[gorav] first-frame ms=1234.6", "first-frame four digits")
check(GorAVFirstFrameLine.line(milliseconds: nil) == nil, "first-frame nil is silent")
check(GorAVFirstFrameLine.line(milliseconds: -1) == nil, "first-frame negative is silent")
check(GorAVFirstFrameLine.line(milliseconds: .infinity) == nil, "first-frame infinite is silent")
check(GorAVFirstFrameLine.line(milliseconds: .nan) == nil, "first-frame nan is silent")
check(GorAVFirstFrameLine.milliseconds(fromUptime: 1_000_000, toUptime: 13_500_000) == 12.5, "first-frame uptime delta in ms")
check(GorAVFirstFrameLine.milliseconds(fromUptime: 5, toUptime: 4) == nil, "first-frame backwards reading is not a duration")
var fg = GorAVFirstFrameLine.Gate()
check(fg.take() == true && fg.take() == false && fg.hasEmitted, "first-frame gate takes once per open")
fg.rearm()
check(fg.take() == true, "first-frame gate re-arms on a new open")

print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
