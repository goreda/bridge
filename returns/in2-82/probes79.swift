import Foundation
// in2-79 probes. Part A (T*, K*, U*): AudioMediaTime and RationalTime, REAL snapshot text (extracted unchanged). Part B (V*): L3SampleConverter real text over a MODEL resampler (src/CFFmpegStub.swift, INVENTED).
func row(_ id: String, _ what: String, _ out: String) { print("\(id) | \(what) | \(out)") }
func RT(_ v: Int64, _ t: Int32) -> RationalTime { try! RationalTime(value: v, timescale: t) }
func d(_ x: RationalTime) -> String { "\(x.value)/\(x.timescale)" }
func tryR<T>(_ f: () throws -> T, _ show: (T) -> String) -> String { do { return show(try f()) } catch { return "THROWS \(error)" } }
func trim(_ target: RationalTime, _ start: RationalTime, _ rate: Int32) -> String { tryR({ try AudioMediaTime.trimSamples(target: target, frameStart: start, rate: rate) }, { "\($0)" }) }
func add(_ a: RationalTime, _ b: RationalTime) -> String { tryR({ try AudioMediaTime.add(a, b) }, d) }
// ---- A: trimSamples
for rate in [Int32(44100), 48000, 96000] {
    row("T\(rate)a", "trim: target == frameStart (rate \(rate))", trim(RT(1, 1), RT(1, 1), rate))
    row("T\(rate)b", "trim: target before frameStart", trim(RT(1, 2), RT(1, 1), rate))
    row("T\(rate)c", "trim: target one sample after start", trim(RT(Int64(rate) + 1, rate), RT(1, 1), rate))
    row("T\(rate)d", "trim: target 0.5 sample after start (ceil expected 1)", trim(RT(2 * Int64(rate) + 1, 2 * rate), RT(1, 1), rate))
    row("T\(rate)e", "trim: target 1 ms after start", trim(RT(1001, 1000), RT(1, 1), rate))
    row("T\(rate)f", "trim: target 1 us after start (below one sample at 44.1 kHz)", trim(RT(1_000_001, 1_000_000), RT(1, 1), rate))
}
row("T01", "trim: rate 0", trim(RT(2, 1), RT(1, 1), 0))
row("T02", "trim: rate negative", trim(RT(2, 1), RT(1, 1), -44100))
row("T03", "trim: negative frameStart, positive target", trim(RT(1, 100), RT(-1, 100), 44100))
row("T04", "trim: both negative, target later", trim(RT(-1, 1000), RT(-2, 1000), 48000))
row("T05", "trim: frame start Int64.min value", trim(RT(1, 1), RT(Int64.min, 1), 44100))
row("T06", "trim: target Int64.max", trim(RT(Int64.max, 1), RT(0, 1), 44100))
row("T07", "trim: target Int64.max / 44100 ticks", trim(RT(Int64.max, 44100), RT(0, 44100), 44100))
row("T08", "trim: delta exactly Int64.max samples at 44100", trim(RT(Int64.max, 44100), RT(0, 1), 44100))
row("T09", "trim: timescale 10_000_000 frame start (100 ns tick)", trim(RT(5_000_000, 10_000_000), RT(1, 10_000_000), 44100))
row("T10", "trim: timescale 90000, target 1 s start 0.5 s", trim(RT(90000, 90000), RT(45000, 90000), 44100))
row("T11", "trim: timescale 1001/30000 style start (30000), target 1 s", trim(RT(30000, 30000), RT(1001, 30000), 48000))
row("T12", "trim: timescale Int32.max, target 1", trim(RT(Int64(Int32.max) + 1, Int32.max), RT(0, Int32.max), 44100))
row("T13", "trim: coprime large timescales 2147483647 and 2147483629", trim(RT(5, 2147483647), RT(3, 2147483629), 44100))
row("T14", "trim: zero delta numerator but different scales", trim(RT(0, 7), RT(0, 3), 44100))
// ---- A: add / subtract / cursor arithmetic
for ts in [Int32(1000), 90000, 48000, 44100, 96000, 1_000_000, 10_000_000, 16_000_000, 90_000_000, 1_000_000_000, 2_000_000_000] {
    row("K\(ts)", "cursor: start 1/\(ts)+1/\(ts) at timescale \(ts), add 1024 samples at 44100", add(RT(12345, ts), RT(1024, 44100)))
}
row("K01", "cursor: add 1024 samples at 44100 from a start with den 10_000_000 and odd numerator then reduce", add(RT(333, 10_000_000), RT(1024, 44100)))
row("K02", "cursor: 100000 chunk adds of 1024 samples from RT(1,48000) (drift, hang, den growth)", { var c = RT(1, 48000); let t = Date(); do { for _ in 0..<100_000 { c = try AudioMediaTime.add(c, RT(1024, 44100)) } } catch { return "THROWS \(error) at c=\(d(c))" }; return "end=\(d(c)) exact=\(c == (try! AudioMediaTime.add(RT(1, 48000), RT(102_400_000, 44100)))) \(String(format: "%.2fs", Date().timeIntervalSince(t)))" }())
row("K03", "cursor: 100000 chunk adds from RT(1,90000) (mpegts ladder)", { var c = RT(1, 90000); do { for _ in 0..<100_000 { c = try AudioMediaTime.add(c, RT(1024, 44100)) } } catch { return "THROWS \(error) at c=\(d(c))" }; return "end=\(d(c))" }())
row("K04", "cursor: subtract delay 48000-rate delay 32 from start 1/90000", tryR({ try AudioMediaTime.subtract(RT(90000, 90000), RT(32, 48000)) }, d))
row("K05", "subtract: b.value Int64.min refused", tryR({ try AudioMediaTime.subtract(RT(1, 1), RT(Int64.min, 1)) }, d))
row("K06", "add: Int64.max + 1 at same scale", add(RT(Int64.max, 1), RT(1, 1)))
row("K07", "add: Int64.min + (-1)", add(RT(Int64.min, 1), RT(-1, 1)))
row("K08", "add: den overflow (Int32.max timescales)", add(RT(1, Int32.max), RT(1, 2147483629)))
row("K09", "timestamp(pts, timebase) overflow", tryR({ try AudioMediaTime.timestamp(Int64.max, timebase: RT(2, 1000)) }, d))
row("K10", "timestamp(pts negative) timebase 1/1000", tryR({ try AudioMediaTime.timestamp(-5, timebase: RT(1, 1000)) }, d))
row("K11", "timestamp: timebase num 1001 den 30000", tryR({ try AudioMediaTime.timestamp(3, timebase: RT(1001, 30000)) }, d))
row("U01", "continuityTick: audio rate 0", tryR({ try AudioMediaTime.continuityTick(containerTimebase: RT(1, 1000), audioRate: 0) }, d))
row("U02", "continuityTick: 90 kHz container vs 44.1 kHz audio", tryR({ try AudioMediaTime.continuityTick(containerTimebase: RT(1, 90000), audioRate: 44100) }, d))
row("U03", "continuityTick: 1 ms container vs 96 kHz audio", tryR({ try AudioMediaTime.continuityTick(containerTimebase: RT(1, 1000), audioRate: 96000) }, d))
row("U04", "continuityTick: equal 1/48000", tryR({ try AudioMediaTime.continuityTick(containerTimebase: RT(1, 48000), audioRate: 48000) }, d))
row("U05", "continuityTick: negative audio rate", tryR({ try AudioMediaTime.continuityTick(containerTimebase: RT(1, 1000), audioRate: -1) }, d))
// ---- A: emitConvertedChunk arithmetic, copied control flow: trim vs chunk
func chunkTrim(_ start: RationalTime, _ samples: Int, _ target: RationalTime?) -> String {
    do { var trimN = 0
        if let t = target { let c = try AudioMediaTime.trimSamples(target: t, frameStart: start, rate: 44100); if c >= Int64(samples) { return "dropped chunk (trim \(c) >= \(samples))" }; trimN = Int(c) }
        let first = try AudioMediaTime.add(start, RT(Int64(trimN), 44100)); return "trim=\(trimN) first=\(d(first)) gap=\(target.map { (try? AudioMediaTime.subtract(first, $0)).map(d) ?? "err" } ?? "-") kept=\(samples - trimN)" } catch { return "THROWS \(error)" } }
