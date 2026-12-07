// in2-6 blink cadence fixtures: (t, ratio, closing) streams to
// BlinkEpisodeTracker at 30 Hz, 15 Hz, 15 Hz jitter (55-80 ms), and 15 Hz
// with one dropped frame. Expected value stated first in every row; the
// table prints detector verdicts (BlinkRecognizer.classify) and tracker
// events. NO threshold changes: findings are reported, not applied.
// Linux harness entry; exit code = failure count.
import Foundation

var failures = 0
func check(_ cond: Bool, _ name: String, _ detail: String = "") {
    if !cond { failures += 1; print("FAIL \(name) \(detail)") } else { print("PASS \(name)") }
}

// MARK: - Stream generation (deterministic; phase 0: a blink starts exactly
// on a sample; open ratio 0.30, closed ratio 0.05)

struct Sample { let t: Double; let ratio: Double?; let closing: Bool? }

/// Sample times for a cadence over [0, dur]. jitter uses an alternating
/// 55/80 ms pattern (stated); droppedFrame removes the sample nearest
/// droppedAt after generation.
func times(cadence: String, dur: Double, droppedAt: Double? = nil) -> [Double] {
    var ts: [Double] = []
    switch cadence {
    case "30hz":
        var t = 0.0; while t <= dur { ts.append(t); t += 1.0 / 30.0 }
    case "15hz":
        var t = 0.0; while t <= dur { ts.append(t); t += 1.0 / 15.0 }
    case "15hz-jitter":
        var t = 0.0; var i = 0
        while t <= dur { ts.append(t); t += (i % 2 == 0) ? 0.055 : 0.080; i += 1 }
    default: fatalError()
    }
    if let d = droppedAt, let idx = ts.indices.min(by: { abs(ts[$0] - d) < abs(ts[$1] - d) }) {
        ts.remove(at: idx)
    }
    return ts
}

/// Blink stream: open baseline, then a closed interval snapped so the blink
/// starts exactly ON a sample (phase 0, stated). closed covers samples in
/// [start, start+closed). unusableNth: the Nth closed sample (0-based) is
/// unusable (ratio/closing nil); dropNth: the Nth closed sample is removed
/// (dropped frame straddling the blink).
func blinkStream(cadence: String, startRequest: Double, closed: Double, total: Double,
                 unusableNth: Int? = nil, dropNth: Int? = nil) -> [Sample] {
    var ts = times(cadence: cadence, dur: total)
    guard let si = ts.firstIndex(where: { $0 >= startRequest }) else { return [] }
    let start = ts[si]
    let closedIdxs = (si..<ts.count).filter { ts[$0] < start + closed - 1e-9 }
    var unusableT: Double? = nil
    if let u = unusableNth, u < closedIdxs.count { unusableT = ts[closedIdxs[u]] }
    if let d = dropNth, d < closedIdxs.count { ts.remove(at: closedIdxs[d]) }
    return ts.map { t in
        if let u = unusableT, abs(t - u) < 1e-9 { return Sample(t: t, ratio: nil, closing: nil) }
        let c = t >= start - 1e-9 && t < start + closed - 1e-9
        return Sample(t: t, ratio: c ? 0.05 : 0.30, closing: c)
    }
}

struct Row { let cadence: String; let caseName: String; let end: String; let nClosed: Int
    let durS: Double; let maxGapS: Double; let unusable: Int; let verdict: String }

/// Feed a stream; return rows for every finished episode (tracker event +
/// recognizer verdict, "nil" when classify returns nil).
func run(_ cadence: String, _ caseName: String, _ stream: [Sample]) -> [Row] {
    var tr = BlinkEpisodeTracker()
    var rows: [Row] = []
    for s in stream {
        let r = tr.feed(t: s.t, ratio: s.ratio, closing: s.closing)
        if let e = r.event {
            let v = BlinkRecognizer.classify(e)
            rows.append(Row(cadence: cadence, caseName: caseName, end: e.end, nClosed: e.nClosed,
                            durS: e.durS, maxGapS: e.maxGapS, unusable: e.unusableInside,
                            verdict: v.map { $0.kind.rawValue } ?? "nil"))
        }
    }
    return rows
}

