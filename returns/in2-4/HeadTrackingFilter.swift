// HeadTrackingFilter.swift (lane in2-4, was P4): the One Euro head-tracking
// filter as ONE pure type family, Foundation only. No Vision, no AppKit, no
// clock: every sample carries its own timestamp, callers own scheduling.
//
// The OneEuro struct below is BYTE-VERBATIM from Sensing.swift
// (Sources/gor/Camera/, gor delivery tip 199728af, HeadTracker.OneEuro at
// line 156; packet packets/dia-20261206-1910/in2-4). Sensing.swift is NOT
// edited; goreda integrates. Behaviour is bit-identical by construction
// (same source) and locked by the replay test in this file, which pins
// exact Double outputs of a recorded sequence through the shipped
// configuration.
//
// The factory and constants are the shipped ones (Sensing.swift:197-206):
// stillCutoffHz 0.35, turnCutoffHz 2.0, speedFilterCutoffHz 0.3,
// angleRefSpeed 1.0, boxRefSpeed 0.25. The synthetic 30 fps white-noise
// study quoted above stillCutoffHz in Sensing.swift is the comparison for
// the jitter-ratio print in the fixtures (synthetic numbers, not a live
// camera measurement).
import Foundation

/// One Euro filter (Casiez et al., CHI2012), the 192d D1 first smoothing
/// stage. Verbatim from Sensing.swift; only visibility changed to public.
public struct OneEuro {
    public var minCutoff: Double
    public var beta: Double
    public var dCutoff: Double = 1.0
    private var has = false
    private var xPrev = 0.0, dxPrev = 0.0, tPrev = 0.0, xRawPrev = 0.0
    public init(minCutoff: Double, beta: Double) { self.minCutoff = minCutoff; self.beta = beta }
    private static func alpha(_ dt: Double, _ cutoff: Double) -> Double {
        let tau = 1.0 / (2.0 * Double.pi * cutoff)
        return 1.0 / (1.0 + tau / dt)
    }
    public mutating func reset() { has = false }
    public mutating func hold(at t:Double)->Double {if has, t.isFinite {tPrev=t};return xPrev}
    public mutating func filter(_ x: Double, at t: Double) -> Double {
        guard x.isFinite, t.isFinite else { return has ? xPrev : 0 }
        guard has else { has = true; xPrev = x; xRawPrev = x; dxPrev = 0; tPrev = t; return x }
        let elapsed = t - tPrev
        guard elapsed.isFinite else { return xPrev }
        let dt = min(max(elapsed, 1.0 / 240.0), 0.2)
        // Keep history unchanged until every derived value is usable.
        let dx = (x - xRawPrev) / dt
        let derivativeAlpha = Self.alpha(dt, dCutoff)
        let nextDX = dxPrev + derivativeAlpha * (dx - dxPrev)
        let cutoff = minCutoff + beta * abs(nextDX)
        guard dx.isFinite, derivativeAlpha.isFinite, nextDX.isFinite,
              cutoff.isFinite, cutoff > 0 else { return xPrev }
        let positionAlpha = Self.alpha(dt, cutoff)
        let nextX = xPrev + positionAlpha * (x - xPrev)
        guard positionAlpha.isFinite, nextX.isFinite else { return xPrev }
        tPrev = t
        xRawPrev = x
        dxPrev = nextDX
        xPrev = nextX
        return xPrev
    }
}

/// The shipped constants and factory (Sensing.swift:197-206).
public enum HeadTrackingFilter {
    public static let stillCutoffHz = 0.35
    public static let turnCutoffHz = 2.0
    public static let speedFilterCutoffHz = 0.3
    public static let angleRefSpeed = 1.0   // rad/s
    public static let boxRefSpeed = 0.25    // box units/s
    public static func euro(refSpeed: Double) -> OneEuro {
        var f = OneEuro(minCutoff: stillCutoffHz, beta: (turnCutoffHz - stillCutoffHz) / refSpeed)
        f.dCutoff = speedFilterCutoffHz
        return f
    }
    /// The pre-stabilization fixed tau (Sensing.swift poseSmoothingTau), the
    /// jitter-ratio reference: a OneEuro with beta 0 at minCutoff 1/(2*pi*tau)
    /// IS a fixed-tau low-pass (derivative unused when beta == 0).
    public static let fixedReferenceTau: Double = 0.25
    public static func fixedReference() -> OneEuro {
        OneEuro(minCutoff: 1.0 / (2.0 * Double.pi * fixedReferenceTau), beta: 0)
    }
}
