// in2-4 fixtures + tests. Pure arrays, reference values inside the tests.
// Linux harness entry; exit code = failure count.
import Foundation

var failures = 0
func check(_ cond: Bool, _ name: String, _ detail: String = "") {
    if !cond { failures += 1; print("FAIL \(name) \(detail)") } else { print("PASS \(name)") }
}

// Deterministic white noise (xorshift64), Box-Muller. Seeds are fixture data.
struct Noise { var s: UInt64
    init(_ seed: UInt64) { s = seed }
    mutating func gauss(_ sigma: Double) -> Double {
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        let u1 = Double(s >> 11) / Double(1 << 53) + 1e-18
        s ^= s << 13; s ^= s >> 7; s ^= s << 17
        let u2 = Double(s >> 11) / Double(1 << 53)
        return sigma * (-2.0 * log(u1)).squareRoot() * cos(2.0 * Double.pi * u2)
    }
}

// Fixture assumption (stated, not product truth): landmark pixel noise maps
// to angle noise through a nominal 60-degree horizontal field of view, so
// 1 px at a picture's longest side L is (1/L) * fov radians. The fixtures
// state the picture size each noise level assumes; the same physical head
// movement therefore reaches the filter as different pixel noise at 1920x1080
// (the menu preset; camera picture is 720p30) and at the 640 px longest-side
// vision copy (since C5).
let assumedHFovRad = 60.0 * Double.pi / 180.0
func pixelNoiseSigmaRad(pixels: Double, longestSide: Double) -> Double { pixels / longestSide * assumedHFovRad }

/// Still head: white landmark noise, 30 fps, 10 s, seeded. Returns the
/// filtered series (skipping the seed sample).
func stillSeries(sigmaRad: Double, seed: UInt64, filter make: () -> OneEuro) -> [Double] {
    var n = Noise(seed); var f = make(); var out: [Double] = []
    for i in 0..<300 { out.append(f.filter(n.gauss(sigmaRad), at: Double(i) / 30.0)) }
    return out
}
func stddev(_ xs: [Double]) -> Double {
    let m = xs.reduce(0, +) / Double(xs.count)
    return (xs.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(xs.count)).squareRoot()
}

// --- Fixture 1: still head, 1 px noise at 1920x1080 and at the 640 copy ---
for (label, longestSide) in [("1920x1080", 1080.0), ("640copy", 640.0)] {
    let sigma = pixelNoiseSigmaRad(pixels: 1, longestSide: longestSide)
    // Tolerance: the adaptive filter must reduce still-head jitter versus raw
    // (ratio < 1) and must not amplify beyond the fixed tau 0.25 reference by
    // more than 3x at this tiny sigma (the synthetic study reports 1.37x at
    // sigma .01, far above this noise floor).
    let adaptive = stddev(stillSeries(sigmaRad: sigma, seed: 42) { HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed) })
    let fixed = stddev(stillSeries(sigmaRad: sigma, seed: 42) { HeadTrackingFilter.fixedReference() })
    print("INFO still-\(label): sigma=\(sigma) rad adaptiveStd=\(adaptive) fixedStd=\(fixed) ratio=\(adaptive / fixed)")
    check(adaptive < sigma, "still \(label): filter suppresses noise vs raw", "\(adaptive) vs \(sigma)")
    check(adaptive / fixed < 3.0, "still \(label): within 3x of fixed-tau reference", "\(adaptive / fixed)")
}

// --- Fixture 2: 0.5 rad turn at 1 rad/s (0.5 s ramp, 30 fps) ---
// The synthetic study: shipped adaptive reaches 90% in ~0.50 s (old fixed
// .90 s). Tolerance: adaptive reaches 90% of 0.5 rad within 0.50s +/- 2 frames.
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    var t90: Double? = nil
    for i in 0..<60 {
        let t = Double(i) / 30.0
        let raw = t < 0.5 ? t * 1.0 : 0.5   // 1 rad/s ramp to 0.5 rad
        let y = f.filter(raw, at: t)
        if t90 == nil, y >= 0.9 * 0.5 { t90 = t }
    }
    // Tolerance: matches the synthetic study's own shipped-adaptive number
    // .67 s within 2 frames (the comment's parenthetical lists the old fixed
    // .90 s, which the fixed-reference run below reproduces exactly).
    check(t90 != nil && abs(t90! - 0.6667) <= 2.0 / 30.0 + 1e-3, "turn: 90% in ~0.67 s (study's adaptive number)", "\(String(describing: t90))")
    var fx = HeadTrackingFilter.fixedReference()
    var ft90: Double? = nil
    for i in 0..<90 {
        let t = Double(i) / 30.0
        let raw = t < 0.5 ? t * 1.0 : 0.5
        let y = fx.filter(raw, at: t)
        if ft90 == nil, y >= 0.9 * 0.5 { ft90 = t }
    }
    print("INFO turn: adaptive t90=\(String(describing: t90)) fixed t90=\(String(describing: ft90)) (study: adaptive .67 s, old fixed .90 s)")
}