var table: [Row] = []
// Baseline: blinks start at >= 0.8 s so every cadence has seen > youngBaseline
// (10) usable samples first (15 Hz: 12 samples; 30 Hz: 24; jitter: 12).
for cad in ["30hz", "15hz", "15hz-jitter"] {
    for closed in [0.100, 0.150, 0.300] {
        table += run(cad, "blink-\(Int(closed * 1000))ms", blinkStream(cadence: cad, startRequest: 0.8, closed: closed, total: 1.6))
    }
    table += run(cad, "long-closure-1000ms", blinkStream(cadence: cad, startRequest: 0.8, closed: 1.0, total: 2.2))
    // Unusable sample inside a 300 ms blink: the 3rd closed sample.
    table += run(cad, "blink-300ms-unusable-inside", blinkStream(cadence: cad, startRequest: 0.8, closed: 0.300, total: 1.6, unusableNth: 2))
}
// Dropped frame straddling a 300 ms blink, 15 Hz: the 3rd closed sample drops.
table += run("15hz", "blink-300ms-dropped-frame", blinkStream(cadence: "15hz", startRequest: 0.8, closed: 0.300, total: 1.6, dropNth: 2))

// Double blinks: two 150 ms blinks separated by open gaps 250/400/600 ms,
// both starts snapped to samples (phase 0 each).
for cad in ["30hz", "15hz"] {
    for gap in [0.250, 0.400, 0.600] {
        var tr = BlinkEpisodeTracker()
        var verdicts: [String] = []
        let ts = times(cadence: cad, dur: 2.6)
        let s1 = ts.first { $0 >= 0.8 }!
        let s2 = ts.first { $0 >= s1 + 0.150 + gap }!
        for t in ts {
            let c = (t >= s1 - 1e-9 && t < s1 + 0.150 - 1e-9) || (t >= s2 - 1e-9 && t < s2 + 0.150 - 1e-9)
            let r = tr.feed(t: t, ratio: c ? 0.05 : 0.30, closing: c)
            if let e = r.event { verdicts.append(BlinkRecognizer.classify(e).map { $0.kind.rawValue } ?? "nil") }
        }
        table.append(Row(cadence: cad, caseName: "double-blink-gap-\(Int(gap * 1000))ms",
                         end: "two-episodes", nClosed: verdicts.count, durS: gap, maxGapS: 0,
                         unusable: 0, verdict: verdicts.joined(separator: "+")))
    }
}

// Print the table (expected first). Expected values are pinned in the checks
// below; this print IS the deliverable table.
print("CADENCE | CASE | end | nClosed | durS | maxGapS | unusable | verdict")
for r in table {
    print("TABLE \(r.cadence) | \(r.caseName) | \(r.end) | \(r.nClosed) | \(String(format: "%.3f", r.durS)) | \(String(format: "%.3f", r.maxGapS)) | \(r.unusable) | \(r.verdict)")
}
func row(_ cad: String, _ cs: String) -> Row { table.first { $0.cadence == cad && $0.caseName == cs }! }

// MARK: - Pinned expectations (expected value stated first; each derived
// from the stream arithmetic: phase 0, dt 33.3 ms / 66.7 ms, jitter pattern
// 55/80 ms alternating; thresholds abandonS 0.6, maxGapLimitS 0.05,
// minClosedSamples 3, blinkMinS 0.10, blinkMaxS 0.40, maxConfirmedGapS 0.15,
// minClosedForConfirmed 2, youngBaseline 10).

// Spontaneous blinks: closed-sample counts and verdicts per cadence.
// 100 ms: 3 closed at 30 Hz vs 2 at 15 Hz; possible at both (closedSpan
// .067 < blinkMinS .10 keeps it from confirmed at any cadence).
do { let a = row("30hz", "blink-100ms"), b = row("15hz", "blink-100ms"), j = row("15hz-jitter", "blink-100ms")
    check(a.end == "reopened" && a.nClosed == 3 && a.verdict == "possible", "30hz 100ms: 3 closed, possible", "\(a)")
    check(b.end == "reopened" && b.nClosed == 2 && b.verdict == "possible", "15hz 100ms: 2 closed, possible", "\(b)")
    check(j.nClosed == 2 && j.verdict == "possible", "15hz-jitter 100ms: 2 closed, possible", "\(j)") }
// 150 ms: confirmed at every cadence (3 closed at 15 Hz vs 5 at 30 Hz).
do { let a = row("30hz", "blink-150ms"), b = row("15hz", "blink-150ms"), j = row("15hz-jitter", "blink-150ms")
    check(a.nClosed == 5 && a.verdict == "confirmed", "30hz 150ms: 5 closed, confirmed", "\(a)")
    check(b.nClosed == 3 && b.verdict == "confirmed", "15hz 150ms: 3 closed, confirmed", "\(b)")
    check(j.nClosed == 3 && j.verdict == "confirmed", "15hz-jitter 150ms: 3 closed, confirmed", "\(j)") }
