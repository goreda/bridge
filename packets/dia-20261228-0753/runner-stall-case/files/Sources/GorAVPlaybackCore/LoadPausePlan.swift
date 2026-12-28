import Foundation
import GorAVTimePosition

/// LOAD PAUSED. mpv lets the host set pause before anything is open, and the file then opens
/// paused: the first frame is decoded and shown, the playhead does not move. gorav's tracker
/// already refuses to run while paused, so the missing piece is the rule, not the arithmetic:
/// the pause intent must be applied BEFORE the first frame binds its anchor, and it must survive
/// both the open and a seek.
public enum LoadPauseIntent: String, Equatable, Sendable {
    case play
    case pause
}

public struct LoadPausePlan: Equatable, Sendable {
    public let intent: LoadPauseIntent
    public init(intent: LoadPauseIntent) { self.intent = intent }

    /// The transport state the first frame must enter.
    public var startsPaused: Bool { intent == .pause }
    /// The pause is set on the tracker before the first frame arrives. Applying it after the
    /// anchor is bound would let one clock sample advance the playhead before the pause lands.
    public var appliesPauseBeforeFirstFrame: Bool { true }
    /// The first frame still binds its anchor while the load is paused: the anchor is a fact
    /// about the file, and refusing it would leave the playhead nil until something else moved it.
    public var admitsFirstFrameAnchor: Bool { true }
    /// Whether the playhead advances once the anchor is bound.
    public var advancesPlayhead: Bool { intent == .play }
    /// A seek committed while the load is paused keeps the pause.
    public var keepsPauseAcrossSeek: Bool { intent == .pause }
}

public func loadPausePlan(paused: Bool) -> LoadPausePlan {
    LoadPausePlan(intent: paused ? .pause : .play)
}

/// Applies a plan to a tracker at load time, in the order the plan states. One call site, so a
/// session cannot apply the pause after the anchor and lose the ordering the plan exists for.
public func applyLoadPause(_ plan: LoadPausePlan, to tracker: inout PlayheadTracker, clockNow: Double) {
    if plan.startsPaused { tracker.pause(clockNow: clockNow) }
}
