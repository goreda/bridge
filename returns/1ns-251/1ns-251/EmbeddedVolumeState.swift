// GorAVPlaybackCore/EmbeddedVolumeState.swift
// Pure value type for session volume, mute and launch initial audio state, changed through one set(level:muted:) transaction.
// Uses: Foundation
// Engine: gorav

import Foundation

// LEDGER M1 item 2 slice (r2, architect NO-GO revision): CAP-volume-mute /
// PROP-mute / PROP-ao-mute / LAUNCH-volume. Session volume/mute and launch
// initial audio state as a PURE value type: Foundation only, no I/O, no
// clock. Linux-compilable; the Mac session (GorAVEmbeddedSession) applies
// it through the EXISTING AudioUnitSink.setVolume (C3) host call - no new
// sink API, no new state component in the session beyond this one value.
//
// Boundaries (CAP-volume-mute packet contract, architect ruling):
// - remembered level and mute are SEPARATE: mute never rewrites the
//   remembered level; unmute restores it exactly (mpv `mute` semantics;
//   gor cycles the property from MenuActions.menuMute).
// - ONE transaction: a combined remembered level + mute flag change is
//   submitted as a single set(level:muted:) - never setVolume(0) for
//   mute plus a separate mute call.
// - transactional sink acceptance: state mutates ONLY after the sink
//   apply closure returns true. A refused apply leaves every field
//   untouched, so the caller can roll its own cache back to
//   acceptedState - the ACCEPTED state, never an assumed one.
// - no fabricated readback: acceptedState records what the sink
//   ACCEPTED. Nothing here queries the device, and nil means "nothing
//   accepted yet", never a fabricated zero.
// - fence/teardown refusal: seal() makes every later mutation a typed
//   refusal. The session seals on fence()/teardown, before nil'ing the
//   sink.
// - ao-mute (mpv output-device global mute, observed read-only in
//   gor_stats.lua:1099) is NOT implemented: typed .unavailable. It is
//   not an alias of session mute and the LEDGER row stays none.
//
// LaunchAudioState is a DISTINCT type from the accepted live sink state:
// it is a launch-time request carried into open(), validated once, then
// applied through EmbeddedVolumeState like any other change. Reading
// launch values back says nothing about the live sink. LAUNCH-pause is
// NOT in this slice (architect ruling r2.2): no startPaused parameter
// exists at all, so no caller request can be silently ignored; a real
// start-paused admission adds it back as its own reviewed change.

/// The accepted audio state: what the sink actually took, reported back
/// to the host after one transaction. Never assumed, never read back
/// from the device.
public struct EmbeddedAudioState: Equatable, Sendable {
    /// The host's remembered level in [0,1]. Survives mute untouched.
    public let rememberedLevel: Float
    /// Session mute (mpv `mute`): independent of the remembered level.
    public let muted: Bool
    /// What the sink renders: silence while muted.
    public let effectiveLevel: Float

    public init(rememberedLevel: Float, muted: Bool, effectiveLevel: Float) {
        self.rememberedLevel = rememberedLevel
        self.muted = muted
        self.effectiveLevel = effectiveLevel
    }
}

/// Typed result of one host volume/mute application.
public enum EmbeddedVolumeOutcome: Equatable, Sendable {
    /// Sink accepted; carries the accepted state snapshot.
    case applied(EmbeddedAudioState)
    /// Non-finite or outside [0,1] (the sink's own contract). State untouched.
    case refusedInvalid
    /// The sink rejected the apply. State untouched (transactional).
    case refusedSink
    /// Sealed by fence/teardown. State untouched.
    case refusedSealed
}

/// PROP-ao-mute support. Only .unavailable exists: gorav has no
/// output-device global mute implementation (AudioUnitSink exposes
/// kHALOutputParam_Volume on the output unit only, no device mute).
public enum EmbeddedAOMuteSupport: Equatable, Sendable {
    case unavailable
}

/// 1ns-239 (PROP-mute + PROP-ao-mute): the mute state as a reading beside
/// the level it remembered, never a zeroed level.
public struct MuteReading: Equatable, Sendable {
    public let muted: Bool
    public let rememberedLevel: Float
    public let effectiveLevel: Float
    public let aoMuteSupport: EmbeddedAOMuteSupport
    public init(muted: Bool, rememberedLevel: Float, effectiveLevel: Float, aoMuteSupport: EmbeddedAOMuteSupport) {
        self.muted = muted
        self.rememberedLevel = rememberedLevel
        self.effectiveLevel = effectiveLevel
        self.aoMuteSupport = aoMuteSupport
    }
}