// 300 ms: confirmed at 30 Hz and regular 15 Hz, but 15 Hz WITH JITTER slips
// to possible: the 55/80 ms spacing pushes dMax (tBefore -> reopen) to .405,
// past blinkMaxS .40. A cadence-only verdict change.
do { let a = row("30hz", "blink-300ms"), b = row("15hz", "blink-300ms"), j = row("15hz-jitter", "blink-300ms")
    check(a.nClosed == 9 && a.verdict == "confirmed", "30hz 300ms: 9 closed, confirmed", "\(a)")
    check(b.nClosed == 5 && b.verdict == "confirmed", "15hz 300ms: 5 closed, confirmed", "\(b)")
    check(j.nClosed == 5 && j.verdict == "possible", "15hz-JITTER 300ms: possible (dMax .405 > blinkMaxS .40)", "\(j)") }
// Long closure 1.0 s: abandoned (t - t0 > abandonS 0.6) then held at every
// cadence; the abandon verdict lands one sample later at 15 Hz (dur .667
// vs .600).
do { let a = row("30hz", "long-closure-1000ms"), b = row("15hz", "long-closure-1000ms"), j = row("15hz-jitter", "long-closure-1000ms")
    check(a.end == "abandoned" && a.verdict == "held" && abs(a.durS - 0.600) < 0.001, "30hz long closure: abandoned at .600, held", "\(a)")
    check(b.end == "abandoned" && b.verdict == "held" && abs(b.durS - 0.667) < 0.001, "15hz long closure: abandoned at .667, held", "\(b)")
    check(j.end == "abandoned" && j.verdict == "held", "15hz-jitter long closure: abandoned, held", "\(j)") }
// Unusable sample inside: never confirmed (possible), unusableInside == 1,
// at every cadence.
do { for cad in ["30hz", "15hz", "15hz-jitter"] {
        let r = row(cad, "blink-300ms-unusable-inside")
        check(r.unusable == 1 && r.verdict == "possible", "\(cad) unusable-inside: possible, unusable=1", "\(r)") } }
// Dropped frame straddle (15 Hz): the 3rd closed sample drops; maxGap .133
// exceeds the tracker maxGapLimitS .05 (sampledWell false) yet stays under
// the recognizer maxConfirmedGapS .15, so the verdict still confirms.
do { let r = row("15hz", "blink-300ms-dropped-frame")
    check(r.nClosed == 4 && abs(r.maxGapS - 0.133) < 0.001 && r.verdict == "confirmed",
          "15hz dropped-frame: maxGap .133 (>.05 tracker, <.15 recognizer), confirmed", "\(r)") }
// Double blinks: two separate confirmed episodes at every gap and cadence;
// the inter-blink gap enters neither episode's maxGapS.
do { for cad in ["30hz", "15hz"] { for gap in [250, 400, 600] {
        let r = row(cad, "double-blink-gap-\(gap)ms")
        check(r.verdict == "confirmed+confirmed", "\(cad) double gap \(gap): two confirmed episodes", r.verdict) } } }

// MARK: - 15 Hz vs 30 Hz differences (the deliverable list). Every entry
// explained by the closed-sample count.
print("DIFF blink-100ms: 3 closed samples at 30 Hz vs 2 at 15 Hz (phase 0): verdict possible at both, but the tracker minClosedSamples 3 threshold is met only at 30 Hz.")
print("DIFF long-closure-1000ms: abandon fires at dur .600 at 30 Hz vs .667 at 15 Hz: the t - t0 > 0.6 crossing is seen one 66.7 ms sample later.")
print("DIFF jitter-300ms: CONFIRMED at regular 15 Hz, POSSIBLE with 55/80 ms jitter: the uneven spacing stretches dMax (tBefore -> reopen) to .405, past blinkMaxS .40. Closed-sample count is identical (5); the spacing alone flips the verdict.")
print("DIFF dropped-frame: observable only at 15 Hz here: maxGap .133 exceeds tracker maxGapLimitS .05 (Event.sampledWell false) yet stays under recognizer maxConfirmedGapS .15: the two quality gates disagree at this cadence.")
print("FINDING (report only; thresholds NOT changed): at 15 Hz every intra-episode gap is .067 s, above tracker maxGapLimitS .05: Event.sampledWell is structurally false at 15 Hz, so Event.qualityOK can never fire at 15 Hz even for textbook blinks. minClosedSamples 3 also excludes 100 ms blinks at 15 Hz (2 samples). The recognizer still confirms 150/300 ms blinks at regular 15 Hz (its maxConfirmedGapS .15 tolerates the spacing) but NOT with 55-80 ms jitter at 300 ms (dMax crosses .40).")

print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