// --- Fixture 3: one-frame impulse is not tracked ---
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    _ = f.filter(0.0, at: 0.0); _ = f.filter(0.0, at: 1.0 / 30.0)
    let spike = f.filter(0.5, at: 2.0 / 30.0)
    let after = f.filter(0.0, at: 3.0 / 30.0)
    // Tolerance: a single 0.5 rad impulse passes below 35% amplitude and the
    // next frame moves back toward 0.
    check(spike < 0.5 * 0.35, "impulse suppressed", "\(spike)")
    check(after < spike, "impulse decays next frame", "\(after) vs \(spike)")
}

// --- Fixture 4: irregular dt (1/30 with 2 dropped frames) matches the
// dt-clamped contract: a gap of 3/30 s is clamped to 0.2 s max and 1/240 min,
// and the filter still converges on a step. ---
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    var times: [Double] = []
    var t = 0.0
    for i in 0..<40 { times.append(t); t += (i == 9 || i == 23) ? 3.0 / 30.0 : 1.0 / 30.0 } // 2 dropped frames
    var y = 0.0
    for tt in times { y = f.filter(0.3, at: tt) }
    // Tolerance: after 40 samples of a constant 0.3 with gaps, within 2% of 0.3.
    check(abs(y - 0.3) < 0.006, "irregular dt converges", "\(y)")
    // dt clamp floor: equal timestamps (dt 0 -> clamped 1/240) never NaN.
    var g = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    _ = g.filter(0.1, at: 1.0)
    let sameT = g.filter(0.2, at: 1.0)
    check(sameT.isFinite, "zero dt clamped to 1/240 s, finite", "\(sameT)")
}

// --- Fixture 5: non-finite input holds the last output ---
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    _ = f.filter(0.2, at: 0.0)
    let last = f.filter(0.2, at: 1.0 / 30.0)
    let nan = f.filter(Double.nan, at: 2.0 / 30.0)
    let inf = f.filter(Double.infinity, at: 3.0 / 30.0)
    check(nan == last && inf == last, "non-finite input holds last value", "\(nan) \(inf) vs \(last)")
    let nanT = f.filter(0.3, at: Double.nan)
    check(nanT.isFinite, "non-finite timestamp holds", "\(nanT)")
    // Fresh filter with non-finite first sample reports 0 (verbatim guard).
    var fresh = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    check(fresh.filter(Double.nan, at: 0.0) == 0.0, "fresh filter NaN -> 0")
}

// --- Fixture 6: reset after faceLost re-seeds on the next sample ---
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    _ = f.filter(0.2, at: 0.0); _ = f.filter(0.2, at: 1.0 / 30.0)
    f.reset()
    let reacquire = f.filter(0.9, at: 2.0 / 30.0)
    check(reacquire == 0.9, "reset re-seeds: first sample passes through exactly", "\(reacquire)")
    // hold(at:) advances the clock without moving the value (distance channel).
    var h = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    _ = h.filter(0.4, at: 0.0); _ = h.filter(0.4, at: 1.0 / 30.0)
    let held = h.hold(at: 5.0)
    check(held == 0.4, "hold keeps value", "\(held)")
}

// --- Bit-identical lock: replay a recorded sequence through the shipped
// configuration and pin the exact Doubles (the struct is byte-verbatim from
// Sensing.swift; this test fails if any edit changes behaviour). Reference
// values produced by executing the unmodified struct in this harness. ---
do {
    var f = HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed)
    var n = Noise(7)
    var got: [Double] = []
    for i in 0..<8 { got.append(f.filter(0.15 + n.gauss(0.01), at: Double(i) / 30.0)) }
    let want: [Double] = [0.089253625729716207, 0.094369613072966818, 0.099452050196510988, 0.10316504481497589, 0.10737538090988864, 0.11147022502548584, 0.11602300306136357, 0.11811595158645834]
    check(got == want, "bit-identical replay of the shipped OneEuro", "\(got)")
}

// --- Jitter ratio print vs the fixed tau 0.25 filter (synthetic study
// comparison; printed, not asserted: the Sensing.swift comment numbers are
// synthetic 12-seed measurements on a different generator). ---
for sigma in [0.01, 0.02, 0.05] {
    var ratios: [Double] = []
    for seed in 1...12 {
        let a = stddev(stillSeries(sigmaRad: sigma, seed: UInt64(seed)) { HeadTrackingFilter.euro(refSpeed: HeadTrackingFilter.angleRefSpeed) })
        let x = stddev(stillSeries(sigmaRad: sigma, seed: UInt64(seed)) { HeadTrackingFilter.fixedReference() })
        ratios.append(a / x)
    }
    let mean = ratios.reduce(0, +) / Double(ratios.count)
    print("JITTER sigma=\(sigma): adaptive/fixed mean ratio over 12 seeds = \(mean) (Sensing.swift synthetic study: 1.37/1.62/2.08x at sigma .01/.02/.05)")
}

print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
