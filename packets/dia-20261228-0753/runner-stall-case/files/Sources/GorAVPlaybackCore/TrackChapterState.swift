// GorAVPlaybackCore/TrackChapterState.swift
// TRK-1: the session's track and chapter state as one value, and the transitions a viewer actually
// makes on it - switch audio stream mid-film, step a chapter forward, step one back, land, come back.
//
// Why one type. The session kept these facts in four places: `audioTrackSelector` (the request),
// the audio leg's bound stream index (the fact), the tracker's position (an estimate that a committed
// seek ERASES until the next first frame binds one) and the observation store (the published answer).
// Each transition read whichever of those happened to be at hand, so the state a host saw depended on
// the order the pieces were updated in. This type is the one owner: every transition is applied here,
// and `write(into:)` is the one place the record becomes the session's published state.
//
// The defect it closes, in the engine's own code. `ChapterNavigation.target` refuses with
// `.unknownPosition` when the position is nil, and `PlayheadTracker.seekCommitted(anchor: nil)` - what
// `GorAVEmbeddedSession.seek(toSeconds:)` calls on every committed seek - makes the next `read` nil
// until a first frame binds an anchor. `navigateChapter` reads the tracker and steps from it, so the
// SECOND chapter step of a viewer's double-press refuses, and "jump forward, come back" is a refusal
// rather than a return. The step here falls back to the position the last committed chapter seek
// landed on, which is a fact the session already proved (`seekCounter` moved, the plane is live); the
// PUBLISHED chapter still comes only from a landing readback, so this cannot publish a target the
// film never reached.
//
// Pure Foundation + GorAVStateModels, no I/O, no clock: Linux-compiled, and witnessed by
// Sources/track-chapter-tests.
import Foundation
import GorAVStateModels

/// Why a track or chapter transition did not happen. Every case is a refusal with no state change:
/// a state machine that half-applies a viewer's command is the defect this type exists to prevent.
public enum TrackChapterRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// No inventory has arrived: nothing is open, so no chapter can be named or stepped.
    case noInventory
    /// The inventory is known and carries no chapters. Stepping has nowhere to go.
    case noChapters
    /// No readback and no committed chapter seek to step from.
    case unknownPosition
    /// The chapter table is ambiguous or nonmonotonic; ChapterNavigation owns that rule.
    case invalidInventory
    /// Already on the first chapter (back) or the last one (forward).
    case boundary
    /// The audio selection itself was refused; the audio refusal is carried, not flattened.
    case audio(AudioTrackRefusal)

    public var description: String {
        switch self {
        case .noInventory: return "noInventory"
        case .noChapters: return "noChapters"
        case .unknownPosition: return "unknownPosition"
        case .invalidInventory: return "invalidInventory"
        case .boundary: return "boundary"
        case .audio(let r): return "audio(\(r.description))"
        }
    }
}

/// What a resolved audio selection asks the session to do. The distinction is not cosmetic: a viewer
/// who picks the stream already playing must not pay a leg restart (the switch reopens the audio leg
/// and re-anchors it), so the caller has to be able to tell the two apart without re-deriving them.
public enum AudioSelectionPlan: Equatable, Sendable {
    /// The chosen stream is the one already bound: record the selector, touch no leg.
    case alreadyBound(index: Int)
    /// A different stream: the caller reopens the audio leg on this container index.
    case rebind(index: Int)

    public var index: Int {
        switch self {
        case .alreadyBound(let i), .rebind(let i): return i
        }
    }
}

/// What one `write(into:)` did. `nil` for a property means this write left it alone, which is a
/// different answer from writing "no" - the distinction the chapter publish decision already draws.
public struct TrackChapterWrite: Equatable, Sendable {
    public let audio: ObservationValue?
    public let chapter: ObservationValue?
    /// Whether the store's own value changed. False covers both "written, already the same" (a dedup
    /// skip) and "not written at all"; the two optionals above tell those apart.
    public let changed: Bool
    public init(audio: ObservationValue?, chapter: ObservationValue?, changed: Bool) {
        self.audio = audio; self.chapter = chapter; self.changed = changed
    }
}