/// 1ns-239: a refused mute-path change. A sealed state refuses with .sealed;
/// .invalidLevel carries the offending level (refused, never clamped, never
/// silently repaired).
public enum MuteChangeRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case sealed
    case invalidLevel(Float)
    public var description: String {
        switch self {
        case .sealed: return "sealed"
        case .invalidLevel(let level): return "invalid level: \(level)"
        }
    }
}

public struct EmbeddedVolumeState: Equatable, Sendable {
    public private(set) var rememberedLevel: Float
    public private(set) var muted: Bool
    /// The last ACCEPTED state; nil until the first accepted apply.
    /// A record of accepted writes, never a readback.
    public private(set) var acceptedState: EmbeddedAudioState?
    private var sealed = false

    /// Default matches gor's launch value: PPController.defaultVolume 1.0,
    /// unmuted (gor passes --volume=Int(defaultVolume * 100) at launch).
    public init() {
        rememberedLevel = 1.0
        muted = false
    }

    /// Validating init; nil on a level outside the sink contract.
    public init?(level: Float, muted: Bool) {
        guard EmbeddedVolumeState.isValidLevel(level) else { return nil }
        rememberedLevel = level
        self.muted = muted
    }

    /// The sink contract: finite, inside [0,1]. Refused, never clamped.
    public static func isValidLevel(_ v: Float) -> Bool {
        v.isFinite && v >= 0 && v <= 1
    }

    /// What the sink should render right now: silence while muted.
    public var effectiveLevel: Float { muted ? 0 : rememberedLevel }
    public var isSealed: Bool { sealed }

    /// fence/teardown. Idempotent; every later mutation refuses typed.
    public mutating func seal() { sealed = true }

    /// Session reset (cleanupLegs): back to the launch default and no
    /// accepted state. The seal is kept, so a fenced/torn-down session
    /// stays refusing. Never touches a sink.
    public mutating func resetAccepted() {
        rememberedLevel = 1.0
        muted = false
        acceptedState = nil
    }

    private func snapshot(_ eff: Float) -> EmbeddedAudioState {
        EmbeddedAudioState(rememberedLevel: rememberedLevel, muted: muted, effectiveLevel: eff)
    }

    /// Set the remembered level. While muted the sink receives the muted
    /// effective level (0) and only the remembered level advances, so a
    /// later unmute restores the NEW level (mpv volume-while-muted).
    @discardableResult
    public mutating func setLevel(_ level: Float, apply: (Float) -> Bool) -> EmbeddedVolumeOutcome {
        guard !sealed else { return .refusedSealed }
        guard EmbeddedVolumeState.isValidLevel(level) else { return .refusedInvalid }
        let eff = muted ? 0 : level
        guard apply(eff) else { return .refusedSink }
        rememberedLevel = level
        let s = snapshot(eff)
        acceptedState = s
        return .applied(s)
    }

    /// Mute or unmute. Unmute re-applies the remembered level exactly.
    /// An idempotent set (same value) still goes through the sink apply,
    /// so acceptance is re-affirmed rather than assumed.
    @discardableResult
    public mutating func setMuted(_ newMuted: Bool, apply: (Float) -> Bool) -> EmbeddedVolumeOutcome {
        guard !sealed else { return .refusedSealed }
        let eff = newMuted ? 0 : rememberedLevel
        guard apply(eff) else { return .refusedSink }
        muted = newMuted
        let s = snapshot(eff)
        acceptedState = s
        return .applied(s)
    }

    /// mpv `cycle mute` (gor MenuActions.menuMute).
    @discardableResult
    public mutating func toggleMuted(apply: (Float) -> Bool) -> EmbeddedVolumeOutcome {
        setMuted(!muted, apply: apply)
    }

    /// THE host transaction: combined remembered level + mute flag in one
    /// validation, one sink apply, one state mutation. Never two
    /// half-applied changes; never setVolume(0) as a mute proxy.
    @discardableResult
    public mutating func set(level: Float, muted newMuted: Bool, apply: (Float) -> Bool) -> EmbeddedVolumeOutcome {
        guard !sealed else { return .refusedSealed }
        guard EmbeddedVolumeState.isValidLevel(level) else { return .refusedInvalid }
        let eff = newMuted ? 0 : level
        guard apply(eff) else { return .refusedSink }
        rememberedLevel = level
        muted = newMuted
        let s = snapshot(eff)
        acceptedState = s
        return .applied(s)
    }