row("E01", "emit: chunk entirely before target", chunkTrim(RT(0, 1), 1024, RT(1, 1)))
row("E02", "emit: target inside chunk, aligned sample 500", chunkTrim(RT(0, 1), 1024, RT(500, 44100)))
row("E03", "emit: target 500.5 samples (between), expect trim 501 and gap +0.5 sample", chunkTrim(RT(0, 1), 1024, RT(1001, 88200)))
row("E04", "emit: target exactly chunk end (trim == samples drops)", chunkTrim(RT(0, 1), 1024, RT(1024, 44100)))
row("E05", "emit: target one sample before chunk end", chunkTrim(RT(0, 1), 1024, RT(1023, 44100)))
row("E06", "emit: zero-sample chunk with target equal start", chunkTrim(RT(0, 1), 0, RT(0, 1)))
row("E07", "emit: zero-sample chunk with target after start (trim>=0 drops?)", chunkTrim(RT(0, 1), 0, RT(1, 100)))
row("E08", "emit: chunk start with 10 MHz denominator, target 0.5 s", chunkTrim(RT(333, 10_000_000), 1024, RT(1, 2)))
row("E09", "emit: negative chunk start (pre-roll) -20 ms, target 0", chunkTrim(RT(-20, 1000), 1500, RT(0, 1)))
row("E10", "emit: Int32.max samples chunk, target 1 s", chunkTrim(RT(0, 1), Int(Int32.max), RT(1, 1)))
// ---- B: converter over MODEL resampler (INVENTED)
func fr(_ n: Int32, _ rate: Int32, _ fmt: Int32 = 1, ch: Int32 = 2) -> UnsafeMutablePointer<AVFrame> { let p = UnsafeMutablePointer<AVFrame>.allocate(capacity: 1); p.initialize(to: AVFrame(n: n, rate: rate, format: fmt, channels: ch)); return p }
func st(_ c: L3SampleConverter) -> String { "conv=\(c.convertedFrames) fail=\(c.conversionFailures) in=\(c.inputSamples) out=\(c.outputSamples) byRate=\(c.inputSamplesByRate.sorted { $0.key < $1.key }) reinit=\(c.reinitCount) seek=\(c.seekCount)" }
func run(_ c: L3SampleConverter, _ frames: [(Int32, Int32)], max: Int = 1 << 20) -> String { var outs: [Int] = []; for (n, r) in frames { let f = fr(n, r); let o = c.convert(frame: f, maxFrameBytes: max); outs.append(o.map { $0.samples } ?? -1) }; return "outs=\(outs.prefix(8)) " + st(c) }
func conserve(_ c: L3SampleConverter) -> String { // card witness: out vs sum_r(in_r*44100/r)
    var exp = 0.0; for (r, n) in c.inputSamplesByRate { exp += Double(n) * 44100.0 / Double(r) }; return String(format: "expected %.1f out %d diff %.1f", exp, c.outputSamples, Double(c.outputSamples) - exp) }