/// The session's audio-stream and chapter state, plus the transitions that move it.
///
/// Value type: the session owns exactly one instance and applies transitions under its own isolation,
/// the same shape PlayerControlPlane already has on this side of the engine.
public struct TrackChapterState: Sendable, Equatable {
    /// The chapter table the session accepted for this source, in container order. Empty is a real
    /// answer once `chaptersKnown` is true: a film with no chapters.
    public private(set) var chapters: [ChapterNavigationEntry] = []
    /// Whether a chapter inventory has arrived at all. Until it has, "no chapters" is not known and
    /// must not be published as one.
    public private(set) var chaptersKnown = false

    /// The audio tracks the container offered, as the control layer sees them.
    public private(set) var audioTracks: [AudioTrackInfo] = []
    /// The selector in force. `auto` until a viewer picks, and it survives a re-bind: the request is
    /// not rewritten by the answer.
    public private(set) var audioSelector: AudioTrackSelector = .auto
    /// The container index the audio leg actually bound. nil with `audioMeasured` true means the
    /// engine reports no bound audio (a video-only film), which is a fact, not an absence of one.
    public private(set) var audioIndex: Int32?
    public private(set) var audioMeasured = false

    /// The chapter the playhead is in, as last MEASURED by a landing readback. Never the chapter a
    /// seek asked for: a clamped or short seek lands somewhere else, and publishing the target would
    /// be a record of a landing nothing verified.
    public private(set) var chapter: Int?
    public private(set) var chapterMeasured = false

    /// Where the next chapter step computes from: the last landing, else the start a committed
    /// chapter seek was proven to land on. This is the piece the tracker cannot supply after a seek,
    /// because a committed seek erases its anchor until the next first frame.
    public private(set) var navigationSeconds: Double?

    public init() {}

    // MARK: - Inventory

    /// A chapter inventory arrived (open, or a refresh of the same source). A different table than
    /// the one in hand voids the chapter claim: the index a landing produced against the old table
    /// says nothing about the new one, and leaving it standing would publish a chapter of a table
    /// that no longer exists. The claim becomes a MEASURED "unavailable" (the surface's own `.none`,
    /// mpv's shape for a property that has no value right now) rather than a silent stale index. The
    /// navigation position is kept - the playhead did not move because the table did.
    public mutating func setChapters(_ entries: [ChapterNavigationEntry]) {
        if chaptersKnown && entries != chapters {
            chapter = nil
            chapterMeasured = true
        }
        chapters = entries
        chaptersKnown = true
    }

    /// The audio tracks this container offers. Selection is resolved against these, never against a
    /// remembered list: a re-open can change the inventory under the same selector.
    public mutating func audioInventory(_ tracks: [AudioTrackInfo]) {
        audioTracks = tracks
    }

    /// The audio leg's ACTUAL bound index, reported after an open or a switch. The state records the
    /// fact and leaves the selector alone: a viewer asked for a language, the engine bound an index,
    /// and both are true.
    public mutating func bindAudio(index: Int32?) {
        audioIndex = index
        audioMeasured = true
    }

    /// A new source, or a close: nothing measured survives it. A host that reads the store after this
    /// sees the last published values until something writes again - this type publishes nothing on
    /// close, because a teardown owns that moment and "no audio" from a dead session would be a claim
    /// about a film that is not open.
    public mutating func close() {
        self = TrackChapterState()
    }

    // MARK: - Transitions

    /// Resolve a viewer's audio choice against the current inventory, without touching a leg and
    /// without recording anything. A request is not a fact: the selector is recorded by
    /// `audioSwitchCommitted` once the leg has accepted the stream, so a refused or failed switch
    /// leaves the state naming the stream that is actually playing.
    public func selectAudio(_ selector: AudioTrackSelector)
        -> Result<AudioSelectionPlan, TrackChapterRefusal> {
        switch AudioTrackPlan.select(selector, from: audioTracks) {
        case .failure(let refusal):
            return .failure(.audio(refusal))
        case .success(let track):
            if let bound = audioIndex, Int(bound) == track.index {
                return .success(.alreadyBound(index: track.index))
            }
            return .success(.rebind(index: track.index))
        }
    }

