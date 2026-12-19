import Foundation

/// R7 (arch-195b): primary/secondary text cue selection with per-slot delay,
/// across seeks and reset. The schedule lookup is stateless, so a seek needs
/// no reload: cue identity (trackContentID, cue.index) survives any number of
/// seeks because the track content never changes under the controller.
public struct SubtitleController: Equatable, Sendable {

    public enum Slot: Equatable, Sendable { case primary, secondary }

    /// Identity of the currently displayed cue: stable across seeks, changes
    /// only when track content changes (a different file or a reload).
    public struct CueIdentity: Equatable, Sendable {
        public let trackContentID: UInt64
        public let cueIndex: Int
        public init(trackContentID: UInt64, cueIndex: Int) {
            self.trackContentID = trackContentID
            self.cueIndex = cueIndex
        }
    }

    public private(set) var primary: SubtitleTrack.Track?
    public private(set) var secondary: SubtitleTrack.Track?
    /// Seconds added to the cue timeline per slot: a positive delay shows cues
    /// later (query time minus delay). Default 0.
    public private(set) var primaryDelay: Double = 0
    public private(set) var secondaryDelay: Double = 0
    /// Set false to hide a slot without unloading it (mpv sub-visibility).
    public private(set) var primaryVisible = true
    public private(set) var secondaryVisible = true

    private var primaryContentID: UInt64 = 0
    private var secondaryContentID: UInt64 = 0
    private var primarySchedule: SubtitleSchedule?
    private var secondarySchedule: SubtitleSchedule?

    /// 1ns-225 (LEDGER CONF-global-sub-ass-override): the configured ASS
    /// override policy, handed down from the app's mpv.conf read. nil keeps
    /// today's behaviour. Stored once per controller and passed to both
    /// content-ID compute sites, so cue identity follows the policy.
    public let overridePolicy: SubtitleOverridePolicy?

    public init(overridePolicy: SubtitleOverridePolicy? = nil) {
        self.overridePolicy = overridePolicy
    }

    public mutating func selectPrimary(_ track: SubtitleTrack.Track) {
        primary = track
        primarySchedule = SubtitleSchedule(cues: track.cues)
        primaryContentID = SubtitlePlanContentID.compute(cues: track.cues, styles: track.styles, playResX: track.playResX, playResY: track.playResY, unsupportedOverrides: track.unsupportedOverrides, skippedStyles: track.skippedStyles, overridePolicy: overridePolicy)
        primaryVisible = true
    }

    public mutating func selectSecondary(_ track: SubtitleTrack.Track) {
        secondary = track
        secondarySchedule = SubtitleSchedule(cues: track.cues)
        secondaryContentID = SubtitlePlanContentID.compute(cues: track.cues, styles: track.styles, playResX: track.playResX, playResY: track.playResY, unsupportedOverrides: track.unsupportedOverrides, skippedStyles: track.skippedStyles, overridePolicy: overridePolicy)
        secondaryVisible = true
    }

    public mutating func setDelay(_ seconds: Double, slot: Slot) {
        guard seconds.isFinite else { return }
        switch slot {
        case .primary: primaryDelay = seconds
        case .secondary: secondaryDelay = seconds
        }
    }

    public mutating func setVisible(_ visible: Bool, slot: Slot) {
        switch slot {
        case .primary: primaryVisible = visible
        case .secondary: secondaryVisible = visible
        }
    }

    /// LAUNCH-sub-visibility: the launch decision as a typed value rather than a
    /// literal in the argument list.
    public enum LaunchVisibilityRefusal: Error, Equatable, Sendable {
        case emptyValue
        case unrecognisedValue(String)
    }

    public struct LaunchVisibility: Equatable, Sendable {
        public enum Source: Equatable, Sendable { case flagAbsent, configured }
        public let visibleAtStart: Bool
        public let source: Source
        public init(visibleAtStart: Bool, source: Source) {
            self.visibleAtStart = visibleAtStart; self.source = source
        }
    }

    /// Reads the `--sub-visibility=` launch value. The flag absent means
    /// subtitles start visible, which is the controller's own default; a present
    /// flag must say yes or no; anything else is refused by name instead of
    /// defaulted. The bare-flag form is not this seam, so an empty value is
    /// refused rather than guessed.
    public static func launchVisibility(configured value: String?) -> Result<LaunchVisibility, LaunchVisibilityRefusal> {
        guard let raw = value else {
            return .success(LaunchVisibility(visibleAtStart: true, source: .flagAbsent))
        }
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return .failure(.emptyValue) }
        switch trimmed.lowercased() {
        case "yes", "true", "1": return .success(LaunchVisibility(visibleAtStart: true, source: .configured))
        case "no", "false", "0": return .success(LaunchVisibility(visibleAtStart: false, source: .configured))
        default: return .failure(.unrecognisedValue(raw))
        }
    }

    /// Applies the launch decision to both slots. Visibility only: nothing is
    /// unloaded, so a later setVisible(true) restores the same cues.
    public mutating func applyLaunchVisibility(_ state: LaunchVisibility) {
        setVisible(state.visibleAtStart, slot: .primary)
        setVisible(state.visibleAtStart, slot: .secondary)
    }

    /// Reset selection state: secondary unloaded, delays zeroed, both slots
    /// visible. The primary track stays loaded (mpv sub-reset semantics: the
    /// current external file remains the selected one).
    public mutating func reset() {
        secondary = nil
        secondarySchedule = nil
        secondaryContentID = 0
        primaryDelay = 0
        secondaryDelay = 0
        primaryVisible = true
        secondaryVisible = true
    }

    /// Active cue for one slot at film time `t` (delay applied). nil when the
    /// slot is empty, hidden, or no cue covers the shifted time.
    public func activeCue(at t: Double, slot: Slot) -> SubtitleCue? {
        switch activeCueOutcome(at: t, slot: slot) {
        case .cue(let cue): return cue
        case .hidden, .noTrack, .noCueAtThisTime: return nil
        }
    }

    /// Why a slot has no cue at film time `t`. `activeCue` answers nil for three different
    /// reasons and a renderer cannot tell them apart: the slot is hidden, no track is loaded
    /// into it, or no cue covers the shifted time.
    public enum ActiveCueOutcome: Equatable, Sendable {
        case cue(SubtitleCue)
        case hidden
        case noTrack
        case noCueAtThisTime
    }

    public func activeCueOutcome(at t: Double, slot: Slot) -> ActiveCueOutcome {
        switch slot {
        case .primary:
            guard primaryVisible else { return .hidden }
            guard let s = primarySchedule else { return .noTrack }
            guard let cue = s.activeCue(at: t - primaryDelay) else { return .noCueAtThisTime }
            return .cue(cue)
        case .secondary:
            guard secondaryVisible else { return .hidden }
            guard let s = secondarySchedule else { return .noTrack }
            guard let cue = s.activeCue(at: t - secondaryDelay) else { return .noCueAtThisTime }
            return .cue(cue)
        }
    }

    /// Identity of the active cue for one slot at film time `t`.
    public func activeCueIdentity(at t: Double, slot: Slot) -> CueIdentity? {
        guard case .cue(let cue) = activeCueOutcome(at: t, slot: slot) else { return nil }
        let tid = slot == .primary ? primaryContentID : secondaryContentID
        return CueIdentity(trackContentID: tid, cueIndex: cue.index)
    }
}
