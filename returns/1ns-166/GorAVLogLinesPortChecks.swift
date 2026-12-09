// 1ns-166: port of the returns/in2-52 main.swift checks (GorAVLogLines public
// API + GorAVLogSink seam, G-001 / M1a-1) into the existing gorav
// open-url-tests target, in the style of the target: check(label, ok) bumps
// the shared passed/failed counters and prints FAIL lines. No product file
// is changed; the modules under test (GorAVLogLines.swift, GorAVLogSink.swift,
// byte-identical to returns/in2-52) ride as target sources until goreda's
// git mv into Sources/GorAVCore.
import Foundation

enum LogLinesPortChecks {
    typealias L = GorAVLogLines

    final class Box: @unchecked Sendable {
        private let lock = NSLock()
        private var items: [String] = []
        func add(_ s: String) { lock.lock(); items.append(s); lock.unlock() }
        var all: [String] { lock.lock(); defer { lock.unlock() }; return items }
    }

    static func run() {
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
        check("loglines.sink receives exactly the three formatter strings, in order, unchanged",
              box.all == ["[gorav] open b.mkv", "[gorav] decode vt zero-copy=yes reason=none", "[gorav] present p95=12.0 over 10 s"])
        check("loglines.sink strings equal the formatter return values byte for byte",
              box.all[0] == openS && box.all[1] == decS && box.all[2] == presS)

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
            check("loglines.default sink writes each string plus one newline to stdout",
                  got == "[gorav] open x.mkv\n[gorav] decode vt zero-copy=no reason=vt-unavailable-platform\n")
        }

        // 2 open line
        check("loglines.open nil path: plain open line", L.openLine(path: nil) == "[gorav] open")
        check("loglines.open empty path: plain open line", L.openLine(path: "") == "[gorav] open")
        check("loglines.open only-slashes path: plain open line", L.openLine(path: "///") == "[gorav] open")
        check("loglines.open path: basename printed", L.openLine(path: "/movies/a b.mkv") == "[gorav] open a b.mkv")
        check("loglines.open bare name", L.openLine(path: "clip.mp4") == "[gorav] open clip.mp4")

        // 3 decode lines
        check("loglines.decode yes, nil reason -> placeholder none", L.decodeLine(zeroCopy: true, reason: nil) == "[gorav] decode vt zero-copy=yes reason=none")
        check("loglines.decode no, nil reason -> placeholder none", L.decodeLine(zeroCopy: false, reason: nil) == "[gorav] decode vt zero-copy=no reason=none")
        check("loglines.decode yes, token reason", L.decodeLine(zeroCopy: true, reason: "vt-native-payload-refused") == "[gorav] decode vt zero-copy=yes reason=vt-native-payload-refused")
        check("loglines.decode no, token reason", L.decodeLine(zeroCopy: false, reason: "vt-unavailable-platform") == "[gorav] decode vt zero-copy=no reason=vt-unavailable-platform")
        check("loglines.decode nil reason, placeholder -", L.decodeLine(zeroCopy: false, reason: nil, placeholder: "-") == "[gorav] decode vt zero-copy=no reason=-")
        check("loglines.decode empty reason is passed through, not replaced", L.decodeLine(zeroCopy: true, reason: "", placeholder: "-") == "[gorav] decode vt zero-copy=yes reason=")

        // 4 present line absent on empty window
        check("loglines.present: no line on an empty window", L.presentLine(window: L.P95Window(), now: 0) == nil)
        check("loglines.p95Milliseconds nil on an empty window", L.P95Window().p95Milliseconds(now: 5) == nil)

        // 5 nearest-rank p95
        var w1 = L.P95Window(); w1.add(timestamp: 5, duration: 0.012)
        check("loglines.p95 n=1: that sample, 12.0 ms", L.presentLine(window: w1, now: 5) == "[gorav] present p95=12.0 over 10 s")
        var w10 = L.P95Window()
        for i in [7, 3, 10, 1, 9, 2, 8, 4, 6, 5] { w10.add(timestamp: Double(i) / 10, duration: Double(i) / 1000) }
        check("loglines.p95 n=10 (1..10 ms shuffled): rank 10, 10.0 ms", L.presentLine(window: w10, now: 1) == "[gorav] present p95=10.0 over 10 s")
        var w100 = L.P95Window()
        for i in (1...100).reversed() { w100.add(timestamp: Double(i) / 100, duration: Double(i) / 1000) }
        check("loglines.p95 n=100 (1..100 ms reversed): rank 95, 95.0 ms", L.presentLine(window: w100, now: 1) == "[gorav] present p95=95.0 over 10 s")
        check("loglines.public samples, droppedCount and inWindow readable from the consumer module",
              w100.inWindow(now: 1).count == 100 && w100.samples.count == 100 && w100.droppedCount == 0)

        // 6 age exactly 10 s excluded
        var we = L.P95Window(); we.add(timestamp: 0, duration: 0.020)
        check("loglines.sample of age exactly 10 s is excluded (no line)", L.presentLine(window: we, now: 10) == nil)
        check("loglines.inWindow at age exactly 10 s is empty", we.inWindow(now: 10).isEmpty)
        check("loglines.sample of age 9.999 s is still in", L.presentLine(window: we, now: 9.999) == "[gorav] present p95=20.0 over 10 s")
        we.expire(now: 10)
        check("loglines.expire(now: 10) frees the age-10 sample", we.samples.isEmpty)

        // 7 drops and equality through the public API
        var wd = L.P95Window()
        let r = [wd.add(timestamp: .nan, duration: 0.01), wd.add(timestamp: 1, duration: .nan), wd.add(timestamp: 1, duration: -0.01)]
        check("loglines.non-finite and negative samples dropped and counted", r == [false, false, false] && wd.droppedCount == 3 && wd.samples.isEmpty)
        var a = L.P95Window(), b = L.P95Window()
        a.add(timestamp: 1, duration: 0.01); b.add(timestamp: 1, duration: 0.01)
        check("loglines.P95Window == is usable from the consumer module", a == b)
    }
}