    /// The audio leg accepted the switch: record the selector the viewer asked for and the container
    /// index the leg bound. Called on the already-playing path too, so the selector is recorded even
    /// when no leg is reopened.
    public mutating func audioSwitchCommitted(_ selector: AudioTrackSelector, index: Int32) {
        audioSelector = selector
        bindAudio(index: index)
    }

    /// The next or previous chapter's start, in seconds.
    ///
    /// `readback` is the caller's current position read (nil after a committed seek, and nil before
    /// the first frame). When it is not there, the step computes from the last committed chapter seek
    /// instead of refusing: that is the difference between a double-press working and the second
    /// press failing. The position this returns is NOT recorded - only `chapterSeekCommitted` records
    /// a position, because only a proven commit makes it true.
    public mutating func stepChapter(_ direction: ChapterDirection, readback: Double?)
        -> Result<Double, TrackChapterRefusal> {
        guard chaptersKnown else { return .failure(.noInventory) }
        guard !chapters.isEmpty else { return .failure(.noChapters) }
        let measured = readback.flatMap { $0.isFinite ? $0 : nil }
        let position = measured ?? navigationSeconds
        do {
            let entry = try ChapterNavigation.target(entries: chapters, position: position,
                                                     direction: direction)
            return .success(entry.startSeconds)
        } catch let refusal as ChapterNavigationRefusal {
            switch refusal {
            case .unavailable: return .failure(.noChapters)
            case .invalidInventory: return .failure(.invalidInventory)
            case .unknownPosition: return .failure(.unknownPosition)
            case .boundary: return .failure(.boundary)
            }
        } catch {
            return .failure(.unknownPosition)
        }
    }

    /// A chapter seek was proven committed at `startSeconds` (the session's own commit check already
    /// passed). From here the next step computes from that start even while the tracker has no anchor.
    public mutating func chapterSeekCommitted(startSeconds: Double) {
        guard startSeconds.isFinite, startSeconds >= 0 else { return }
        navigationSeconds = startSeconds
    }

    /// A landing readback arrived (the tracker's position, which is an estimate of where playback
    /// landed, not decoder truth). Answers the publish decision so the caller publishes from it and
    /// nothing else, and records the chapter only when the decision says one was measured.
    ///
    /// A missing or non-finite readback publishes nothing and leaves the last chapter standing: a
    /// readback that has not arrived is "not known", not "no chapter".
    @discardableResult
    public mutating func landed(atSeconds: Double?) -> ChapterPublishDecision {
        let decision = chapterPublishDecision(landedSeconds: atSeconds, in: chapters)
        if let seconds = atSeconds, seconds.isFinite { navigationSeconds = seconds }
        switch decision {
        case .publish(let index):
            chapter = index
            chapterMeasured = true
        case .publishNothing(.outsideChapterSpans):
            // An empty inventory reaching here is a MEASURED absence: the film has no chapters, and
            // "none" is the honest answer. A position outside every span of a real table is not a
            // measurement of anything, so it changes no state.
            if chapters.isEmpty {
                chapter = nil
                chapterMeasured = true
            }
        case .publishNothing(.noLandingReadback):
            break
        }
        return decision
    }

    // MARK: - Writing the state into the session's published state

    /// Publish what this state has measured, through the same two publishers the session already
    /// uses, and answer what was written.
    ///
    /// Nothing is invented here: `aid` is written only once a leg has reported a bound index (or
    /// reported that it has none), and `chapter` only once a landing has measured one - or once an
    /// inventory has measured that the film has none. A state that has measured neither writes
    /// nothing, which is not the same as writing "no".
    @discardableResult
    public mutating func write(into store: ObservationStore) -> TrackChapterWrite {
        var audioValue: ObservationValue? = nil
        var audioChanged = false
        if audioMeasured {
            audioValue = trackObservation(.audio, index: audioIndex).value
            audioChanged = publishTrackObservation(.audio, index: audioIndex, to: store)
        }
        var chapterValue: ObservationValue? = nil
        var chapterChanged = false
        if chapterMeasured || (chaptersKnown && chapters.isEmpty) {
            chapterValue = chapterObservation(index: chapter).value
            chapterChanged = publishChapterObservation(index: chapter, to: store)
        }
        return TrackChapterWrite(audio: audioValue, chapter: chapterValue,
                                 changed: audioChanged || chapterChanged)
    }
}