do { let c = L3SampleConverter(); row("V01", "fresh: delay before first convert, drain, reinit", "delay=\(c.currentInputDelay(inputRate: 48000)) drain=\(String(describing: c.drain(maxFrameBytes: 1 << 20)?.samples)) \(st(c))") }
do { let c = L3SampleConverter(); row("V02", "frame nb_samples 0", run(c, [(0, 48000)])) }
do { let c = L3SampleConverter(); row("V03", "frame nb_samples negative", run(c, [(-5, 48000)])) }
do { let c = L3SampleConverter(); row("V04", "sample_rate 0", run(c, [(100, 0)])) }
do { let c = L3SampleConverter(); row("V05", "first frame 10 samples 48 kHz (inside model delay: zero output), input accounting", run(c, [(10, 48000)])) }
do { let c = L3SampleConverter(); _ = run(c, [(10, 48000), (10, 48000), (10, 48000), (10, 48000)]); _ = c.drain(maxFrameBytes: 1 << 20); row("V06", "4 frames of 10 @48k + drain: duration witness", st(c) + " | " + conserve(c)) }
do { let c = L3SampleConverter(); _ = run(c, Array(repeating: (1024, 48000), count: 500)); row("V07", "500 x 1024 @48k, no drain", st(c) + " | " + conserve(c)) }
do { let c = L3SampleConverter(); _ = run(c, Array(repeating: (1024, 48000), count: 500)); let t = c.drain(maxFrameBytes: 1 << 20); row("V08", "500 x 1024 @48k then drain", "drain=\(t?.samples ?? -1) " + st(c) + " | " + conserve(c)) }
for r in [Int32(8000), 22050, 44100, 88200, 96000, 192000] { let c = L3SampleConverter(); _ = run(c, Array(repeating: (Int32(1152), r), count: 200)); let t = c.drain(maxFrameBytes: 1 << 20); row("V09-\(r)", "200 x 1152 @\(r) then drain (model)", "drain=\(t?.samples ?? -1) " + st(c) + " | " + conserve(c)) }
do { let c = L3SampleConverter(); _ = run(c, Array(repeating: (1024, 48000), count: 10)); _ = run(c, Array(repeating: (1024, 96000), count: 10)); row("V10", "rate change 48k to 96k mid-stream (reinit, tail prepended)", st(c) + " | " + conserve(c) + " delay=\(c.currentInputDelay(inputRate: 96000))") }
do { let c = L3SampleConverter(); _ = run(c, Array(repeating: (1024, 48000), count: 10)); let before = c.reinitCount; row("V11", "reinitCount and seekCount across resetForSeek x3", { var s = "before=\(before) "; for _ in 0..<3 { _ = c.resetForSeek(); _ = run(c, [(1024, 96000), (1024, 48000)]); s += "reinit=\(c.reinitCount) seek=\(c.seekCount); " }; return s + st(c) }()) }
do { let c = L3SampleConverter(); _ = run(c, [(1024, 48000)]); let ok = c.resetForSeek(); row("V12", "resetForSeek: delay after reset, counters kept, drain after reset", "ok=\(ok) delay=\(c.currentInputDelay(inputRate: 48000)) drain=\(String(describing: c.drain(maxFrameBytes: 1 << 20)?.samples)) " + st(c)) }
do { let c = L3SampleConverter(); _ = run(c, [(1024, 48000), (1024, 48000)]); let f = fr(1024, 48000); let o = c.convert(frame: f, maxFrameBytes: 100); row("V13", "maxFrameBytes 100 (output refused after the resampler consumed the input)", "result=\(String(describing: o?.samples)) " + st(c) + " delayAfter=\(c.currentInputDelay(inputRate: 48000))") }
do { let c = L3SampleConverter(); let o = c.convert(frame: fr(300_000, 44100), maxFrameBytes: 1 << 20); row("V14", "300000-sample frame at 44.1k exceeds 262144 cap (ENOSPC)", "result=\(String(describing: o?.samples)) " + st(c)) }
do { let c = L3SampleConverter(); let o = c.convert(frame: fr(262144 - 40, 44100), maxFrameBytes: 1 << 20); row("V15", "262104-sample frame at 44.1k with maxFrameBytes = 1 MiB (exactly the cap)", "result=\(String(describing: o?.samples)) " + st(c)) }
do { let c = L3SampleConverter(); let o = c.convert(frame: fr(262144, 44100), maxFrameBytes: 1 << 20); row("V16", "262144-sample frame at 44.1k (first call: need = n, cap = n)", "result=\(String(describing: o?.samples)) " + st(c)) }
do { let c = L3SampleConverter(); let o = c.convert(frame: fr(Int32.max, 8000), maxFrameBytes: Int.max); row("V17", "Int32.max samples @8k (upsample x5.5 overflow of cap)", "result=\(String(describing: o?.samples)) " + st(c)) }
do { let c = L3SampleConverter(); _ = run(c, [(2048, 48000)]); let a = c.drain(maxFrameBytes: 1 << 20), b = c.drain(maxFrameBytes: 1 << 20); row("V18", "drain twice", "first=\(a?.samples ?? -1) second=\(b?.samples ?? -1) " + st(c)) }
do { let c = L3SampleConverter(); _ = run(c, [(2048, 48000)]); let a = c.drain(maxFrameBytes: 4); row("V19", "drain with maxFrameBytes smaller than the tail", "result=\(String(describing: a?.samples)) " + st(c) + " (tail samples already taken from the resampler)") }
do { let c = L3SampleConverter(); _ = run(c, [(2048, 48000)]); row("V20", "currentInputDelay rate 0 / negative / other rate", "r0=\(c.currentInputDelay(inputRate: 0)) rneg=\(c.currentInputDelay(inputRate: -1)) r44100=\(c.currentInputDelay(inputRate: 44100)) r48000=\(c.currentInputDelay(inputRate: 48000))") }
do { let c = L3SampleConverter(); _ = run(c, [(2048, 44100)]); row("V21", "44.1k to 44.1k identity: out == in minus model delay", st(c) + " | " + conserve(c)) }
do { let c = L3SampleConverter(); let t = Date(); _ = run(c, Array(repeating: (1024, 48000), count: 100_000)); row("V22", "100000 frames @48k timing (hang check, 5 s)", st(c) + String(format: " %.2fs", Date().timeIntervalSince(t))) }
do { let c = L3SampleConverter(); _ = run(c, [(1024, 48000)]); _ = c.convert(frame: fr(1024, 48000, 2), maxFrameBytes: 1 << 20); row("V23", "sample format change only (same rate) reinit", st(c)) }
do { let c = L3SampleConverter(); _ = run(c, [(1024, 48000)]); _ = c.convert(frame: fr(1024, 48000, 1, ch: 6), maxFrameBytes: 1 << 20); row("V24", "channel count change only reinit (6 ch, model passes channels through)", st(c)) }
do { let c = L3SampleConverter(); var s = ""; for i in 0..<1000 { _ = c.resetForSeek(); if i % 250 == 0 { _ = run(c, [(512, 48000)]) } }; s = st(c); row("V25", "1000 resetForSeek calls with no convert in between", s) }
do { let c = L3SampleConverter(); _ = run(c, [(1024, 48000)]); _ = c.resetForSeek(); let o = c.convert(frame: fr(1024, 48000), maxFrameBytes: 1 << 20); row("V26", "first post-seek frame output (delay restarts)", "out=\(o?.samples ?? -1) " + st(c)) }
do { let c = L3SampleConverter(); let f = fr(1024, 48000); _ = c.convert(frame: f, maxFrameBytes: 1 << 20); _ = c.convert(frame: f, maxFrameBytes: 0); row("V27", "maxFrameBytes 0 (every non-empty output refused)", st(c)) }
do { let c = L3SampleConverter(); _ = c.convert(frame: fr(1024, 48000), maxFrameBytes: -1); row("V28", "maxFrameBytes negative", st(c)) }
// ---- M: which container timebases survive the two cursor adds (output cursor adds at 44100; input cursor adds at the input rate)
func ok(_ tb: Int32, _ pts: Int64, _ rate: Int32) -> String { let s = try! AudioMediaTime.timestamp(pts, timebase: RT(1, tb)); let o = (try? AudioMediaTime.add(s, RT(1024, 44100))) != nil; let i = (try? AudioMediaTime.add(s, RT(1024, rate))) != nil; return "out44100=\(o ? "ok" : "OVERFLOW") in@\(rate)=\(i ? "ok" : "OVERFLOW")" }
for tb in [Int32(1000), 90000, 1_000_000, 10_000_000] { for rate in [Int32(44100), 48000] { row("M\(tb)-\(rate)", "cursor adds, timebase 1/\(tb), pts 123457, input rate \(rate)", ok(tb, 123457, rate)) } }
row("M441", "cursor adds, timebase 1/10000000, pts multiple of 441 (reduces), input 44100", ok(10_000_000, 441 * 777, 44100))
