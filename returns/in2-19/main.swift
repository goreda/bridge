import Foundation
var failures = 0
var table: [String] = []
func check(_ c: Bool, _ n: String) { print("\(c ? "PASS" : "FAIL") \(n)"); if !c { failures += 1 } }
func row(_ name: String, _ n: Int, _ expected: String, _ got: String) {
    table.append("\(name.padding(toLength: 34, withPad: " ", startingAt: 0)) \(String(n).padding(toLength: 4, withPad: " ", startingAt: 0)) \(expected.padding(toLength: 44, withPad: " ", startingAt: 0)) \(got)")
}
typealias L = GorAVLogLines

// p95, hand computed (nearest-rank, rank = ceil(0.95 n))
var w1 = L.P95Window(); w1.add(timestamp: 5, duration: 0.012)
let g1 = L.presentLine(window: w1, now: 5)
check(g1 == "[gorav] present p95=12.0 over 10 s", "1 sample: rank 1 -> 12.0 ms"); row("p95 n=1 (12 ms)", 1, "rank 1 -> 12.0", g1 ?? "nil")

var w10 = L.P95Window()
for i in [7, 3, 10, 1, 9, 2, 8, 4, 6, 5] { w10.add(timestamp: Double(i) / 10, duration: Double(i) / 1000) }   // 1..10 ms, shuffled
let g10 = L.presentLine(window: w10, now: 1)
check(g10 == "[gorav] present p95=10.0 over 10 s", "10 samples 1..10 ms: rank ceil(9.5)=10 -> max 10.0 ms"); row("p95 n=10 (1..10 ms shuffled)", 10, "rank 10 -> 10.0", g10 ?? "nil")

var w100 = L.P95Window()
for i in (1...100).reversed() { w100.add(timestamp: Double(i) / 100, duration: Double(i) / 1000) }                // 1..100 ms, reversed
let g100 = L.presentLine(window: w100, now: 1)
check(g100 == "[gorav] present p95=95.0 over 10 s", "100 samples 1..100 ms: rank 95 -> 95.0 ms (not 96)"); row("p95 n=100 (1..100 ms reversed)", 100, "rank 95 -> 95.0", g100 ?? "nil")

var w20 = L.P95Window()
for i in 1...20 { w20.add(timestamp: Double(i) / 100, duration: Double(i) / 1000) }
check(L.presentLine(window: w20, now: 1) == "[gorav] present p95=19.0 over 10 s", "20 samples 1..20 ms: rank 19 -> 19.0 ms"); row("p95 n=20 (1..20 ms)", 20, "rank 19 -> 19.0", L.presentLine(window: w20, now: 1) ?? "nil")

// window expiry at exactly 10 s: age 10.0 is expired, 9.999 is in
var we = L.P95Window(); we.add(timestamp: 0, duration: 0.020)
let atEdge = L.presentLine(window: we, now: 10)
let justIn = L.presentLine(window: we, now: 9.999)
check(atEdge == nil, "age exactly 10 s: expired, no line"); row("window age 10.000 s", 1, "expired -> nil", atEdge ?? "nil")
check(justIn == "[gorav] present p95=20.0 over 10 s", "age 9.999 s: still in the window"); row("window age 9.999 s", 1, "in -> 20.0", justIn ?? "nil")
var wm = L.P95Window(); wm.add(timestamp: 0, duration: 0.100); wm.add(timestamp: 5, duration: 0.010)
check(L.presentLine(window: wm, now: 10) == "[gorav] present p95=10.0 over 10 s", "at now=10 the t=0 sample expires and the t=5 sample alone remains"); row("expiry mixed (t=0,t=5) at 10", 2, "only t=5 -> 10.0", L.presentLine(window: wm, now: 10) ?? "nil")
wm.expire(now: 10)
check(wm.samples.count == 1, "expire(now:) frees the expired sample")
var wf = L.P95Window(); wf.add(timestamp: 11, duration: 0.030)
check(L.presentLine(window: wf, now: 10) == nil, "sample stamped after now is not counted")
check(L.presentLine(window: wf, now: 11) == "[gorav] present p95=30.0 over 10 s", "...and is counted at a later now (not pruned)")

// empty window prints no line
check(L.presentLine(window: L.P95Window(), now: 0) == nil, "empty window prints no line"); row("empty window", 0, "nil", "nil")
check(L.presentLine(window: w1, now: .nan) == nil, "non-finite now prints no line")

