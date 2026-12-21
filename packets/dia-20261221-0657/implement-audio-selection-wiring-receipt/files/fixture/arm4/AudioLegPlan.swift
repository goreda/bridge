// AudioLegPlan.swift - the audio leg's two decisions, as values (BB11).
//
// The session asks two questions about the audio leg, and both answers used to exist only as
// inline branches in a Darwin-only file, so neither could be tested without a Mac:
//
//   1. Does the leg come up live, or does the session play video-only? A missing output
//      device, a refused pacing attach, a throwing start and a refused launch level are
//      STATES, not errors. Every one of them means video-only, and none of them may close
//      the video path.
//   2. Which clock paces presentation? "wall" with no audio master attached,
//      "audio-unanchored" while the master is attached but has accepted no anchor yet, and
//      "audio" once it has. That is ShellClock's own rule (Sources/GorAVMacShell/
//      ShellClock.swift): nowSeconds() is audio-backed only while the master holds a proven
//      anchor, and a lost master after selection fails stop rather than substituting.
//
// Read by GorAVEmbeddedSession (its public videoOnlyStatus and pacingClockKind). Tested on
// Linux by Tests/AudioLegDegradedTests; the session's use of it is pinned by
// Tests/Structure/audio_leg_cannot_gate_video_test.py.
public struct AudioLegPlan: Sendable, Equatable {
    /// The single status token for video-only playback. GorAVEmbeddedSession.videoOnlyStatus
    /// is this value; there is no second copy of the string.
    public static let videoOnlyStatus = "audio unavailable: video-only"

    public enum Outcome: String, Sendable, Equatable {
        case live
        case videoOnly = "video-only"
    }

    public enum ClockKind: String, Sendable, Equatable {
        case wall
        case audioUnanchored = "audio-unanchored"
        case audio
    }

    public let outcome: Outcome
    public let clockKind: ClockKind

    /// Non-nil exactly when the leg is not live: the one line the host surfaces.
    public var status: String? { outcome == .live ? nil : AudioLegPlan.videoOnlyStatus }

    /// The four bring-up facts the session already observes, in the order it observes them.
    /// All four true = live. Any one missing = video-only, which is a state the video path
    /// survives; there is deliberately no fifth "error" outcome, because an audio leg that
    /// cannot come up must never be able to refuse the session.
    public init(sinkPresent: Bool, pacingAttached: Bool, started: Bool, launchApplied: Bool) {
        let live = sinkPresent && pacingAttached && started && launchApplied
        outcome = live ? .live : .videoOnly
        clockKind = live ? .audio : .wall
    }

    /// The clock rule as a pure function of what the clock can actually prove: an attached
    /// master with no accepted anchor does not pace anything yet.
    public static func clockKind(hasAudioMaster: Bool, anchorsAccepted: Int) -> ClockKind {
        guard hasAudioMaster else { return .wall }
        return anchorsAccepted > 0 ? .audio : .audioUnanchored
    }
}
