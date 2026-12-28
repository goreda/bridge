import Foundation
import GorAVStateModels

/// VOLUME CONTROL at the host boundary. mpv's volume is a PERCENT in [0,100]
/// and mpv clamps: "add volume 5" at 100 stays at 100, "set volume 150" lands
/// at 100, and "cycle mute" flips the flag without touching the level. gorav's
/// sink contract is the opposite shape: a FRACTION in [0,1], refused and never
/// clamped (EmbeddedVolumeState: "finite, inside [0,1]. Refused, never clamped").
///
/// This is the boundary between those two contracts: percent in, clamp where
/// mpv clamps, convert to the sink's fraction, and report whether the request
/// had to move so a host sees the difference instead of a silent change. Mute
/// never rewrites the remembered level, which is the sink owner's own rule too.

/// One reading in mpv's units, taken from what the sink ACCEPTED.
public struct VolumeControlReading: Equatable, Sendable {
    /// 0...100. mpv's own unit for the volume property.
    public let levelPercent: Double
    public let muted: Bool

    public init(levelPercent: Double, muted: Bool) {
        self.levelPercent = levelPercent
        self.muted = muted
    }

    /// From the sink's accepted state: remembered level in [0,1] times 100.
    /// The EFFECTIVE level is deliberately not used: a muted sink reports 0
    /// there, and that zero is not the level a later unmute restores.
    public init(_ state: EmbeddedAudioState) {
        self.levelPercent = VolumeControlReading.percent(level: state.rememberedLevel)
        self.muted = state.muted
    }

    /// The sink's own unit for a percent: clamped into [0,1], never outside it,
    /// so the sink never has to refuse a level this boundary produced.
    public static func fraction(_ percent: Double) -> Float {
        guard percent.isFinite else { return 0 }
        let clamped = Swift.min(Swift.max(percent, 0), 100)
        return Float(clamped / 100)
    }

    /// mpv's volume property value for a sink level: percent, [0,100]. The
    /// observation surface publishes mpv's own vocabulary (ObservationSurface:
    /// "raw values equal to the mpv property names ... so a script-side observer
    /// table ports without renaming"), so a sink level must be converted here
    /// and never published as-is: 0.4 is 40 on that surface, not 0.4.
    public static func percent(level: Float) -> Double {
        guard level.isFinite else { return 0 }
        let bounded = Swift.min(Swift.max(level, 0), 1)
        let scaled = Double(bounded) * 100
        // Float cannot hold 0.35 exactly: a naive conversion publishes
        // 34.99999940395355 for a level the host set as 35. A percent within
        // 1e-4 of a whole number is reported as that whole number, so the
        // surface carries the number the host meant; anything else keeps its
        // value (a legitimate 12.5 stays 12.5 rather than rounding to 13).
        let nearest = scaled.rounded()
        return abs(scaled - nearest) < 0.0001 ? nearest : scaled
    }
}

public enum VolumeControlOp: Equatable, Sendable {
    /// Absolute, in percent (mpv "set volume N").
    case setPercent(Double)
    /// Relative, in percent points (mpv "add volume N").
    case adjustPercent(Double)
    /// mpv "cycle mute": flips the flag, keeps the level.
    case toggleMute
    case setMuted(Bool)
}

public enum VolumeControlRefusal: String, Equatable, Sendable {
    case nonFinitePercent = "non-finite-percent"
}

/// What to apply, in mpv's units. clamped says the request had to move to fit
/// [0,100]; it is false for every mute operation.
public enum VolumeControlDecision: Equatable, Sendable {
    case apply(levelPercent: Double, muted: Bool, clamped: Bool)
    case refused(VolumeControlRefusal)
}

/// What the host gets back after the session applied a decision.
public enum VolumeControlOutcome: Equatable, Sendable {
    /// The sink accepted; carries what it took.
    case applied(EmbeddedAudioState)
    /// The request itself was invalid (non-finite percent).
    case refused(VolumeControlRefusal)
    /// The sink owner refused: invalid for it, rejected by the sink, or sealed.
    case refusedBySink(EmbeddedVolumeOutcome)
    /// No sink is open on this session.
    case notOpen
    /// Nothing has been accepted yet, so a relative or mute operation has no
    /// base to move from. Absence, never a fabricated 100 / unmuted.
    case noAcceptedState
}

/// The decision table. A relative operation moves from the reading it is given,
/// an absolute one ignores the reading's level but keeps its mute flag, and no
/// mute operation changes the level.
public func decideVolumeControl(op: VolumeControlOp, reading: VolumeControlReading) -> VolumeControlDecision {
    func clampedPercent(_ value: Double) -> (percent: Double, clamped: Bool) {
        let bounded = Swift.min(Swift.max(value, 0), 100)
        return (bounded, bounded != value)
    }
    switch op {
    case .setPercent(let percent):
        guard percent.isFinite else { return .refused(.nonFinitePercent) }
        let (value, clamped) = clampedPercent(percent)
        return .apply(levelPercent: value, muted: reading.muted, clamped: clamped)
    case .adjustPercent(let delta):
        guard delta.isFinite else { return .refused(.nonFinitePercent) }
        let (value, clamped) = clampedPercent(reading.levelPercent + delta)
        return .apply(levelPercent: value, muted: reading.muted, clamped: clamped)
    case .toggleMute:
        return .apply(levelPercent: reading.levelPercent, muted: !reading.muted, clamped: false)
    case .setMuted(let muted):
        return .apply(levelPercent: reading.levelPercent, muted: muted, clamped: false)
    }
}