// non-finite and negative samples dropped
var wd = L.P95Window()
let r1 = wd.add(timestamp: .nan, duration: 0.01), r2 = wd.add(timestamp: 1, duration: .nan)
let r3 = wd.add(timestamp: 1, duration: .infinity), r4 = wd.add(timestamp: .infinity, duration: 0.01), r5 = wd.add(timestamp: 1, duration: -0.01)
check(!r1 && !r2 && !r3 && !r4 && !r5 && wd.samples.isEmpty && wd.droppedCount == 5, "non-finite timestamp/duration and negative duration dropped (5 drops)")
wd.add(timestamp: 2, duration: 0.007)
check(L.presentLine(window: wd, now: 3) == "[gorav] present p95=7.0 over 10 s", "dropped samples do not affect the next valid one"); row("5 dropped + 1 valid (7 ms)", 1, "7.0", L.presentLine(window: wd, now: 3) ?? "nil")

// one decimal rounding
var wr = L.P95Window(); wr.add(timestamp: 0, duration: 0.0166667)
check(L.presentLine(window: wr, now: 1) == "[gorav] present p95=16.7 over 10 s", "16.6667 ms prints 16.7")

// open, decode yes/no, nil reason
check(L.openLine() == "[gorav] open", "open line")
check(L.decodeLine(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none", "decode yes, nil reason")
check(L.decodeLine(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none", "decode no, nil reason (ordinary software path)")
let tokens = ["vt-unavailable-platform", "vt-device-attach-failed", "vt-forced-receive-failure", "vt-frame-transfer-failed", "vt-codec-open-failed", "vt-native-payload-refused"]
for t in tokens {
    check(L.decodeLine(zeroCopy: false, reason: t) == "[gorav] decode vt zero-copy=no reason=\(t)", "decode no, reason token passed through: \(t)")
}
check(L.decodeLine(zeroCopy: true, reason: "vt-codec-open-failed") == "[gorav] decode vt zero-copy=yes reason=vt-codec-open-failed", "decode yes with a reason prints both")
check(L.decodeLine(zeroCopy: false, reason: "") == "[gorav] decode vt zero-copy=no reason=", "empty-string reason is passed through unchanged (not turned into none)")

// ---- in2-19 additions ----
check(L.decodeLine(zeroCopy: false, reason: nil, placeholder: "none") == "[gorav] decode vt zero-copy=no reason=none", "placeholder none (explicit) = default")
check(L.decodeLine(zeroCopy: false, reason: nil, placeholder: "-") == "[gorav] decode vt zero-copy=no reason=-", "placeholder '-' (1ns-12 style), no reason")
check(L.decodeLine(zeroCopy: true, reason: nil, placeholder: "-") == "[gorav] decode vt zero-copy=yes reason=-", "placeholder '-', yes")
check(L.decodeLine(zeroCopy: false, reason: "vt-codec-open-failed", placeholder: "-") == "[gorav] decode vt zero-copy=no reason=vt-codec-open-failed", "a real reason ignores the placeholder")
check(L.decodeLine(zeroCopy: false, reason: nil, placeholder: "") == "[gorav] decode vt zero-copy=no reason=", "empty placeholder printed as given")
check(L.decodeLine(zeroCopy: false, reason: "") == "[gorav] decode vt zero-copy=no reason=", "empty-string reason still passes through unchanged (not the placeholder)")
let bn: [(String, String)] = [("/Users/x/Movies/film.mkv", "film.mkv"), ("film.mkv", "film.mkv"), ("a/b/", "b"), ("/a/b///", "b"), ("", ""), ("/", ""), ("///", ""),
    ("/a", "a"), ("a/", "a"), ("//a//b", "b"), ("/dir with space/My Film (2020).mkv", "My Film (2020).mkv"), ("C:\\x\\y.mkv", "C:\\x\\y.mkv"), ("/a/.hidden", ".hidden"), ("/a/..", ".."), ("/é/ünï.mkv", "ünï.mkv"), ("http://h/p/q.mkv", "q.mkv")]
for (i, e) in bn { check(L.basename(i) == e, "basename \"\(i)\" -> \"\(e)\"") }
check(L.openLine(path: "/Users/x/Movies/film.mkv") == "[gorav] open film.mkv", "open line with a path prints the basename")
check(L.openLine(path: "/a/b/") == "[gorav] open b", "open line, trailing slash")
check(L.openLine(path: "") == "[gorav] open" && L.openLine(path: "///") == "[gorav] open" && L.openLine(path: nil) == "[gorav] open", "open line with no component (empty, only slashes, nil) is the plain line")
check(L.openLine() == "[gorav] open", "openLine() unchanged")

print("")
print("case                               n    expected                                     got")
table.forEach { print($0) }
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
