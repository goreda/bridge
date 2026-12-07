// returns/in2-P2 - P2 mask edge (packet dia-20261206-1640): pure Float
// functions for gor's background blur / studio light mask stability.
// Foundation only, no new imports. Target context: GorEffects.swift @ blob
// e2f6b47de127b2a72dcd52047c196181ba552c2c (hash-verified against the TASK).
//
// MaskSmoother semantics (packet rules, pinned):
// - Temporal EMA per pixel. alpha = 0.9 when the frame's mean absolute
//   change against the smoothed state EXCEEDS 0.08 (fast move: follow the
//   person), else 0.6. "Exceeds" is strictly greater.
// - Hysteresis on the smoothed value: a pixel turns ON above 0.55 and OFF
//   below 0.45 (strictly); between the thresholds it keeps its state.
// - Initial state: EMA zeros, all pixels off (no first-frame special case).
// - Output: the binarized mask (1 on, 0 off).
// - reset() returns to the initial state.

import Foundation

public struct MaskSmoother {
    public let width: Int
    public let height: Int
    private var ema: [Float]
    private var on: [Bool]

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.ema = [Float](repeating: 0, count: width * height)
        self.on = [Bool](repeating: false, count: width * height)
    }

    public mutating func reset() {
        ema = [Float](repeating: 0, count: width * height)
        on = [Bool](repeating: false, count: width * height)
    }

    /// One frame in, the stable binarized mask out.
    public mutating func step(_ mask: [Float]) -> [Float] {
        precondition(mask.count == width * height, "mask size mismatch")
        var change: Float = 0
        for i in 0..<mask.count { change += abs(mask[i] - ema[i]) }
        let alpha: Float = change / Float(mask.count) > 0.08 ? 0.9 : 0.6
        var out = [Float](repeating: 0, count: mask.count)
        for i in 0..<mask.count {
            let v = alpha * mask[i] + (1 - alpha) * ema[i]
            ema[i] = v
            if v > 0.55 { on[i] = true }
            else if v < 0.45 { on[i] = false }
            out[i] = on[i] ? 1 : 0
        }
        return out
    }

    /// Blur feather radius: level 1...3 is about 0.4 / 0.8 / 1.4 percent of
    /// the mask width, never below 1 pixel; level outside 1...3 returns 0.
    public static func featherRadius(level: Int, width: Int) -> Float {
        let table: [Int: Float] = [1: 0.004, 2: 0.008, 3: 0.014]
        guard let frac = table[level] else { return 0 }
        return max(1, frac * Float(width))
    }
}

// MARK: - Checks (fixtures in P2Fixtures.swift; run() returns failed names)

public enum P2Checks {
    private static func maskFromRect(x: Int) -> [Float] {
        var m = [Float](repeating: 0, count: 16 * 16)
        for r in P2Fixtures.personY..<(P2Fixtures.personY + P2Fixtures.personH) {
            for c in x..<(x + P2Fixtures.personW) { m[r * 16 + c] = 1 }
        }
        return m
    }
    private static func runScenario(xs: [Int], flicker: Int, final: [Float], _ name: String,
                                    _ failed: inout [String]) {
        var smoother = MaskSmoother(width: 16, height: 16)
        var transitions = [Int](repeating: 0, count: 256)
        var prev: [Float]? = nil
        var out: [Float] = []
        for x in xs {
            out = smoother.step(maskFromRect(x: x))
            if let p = prev {
                for i in 0..<256 where out[i] != p[i] { transitions[i] += 1 }
            }
            prev = out
        }
        let flick = transitions.filter { $0 > 2 }.count
        if flick != flicker { failed.append("\(name) flicker \(flick) != \(flicker)") }
        if out != final { failed.append("\(name) final mask mismatch") }
    }
    public static func run() -> [String] {
        var failed: [String] = []
        func check(_ cond: Bool, _ name: String) { if !cond { failed.append(name) } }

        runScenario(xs: P2Fixtures.stillX, flicker: P2Fixtures.stillFlicker, final: P2Fixtures.stillFinal, "still", &failed)
        runScenario(xs: P2Fixtures.slowX, flicker: P2Fixtures.slowFlicker, final: P2Fixtures.slowFinal, "slow", &failed)
        runScenario(xs: P2Fixtures.fastX, flicker: P2Fixtures.fastFlicker, final: P2Fixtures.fastFinal, "fast", &failed)

        // Hysteresis hold: input oscillating 0.50 <-> 0.52 inside the band
        // must never toggle the pixel (the edge-flicker killer).
        var s = MaskSmoother(width: 1, height: 1)
        _ = s.step([1])              // on (alpha 0.9: change 1.0 > 0.08)
        var last = s.step([0.5]).first!   // ema 0.54 -> still on (inside band)
        var toggles = 0
        for i in 0..<20 {
            let v: Float = i % 2 == 0 ? 0.52 : 0.50
            let out = s.step([v]).first!
            if out != last { toggles += 1; last = out }
        }
        check(toggles == 0, "hysteresis holds inside the band")

        // Alpha selection: slow frame follows gently, fast frame snaps.
        var slow = MaskSmoother(width: 1, height: 1)
        _ = slow.step([0.5])         // seed (change 0.5 > 0.08 -> alpha 0.9, ema 0.45)
        let seeded = slow.step([0.5]).first!  // change 0.05 <= 0.08 -> alpha 0.6, ema 0.48, still off
        check(seeded == 0, "slow path: small change keeps gentle alpha")
        var fast = MaskSmoother(width: 1, height: 1)
        _ = fast.step([0])           // change 0 -> alpha 0.6, ema 0
        let snap = fast.step([1]).first!      // change 1.0 > 0.08 -> alpha 0.9, ema 0.9 -> on
        check(snap == 1, "fast path: big change snaps to the person")

        // reset() returns to the initial state.
        var r = MaskSmoother(width: 1, height: 1)
        _ = r.step([1])
        check(r.step([1]).first == 1, "on before reset")
        r.reset()
        _ = r.step([0.5])            // from zeros: ema 0.45 -> off
        check(r.step([0.5]).first == 0, "off after reset")

        // featherRadius table and floor.
        check(MaskSmoother.featherRadius(level: 1, width: 1000) == 4, "feather 1 of 1000 = 4")
        check(MaskSmoother.featherRadius(level: 2, width: 1000) == 8, "feather 2 of 1000 = 8")
        check(MaskSmoother.featherRadius(level: 3, width: 1000) == 14, "feather 3 of 1000 = 14")
        check(MaskSmoother.featherRadius(level: 1, width: 100) == 1, "feather floor 1px")
        check(MaskSmoother.featherRadius(level: 0, width: 1000) == 0, "feather level 0 = 0")
        check(MaskSmoother.featherRadius(level: 4, width: 1000) == 0, "feather level 4 = 0")
        check(MaskSmoother.featherRadius(level: -1, width: 1000) == 0, "feather negative = 0")
        return failed
    }
}