    /// 1ns-239: the mute state as a reading. A sealed state refuses with
    /// .sealed; otherwise the reading reports the flag beside the remembered
    /// level it kept (mute never rewrites the remembered level).
    public var muteReading: Result<MuteReading, MuteChangeRefusal> {
        guard !sealed else { return .failure(.sealed) }
        return .success(MuteReading(muted: muted, rememberedLevel: rememberedLevel, effectiveLevel: effectiveLevel, aoMuteSupport: aoMuteSupport))
    }

    /// 1ns-239: the support case the state holds, reported as a case, never
    /// collapsed into a Bool.
    public var aoMuteSupport: EmbeddedAOMuteSupport { .unavailable }

    /// 1ns-239: mute or unmute as a pure state change on this seam (no sink
    /// apply here; the host transaction with the sink stays setMuted(_:apply:)).
    /// Refuses .sealed without moving anything; otherwise sets the flag and
    /// returns the new reading. Unmuting restores the remembered level
    /// exactly: mute never destroys it.
    @discardableResult
    public mutating func setMuted(_ muted: Bool) -> Result<MuteReading, MuteChangeRefusal> {
        guard !sealed else { return .failure(.sealed) }
        self.muted = muted
        return .success(MuteReading(muted: self.muted, rememberedLevel: rememberedLevel, effectiveLevel: effectiveLevel, aoMuteSupport: aoMuteSupport))
    }

    /// 1ns-239: terminal close. The returned state is sealed and refuses
    /// every later change with .sealed; closing an already sealed state is
    /// itself refused with .sealed.
    public func close() -> Result<EmbeddedVolumeState, MuteChangeRefusal> {
        guard !sealed else { return .failure(.sealed) }
        var closed = self
        closed.seal()
        return .success(closed)
    }

    /// 1ns-251: what level is in force at start, as a reading. Validates
    /// through `isValidLevel`; an out-of-range or non-finite request is
    /// refused with the value carried, never clamped, rounded or repaired.
    /// A muted launch starts at effective 0 while the request stays visible.
    public static func launchReading(initialVolume: Float, muted: Bool)
        -> Result<LaunchVolumeReading, MuteChangeRefusal> {
        guard EmbeddedVolumeState.isValidLevel(initialVolume) else {
            return .failure(.invalidLevel(initialVolume))
        }
        return .success(LaunchVolumeReading(initialVolume: initialVolume,
                                            initialMuted: muted,
                                            effectiveAtStart: muted ? 0 : initialVolume))
    }

    /// PROP-ao-mute: output-device global mute. Typed unavailable - there
    /// is no implementation and none is claimed; NOT session mute.
    public static func setOutputDeviceGlobalMute(_ enabled: Bool) -> EmbeddedAOMuteSupport {
        .unavailable
    }
}

/// 1ns-251: the launch volume request as a typed reading - what level is in
/// force at start. This is a LAUNCH-TIME value, not the live sink state: it
/// reports a validated request carried into open() and it is never updated by
/// live changes after launch. The live state is the session's
/// EmbeddedVolumeState; LaunchAudioState stays the request carrier, unchanged.
public struct LaunchVolumeReading: Equatable, Sendable {
    /// The requested level, exactly as given and validated (never clamped).
    public let initialVolume: Float
    /// The requested launch mute flag.
    public let initialMuted: Bool
    /// The level in force at start: 0 while muted, else the requested level.
    public let effectiveAtStart: Float
    public init(initialVolume: Float, initialMuted: Bool, effectiveAtStart: Float) {
        self.initialVolume = initialVolume
        self.initialMuted = initialMuted
        self.effectiveAtStart = effectiveAtStart
    }
}

/// Launch-time initial audio state (LAUNCH-volume only; LAUNCH-pause
/// stays row-none and has NO parameter here - never accept a caller
/// request silently). A validated request carried into open(); it is
/// NOT the accepted live sink state and is never updated by live
/// changes after launch.
public struct LaunchAudioState: Equatable, Sendable {
    /// Initial level request, validated against the sink contract.
    public let initialVolume: Float
    /// Initial mute request. The session applies level+mute COMBINED
    /// (effective 0 while muted, remembered level preserved) BEFORE the
    /// audio producer and pump start - before the first audible frame
    /// (program-order evidence). A muted host start never audibly emits
    /// the remembered level.
    public let initialMuted: Bool

    public init?(initialVolume: Float, muted: Bool) {
        guard EmbeddedVolumeState.isValidLevel(initialVolume) else { return nil }
        self.initialVolume = initialVolume
        self.initialMuted = muted
    }
}
