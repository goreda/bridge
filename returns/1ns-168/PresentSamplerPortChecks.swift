// 1ns-168: port of the returns/in2-56 main.swift checks (PresentSampler,
// backlog G-003, M1a counter 2) into the existing gorav open-url-tests
// target, in the style of the target: check(label, ok) bumps the shared
// passed/failed counters. No product file is changed; the modules under
// test (PresentSampler.swift from returns/in2-56, GorAVLogLines.swift from
// returns/in2-52, both byte-identical) ride as target sources until
// goreda's git mv into Sources/GorAVCore.
import Foundation

enum PresentSamplerPortChecks {
    static func run() {
        // 1 one sample per accepted present
        var s = PresentSampler()
        check("presentsampler.new sampler: no samples, no drops", s.window.samples.isEmpty && s.droppedCount == 0)
        s.noteSubmit(issued: 1.0, completed: 1.25)
        check("presentsampler.one present: one sample, timestamp = completed, duration = completed - issued",
              s.window.samples.count == 1 && s.window.samples[0].timestamp == 1.25 && s.window.samples[0].duration == 0.25)
        s.noteSubmit(issued: 2.0, completed: 2.5)
        s.noteSubmit(issued: 3.0, completed: 3.125)
        check("presentsampler.three accepted presents: three samples, none dropped", s.window.samples.count == 3 && s.droppedCount == 0)
        check("presentsampler.durations in order", s.window.samples.map { $0.duration } == [0.25, 0.5, 0.125])
        s.noteSubmit(issued: 4.0, completed: 4.0)
        check("presentsampler.zero duration is a valid sample", s.window.samples.count == 4 && s.window.samples[3].duration == 0 && s.droppedCount == 0)

        // 2 heartbeat nil on an empty window
        check("presentsampler.heartbeat nil on an empty window", PresentSampler().heartbeatLine(now: 0) == nil)
        var gone = PresentSampler(); gone.noteSubmit(issued: 0.5, completed: 0.75)
        check("presentsampler.heartbeat nil when every sample has aged out", gone.heartbeatLine(now: 100) == nil)

        // 3 line format equals the formatter output, p95 values
        var f = PresentSampler()
        f.noteSubmit(issued: 0.5, completed: 0.75)
        check("presentsampler.one 0.25 s sample prints p95=250.0", f.heartbeatLine(now: 1) == "[gorav] present p95=250.0 over 10 s")
        check("presentsampler.line equals GorAVLogLines.presentLine on the same window", f.heartbeatLine(now: 1) == GorAVLogLines.presentLine(window: f.window, now: 1))
        var n100 = PresentSampler()
        for i in (1...100).reversed() { n100.noteSubmit(issued: Double(i) / 100 - Double(i) / 1000, completed: Double(i) / 100) }
        let l100 = n100.heartbeatLine(now: 1)
        check("presentsampler.100 samples of 1..100 ms: nearest-rank p95 = 95.0 (not 96)", l100 == "[gorav] present p95=95.0 over 10 s")
        check("presentsampler.100-sample line equals the formatter output", l100 == GorAVLogLines.presentLine(window: n100.window, now: 1))
        var n10 = PresentSampler()
        for i in [7, 3, 10, 1, 9, 2, 8, 4, 6, 5] { n10.noteSubmit(issued: Double(i) - 0.5, completed: Double(i)) }
        check("presentsampler.10 equal 0.5 s samples: p95 = 500.0", n10.heartbeatLine(now: 10) == "[gorav] present p95=500.0 over 10 s")

        // 4 window expiry at exactly 10 s
        var e = PresentSampler(); e.noteSubmit(issued: 0.5, completed: 0.75)
        check("presentsampler.sample of age exactly 10 s is excluded", e.heartbeatLine(now: 10.75) == nil)
        check("presentsampler.age 10 s minus 1 ms is still in", e.heartbeatLine(now: 10.749) == "[gorav] present p95=250.0 over 10 s")
        e.expire(now: 10.75)
        check("presentsampler.expire(now:) frees the age-10 s sample", e.window.samples.isEmpty)
        var mix = PresentSampler(); mix.noteSubmit(issued: 0, completed: 0.5); mix.noteSubmit(issued: 5.9, completed: 6)
        check("presentsampler.at now=10.5 the t=0.5 sample (age exactly 10) expires, the t=6 sample alone remains",
              mix.heartbeatLine(now: 10.5) == "[gorav] present p95=100.0 over 10 s")

        // 5 drops counted, exact count
        var d = PresentSampler()
        d.noteSubmit(issued: 1.0, completed: 0.9)                  // negative duration
        d.noteSubmit(issued: .nan, completed: 1.0)                 // NaN issued
        d.noteSubmit(issued: 1.0, completed: .nan)                 // NaN completed
        d.noteSubmit(issued: 1.0, completed: .infinity)            // inf completed
        d.noteSubmit(issued: -.infinity, completed: 1.0)           // -inf issued (duration +inf)
        d.noteSubmit(issued: .infinity, completed: .infinity)      // inf - inf = NaN
        check("presentsampler.negative, NaN and infinite samples: none added, exactly 6 dropped", d.droppedCount == 6 && d.window.samples.isEmpty)
        check("presentsampler.dropped samples leave the window empty: no line", d.heartbeatLine(now: 2) == nil)
        d.noteSubmit(issued: 1.0, completed: 1.007)
        check("presentsampler.a valid sample after drops counts normally, drop count unchanged (7.0 ms)",
              d.droppedCount == 6 && d.window.samples.count == 1 && d.heartbeatLine(now: 2) == "[gorav] present p95=7.0 over 10 s")
    }
}
