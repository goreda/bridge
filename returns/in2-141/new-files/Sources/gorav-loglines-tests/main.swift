import Foundation
import GorAVCore

final class Counter: @unchecked Sendable { var passes = 0; var failures = 0 }
let counter = Counter()
func check(_ c: Bool, _ n: String) { print("\(c ? "PASS" : "FAIL") \(n)"); if c { counter.passes += 1 } else { counter.failures += 1 } }
typealias L = GorAVLogLines

final class Box: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [String] = []
    func add(_ s: String) { lock.lock(); items.append(s); lock.unlock() }
    var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
}

// 1 sink gets exactly the formatter string
let box = Box()
let sink: GorAVLogSink = { box.add($0) }
let openS = L.openLine(path: "/a/b.mkv")
sink(openS)
let decS = L.decodeLine(zeroCopy: true, reason: nil)
sink(decS)
var wS = L.P95Window(); wS.add(timestamp: 1, duration: 0.012)
let presS = L.presentLine(window: wS, now: 1) ?? "nil"
sink(presS)
check(box.all == ["[gorav] open b.mkv", "[gorav] decode vt zero-copy=yes reason=none", "[gorav] present p95=12.0 over 10 s"], "sink receives exactly the three formatter strings, in order, unchanged")
check(box.all[0] == openS && box.all[1] == decS && box.all[2] == presS, "sink strings equal the formatter return values byte for byte")

// 1b default sink prints the string and one newline to stdout (stdout redirected to a temp file)
do {
    let path = NSTemporaryDirectory() + "gorav-sink-\(getpid()).txt"
    fflush(nil)
    let saved = dup(1)
    let fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0o600)
    dup2(fd, 1); close(fd)
    gorAVDefaultLogSink("[gorav] open x.mkv")
    gorAVDefaultLogSink(L.decodeLine(zeroCopy: false, reason: "vt-unavailable-platform"))
    fflush(nil)
    dup2(saved, 1); close(saved)
    let got = (try? String(contentsOfFile: path, encoding: .utf8)) ?? "<unreadable>"
    try? FileManager.default.removeItem(atPath: path)
    check(got == "[gorav] open x.mkv\n[gorav] decode vt zero-copy=no reason=vt-unavailable-platform\n", "default sink writes each string plus one newline to stdout")
}

// 2 open line
check(L.openLine(path: nil) == "[gorav] open", "open nil path: plain open line")
check(L.openLine(path: "") == "[gorav] open", "open empty path: plain open line")
check(L.openLine(path: "///") == "[gorav] open", "open only-slashes path: plain open line")
check(L.openLine(path: "/movies/a b.mkv") == "[gorav] open a b.mkv", "open path: basename printed")
check(L.openLine(path: "clip.mp4") == "[gorav] open clip.mp4", "open bare name")

// 3 decode lines
check(L.decodeLine(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none", "decode yes, nil reason -> placeholder none")
check(L.decodeLine(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none", "decode no, nil reason -> placeholder none")
check(L.decodeLine(zeroCopy: true, reason: "vt-native-payload-refused") == "[gorav] decode vt zero-copy=yes reason=vt-native-payload-refused", "decode yes, token reason")
check(L.decodeLine(zeroCopy: false, reason: "vt-unavailable-platform") == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform", "decode no, token reason")
check(L.decodeLine(zeroCopy: false, reason: nil, placeholder: "-") == "[gorav] decode vt zero-copy=no reason=-", "decode nil reason, placeholder -")
check(L.decodeLine(zeroCopy: true, reason: "", placeholder: "-") == "[gorav] decode vt zero-copy=yes reason=", "decode empty reason is passed through, not replaced")

// 4 present line absent on empty window
check(L.presentLine(window: L.P95Window(), now: 0) == nil, "present: no line on an empty window")
check(L.P95Window().p95Milliseconds(now: 5) == nil, "p95Milliseconds nil on an empty window")

// 5 nearest-rank p95
var w1 = L.P95Window(); w1.add(timestamp: 5, duration: 0.012)
check(L.presentLine(window: w1, now: 5) == "[gorav] present p95=12.0 over 10 s", "p95 n=1: that sample, 12.0 ms")
var w10 = L.P95Window()
for i in [7, 3, 10, 1, 9, 2, 8, 4, 6, 5] { w10.add(timestamp: Double(i) / 10, duration: Double(i) / 1000) }
check(L.presentLine(window: w10, now: 1) == "[gorav] present p95=10.0 over 10 s", "p95 n=10 (1..10 ms shuffled): rank 10, 10.0 ms")
var w100 = L.P95Window()
for i in (1...100).reversed() { w100.add(timestamp: Double(i) / 100, duration: Double(i) / 1000) }
check(L.presentLine(window: w100, now: 1) == "[gorav] present p95=95.0 over 10 s", "p95 n=100 (1..100 ms reversed): rank 95, 95.0 ms")
check(w100.inWindow(now: 1).count == 100 && w100.samples.count == 100 && w100.droppedCount == 0, "public samples, droppedCount and inWindow readable from the consumer module")

// 6 age exactly 10 s excluded
var we = L.P95Window(); we.add(timestamp: 0, duration: 0.020)
check(L.presentLine(window: we, now: 10) == nil, "sample of age exactly 10 s is excluded (no line)")
check(we.inWindow(now: 10).isEmpty, "inWindow at age exactly 10 s is empty")
check(L.presentLine(window: we, now: 9.999) == "[gorav] present p95=20.0 over 10 s", "sample of age 9.999 s is still in")
we.expire(now: 10)
check(we.samples.isEmpty, "expire(now: 10) frees the age-10 sample")

// 7 drops and equality through the public API
var wd = L.P95Window()
let r = [wd.add(timestamp: .nan, duration: 0.01), wd.add(timestamp: 1, duration: .nan), wd.add(timestamp: 1, duration: -0.01)]
check(r == [false, false, false] && wd.droppedCount == 3 && wd.samples.isEmpty, "non-finite and negative samples dropped and counted")
var a = L.P95Window(), b = L.P95Window()
a.add(timestamp: 1, duration: 0.01); b.add(timestamp: 1, duration: 0.01)
check(a == b, "P95Window == is usable from the consumer module")

print("")
print("TOTAL checks=\(counter.passes + counter.failures) passed=\(counter.passes) failed=\(counter.failures)")
print(counter.failures == 0 ? "ALL PASS" : "FAILURES")
exit(counter.failures == 0 ? 0 : 1)
