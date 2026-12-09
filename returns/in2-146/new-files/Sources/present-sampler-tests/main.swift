import Foundation
import GorAVCore

final class Counter: @unchecked Sendable { var passes = 0; var failures = 0 }
let counter = Counter()
func check(_ c: Bool, _ n: String, _ d: String = "") {
    print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)")
    if c { counter.passes += 1 } else { counter.failures += 1 }
}

// 1 one sample per accepted present
var s = PresentSampler()
check(s.window.samples.isEmpty && s.droppedCount == 0, "new sampler: no samples, no drops")
s.noteSubmit(issued: 1.0, completed: 1.25)
check(s.window.samples.count == 1 && s.window.samples[0].timestamp == 1.25 && s.window.samples[0].duration == 0.25, "one present: one sample, timestamp = completed, duration = completed - issued")
s.noteSubmit(issued: 2.0, completed: 2.5)
s.noteSubmit(issued: 3.0, completed: 3.125)
check(s.window.samples.count == 3 && s.droppedCount == 0, "three accepted presents: three samples, none dropped")
check(s.window.samples.map { $0.duration } == [0.25, 0.5, 0.125], "durations in order")
s.noteSubmit(issued: 4.0, completed: 4.0)
check(s.window.samples.count == 4 && s.window.samples[3].duration == 0 && s.droppedCount == 0, "zero duration is a valid sample")

// 2 heartbeat nil on an empty window
check(PresentSampler().heartbeatLine(now: 0) == nil, "heartbeat nil on an empty window")
var gone = PresentSampler(); gone.noteSubmit(issued: 0.5, completed: 0.75)
check(gone.heartbeatLine(now: 100) == nil, "heartbeat nil when every sample has aged out")

// 3 line format equals the formatter output, p95 values
var f = PresentSampler()
f.noteSubmit(issued: 0.5, completed: 0.75)
check(f.heartbeatLine(now: 1) == "[gorav] present p95=250.0 over 10 s", "one 0.25 s sample prints p95=250.0")
check(f.heartbeatLine(now: 1) == GorAVLogLines.presentLine(window: f.window, now: 1), "line equals GorAVLogLines.presentLine on the same window")
var n100 = PresentSampler()
for i in (1...100).reversed() { n100.noteSubmit(issued: Double(i) / 100 - Double(i) / 1000, completed: Double(i) / 100) }
let l100 = n100.heartbeatLine(now: 1)
check(l100 == "[gorav] present p95=95.0 over 10 s", "100 samples of 1..100 ms: nearest-rank p95 = 95.0 (not 96)", "\(String(describing: l100))")
check(l100 == GorAVLogLines.presentLine(window: n100.window, now: 1), "100-sample line equals the formatter output")
var n10 = PresentSampler()
for i in [7, 3, 10, 1, 9, 2, 8, 4, 6, 5] { n10.noteSubmit(issued: Double(i) - 0.5, completed: Double(i)) }
check(n10.heartbeatLine(now: 10) == "[gorav] present p95=500.0 over 10 s", "10 equal 0.5 s samples: p95 = 500.0")

// 4 window expiry at exactly 10 s
var e = PresentSampler(); e.noteSubmit(issued: 0.5, completed: 0.75)
check(e.heartbeatLine(now: 10.75) == nil, "sample of age exactly 10 s is excluded")
check(e.heartbeatLine(now: 10.749) == "[gorav] present p95=250.0 over 10 s", "age 10 s minus 1 ms is still in")
e.expire(now: 10.75)
check(e.window.samples.isEmpty, "expire(now:) frees the age-10 s sample")
var mix = PresentSampler(); mix.noteSubmit(issued: 0, completed: 0.5); mix.noteSubmit(issued: 5.9, completed: 6)
check(mix.heartbeatLine(now: 10.5) == "[gorav] present p95=100.0 over 10 s", "at now=10.5 the t=0.5 sample (age exactly 10) expires, the t=6 sample alone remains")

// 5 drops counted, exact count
var d = PresentSampler()
d.noteSubmit(issued: 1.0, completed: 0.9)                  // negative duration
d.noteSubmit(issued: .nan, completed: 1.0)                 // NaN issued
d.noteSubmit(issued: 1.0, completed: .nan)                 // NaN completed
d.noteSubmit(issued: 1.0, completed: .infinity)            // inf completed
d.noteSubmit(issued: -.infinity, completed: 1.0)           // -inf issued (duration +inf)
d.noteSubmit(issued: .infinity, completed: .infinity)      // inf - inf = NaN
check(d.droppedCount == 6 && d.window.samples.isEmpty, "negative, NaN and infinite samples: none added, exactly 6 dropped", "\(d.droppedCount)")
check(d.heartbeatLine(now: 2) == nil, "dropped samples leave the window empty: no line")
d.noteSubmit(issued: 1.0, completed: 1.007)
check(d.droppedCount == 6 && d.window.samples.count == 1 && d.heartbeatLine(now: 2) == "[gorav] present p95=7.0 over 10 s", "a valid sample after drops counts normally, drop count unchanged (7.0 ms; 1.007-1.0 rounds to one decimal)")

print("")
print("TOTAL checks=\(counter.passes + counter.failures) passed=\(counter.passes) failed=\(counter.failures)")
print(counter.failures == 0 ? "ALL PASS" : "FAILURES")
exit(counter.failures == 0 ? 0 : 1)
