// ================================================================
//  GorAVEmbeddedSession.swift - r3 REAL INTERNALS (replaces the r2
//  candidate verbatim-adopted shell). gorav L7/L8 factory gap.
//  Against goreda/gorav @ 63093a8cbd67b4e81feee94bb03025f93b9052e8.
//
//  Session-shaped linkable API: open / pause / seek / volume / stop /
//  events / snapshot, video onto the host's NSView through the E1
//  embed variant of MetalPresenter (canonical seam per Main 00:53:
//  host supplies the player NSView; the presenter embeds its
//  layer-backed view and owns the layer lifecycle). Audio via
//  AudioUnitSink. Seek via the LANDED M4 orchestration
//  (ShellSeekBridge + shellPerformSeek + SeekOrchestration.
//  coordinateSeekAudio + BoundAudioPump) - the same composition the
//  trunk's runMuxedBody seek-probe path runs.
//
//  Trunk bindings below were verified against actual source at the
//  pin (binding table in the accompanying report), EXCEPT two that
//  land with the coordinator's r2/E1 composition and are NOT in the
//  pin: AudioUnitSink.setVolume (C3) and MetalPresenter(embedIn:) (E1).
//  Removed from r2: the fabricated .opened(nil,0,0) emission and the
//  nonexistent PlaybackIdentityAuthority.hasAvailableIdentity probe.
//
//  SINGLE-USE INSTANCE (Main 01:03): one session opens once. After
//  stop/failure/teardown the host DISCARDS the instance and creates a
//  new one (the gor-side factory does exactly this); there is no
//  reopen path on a used session.
//
//  ACTOR CONSISTENCY (review 00:54): every mutable property is
//  touched only on @MainActor. Pump/audio completion hops re-enter
//  via Task { @MainActor in }. No nonisolated async mutation.
//
//  REAL STATE (review 00:54): the coordinator's PlayerControlPlane
//  arbitrates every transition; lifecycleState and generation report
//  the plane, never a constant. PLANE VERSION NOTE: r2 in the e1r2
//  bundle has a seek-origin bug fixed in coordinator r3; the 12-XCTest
//  Linux venue is still PENDING (Main 00:58). This file uses only the
//  plane's public API (apply/allows/state/generation/seekAllowed); the
//  final composition MUST carry coordinator r3's plane, not r2.
//
//  E1 DEPENDENCY: the presenter construction is isolated in
//  makePresenter(); the exact E1 init label binds to the Metal
//  writer's landed variant. This file does not compile until E1
//  lands - honestly labeled, no pretend build.
//
//  MAC-GATED: the AppKit presenter and shell bodies compile only where AppKit
//  exists. The seek-leg performer above the guard is platform independent and
//  types against GorAVPlaybackCore on Linux as well.
//
//  PACKAGE NOTE (coordinator-owned): the r2 target dependency list
//  needs GorAVSeekComposition and GorAVNativeProbeKit added for the
//  BoundAudioPump / SeekOrchestration / SeekTime imports below.

/// C10: performs the seek-leg machine's effects on the session: trace each
/// one, and surface failSeek as the session's failure event. O1-O4 effects
/// are performed by SeekOrchestration.coordinateSeekAudio (the effect
/// performer of record until the hook runs in a Mac build), so they are
/// traced here, never executed twice.
private struct SessionSeekLegPerformer: SeekLegEffectPerformer {
    let trace: (SeekLegEffect) -> Void
    let fail: (String) -> Void
    func performSeekLegEffects(_ effects: [SeekLegEffect]) {
        for e in effects {
            trace(e)
            if case .failSeek(let reason) = e { fail(reason) }
        }
    }
}

// ================================================================
// Platform-independent imports stay outside the AppKit guard: the seek-leg
// performer below is plain playback-core code and has to typecheck on Linux too.
import Foundation
import GorAVCore
import GorAVPlaybackCore
import GorAVSubtitles
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVSeekComposition
import GorAVAudioClockSwift
import StereoLookNativeContract

#if canImport(AppKit)
import AppKit
import Metal
import GorAVMacShell
import GorAVMetalPresenter
import GorAVPlaybackCorePhoton
import GorAVPlaybackCoreSeek
import GorAVSourceCache
import GorAVStateModels
import GorAVTimePosition

/// Carries the pump's refusal reason out of the callback's own executor into this session's diag
/// ring. The pump reports at most once per replacement, so the lock is uncontended; it exists
/// because the callback runs off the MainActor.
private final class VideoSourceReplacementRefusalName: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: String?
    func record(_ name: String) { lock.lock(); stored = name; lock.unlock() }
    var value: String? { lock.lock(); defer { lock.unlock() }; return stored }
}

/// Typed refusals. Everything outside the shell's proven envelope is a
/// refusal, never a silent fallback (matches trunk shell discipline).
public enum EmbeddedRefusal: Error, Equatable {
    case unsupportedSource(String)   // non-local-file
    case unsupportedCommand(String)  // setRate/selectTrack/screenshot/replace
    case seekUnavailable(String)     // no bridge/binding, or plane gate
    case identityExhausted           // PlaybackIdentityAuthority typed nil
    case pacingRefused               // attachPacing typed false
    case audioRefused                // AudioUnitSink bring-up refused
    case stopFlagRefused             // AtomicU64 cell refused
    case bridgeRefused               // ShellSeekBridge attach failed closed
    case alreadyOpen
    case notOpen
    case illegalState(String)        // PlayerControlPlane refusal, typed
}

/// Typed event stream for the embedder. Every case is emitted only
/// from an actual observed transition; nothing is fabricated.
/// Never carries URLs, paths with credentials, or loggable secrets
/// (PlayerBoundary rule).
public enum EmbeddedEvent: Sendable, Equatable {
    /// Both decoders opened (streams known). fileLoaded-equivalent:
    /// NOT firstVideoFrame, NOT playing (PlayerBoundary).
    case opened
    /// First presentation anchor observed on the pump (set at the
    /// first frame decision) - the honest first-presentation signal
    /// available to this venue.
    case firstFrame
    case paused
    case resumed
    case seekCommitted(seconds: Double)
    /// Terminal. reason is a typed token: eof / userStop / cancelled /
    /// windowClosed / teardown / audioClosedMuted / seekRequiresClose.
    case ended(reason: String)
    /// Typed failure token only - never a free-form path or URL.
    case failed(String)
    /// Audio is not a full A/V partner on this open: either audio opened but its seek
    /// descriptor/binding was unavailable, or the audio leg could not be brought up at all
    /// (see `audioStatus` for the one-line reason).
    /// Audio opened but its seek descriptor/binding was unavailable:
    /// audio plays through the trunk's runPaced fallback, seek refuses
    /// typed. Emitted at open so the host never reads the session as a
    /// full A/V success (Main 00:58: no success stub while audio is
    /// absent or unbound).
    case audioUnbound
    case durationKnown(seconds: Double)
    case timePos(seconds: Double, generation: Int)
    case volumeChanged(Float)
    /// M1/M2 track surface (items 3+4): the inventory/selection snapshot
    /// changed; nil means unavailable (close, ambiguous inventory, or a
    /// video-replacement namespace the surface cannot honestly compose).
    /// Published change-only from actual decoder/selection facts. Adding
    /// this case requires a case arm in every exhaustive EmbeddedEvent
    /// switch (consumer list recorded in the packet README).
    case trackSurfaceChanged(TrackSurfaceSnapshot?)
}

/// Local producer receipt. ShellAudioPump.Outcome's memberwise
/// initializer is INTERNAL cross-module (XBPP r3 compile finding), so
/// the session's producer tasks carry this own type instead.
public struct EmbeddedProducerOutcome: Sendable, Equatable {
    public let pushed: Int
    public let terminal: ShellAudioPump.Terminal
    public init(pushed: Int, terminal: ShellAudioPump.Terminal) {
        self.pushed = pushed
        self.terminal = terminal
    }
}

/// What the session can actually source. Unknown stays nil - no
/// fabricated values (review 00:53).
public struct EmbeddedSnapshot: Sendable, Equatable {
    /// Read-only measured diagnostics. Sequence is local to this session.
    public var seekTrace: [String] = []
    /// native111: pause/resume toggle decisions, INCLUDING the silent
    /// idempotent-guard exits - native107 showed a resume toggle completing
    /// with zero trace, and without this ring a swallowed toggle is
    /// indistinguishable from a no-op. Text only; no behavior change.
    public var controlTrace: [String] = []
    public var audioFirstAdmissionWallSeconds: [Double] = []
    public var audioLandingFirstSampleSeconds: [Double] = []
    /// Pace-anchor media seconds (set at the first frame decision of
    /// the current presentation generation; reset on seek). This is
    /// the actual presentation anchor, not a sampled playhead; nil
    /// before the first frame.
    public var anchorMediaSeconds: Double?
    public var isPaused: Bool?
    /// nil: no honest duration source exists at the pin.
    public var timePositionSeconds: Double?
    /// G3: presented frame size, drawable size and on-screen video rect incl. the host transform.
    /// nil before the first presented frame.
    public var effectiveVideo: EffectiveVideoGeometry?
    public var durationSeconds: Double?
    /// Terminal pump counters from the actual PumpStats of the last
    /// finished pump run (EOS, cancel, failure or windowClosed).
    /// nil while no pump run has ended in this session - never a
    /// placeholder zero (XA9: previously documented but never set).
    public var shown: Int?
    public var dropped: Int?
    public var waits: Int?
    /// Real plane state + generation (never a constant).
    public var lifecycle: PlayerLifecycleState = .idle
    public var generation: UInt64 = 0
    /// native87 B-gate LIVE fields (additive; nil = honest absence, never a
    /// placeholder zero): accepted presentations - live from the running
    /// pump while open, the terminal PumpStats.shown once the pump ended.
    public var presentedFrames: Int?
    /// native96 instrumentation: pre-target frames discarded by the pump's
    /// seek-landing catch-up (PlaybackCore preSeekLanding), live from the
    /// running pump. nil once no pump is running - the terminal aggregate
    /// already carries all drops in dropped; no fabricated zero.
    public var seekLandingDrops: Int?
    /// native99 instrumentation: pts of the most recent seek-landing drop
    /// (PlaybackCore preSeekLanding), live from the running pump. nil while
    /// no drop has occurred in this presentation generation - honest
    /// absence, never a fabricated zero.
    public var seekLandingLastDropPTS: Double?
    /// native100 instrumentation (goreda T2 blind spot): landing shows
    /// refused while the landing was still pending, live from the running
    /// pump - total, commit tryAdmit-nil, and sink.show-false splits. nil
    /// while no pump is running - honest absence, never a fabricated zero.
    public var seekLandingFencedShows: Int?
    public var seekLandingFencedAdmitNil: Int?
    public var seekLandingFencedSinkFalse: Int?
    /// Frames handed to the sink while a seek landing was pending, cumulative
    /// for the running pump. nil while no pump is running.
    public var seekLandingSubmitMarks: Int?
    /// native100 instrumentation: most recent / maximum decoded pts seen by
    /// the pump while the landing was pending and the anchor nil (unbounded,
    /// includes fenced >=target arrivals). nil while none seen in this
    /// presentation generation - honest absence, never a fabricated zero.
    public var seekLandingLastDecodedPTS: Double?
    public var seekLandingMaxDecodedPTS: Double?
    /// native101: frames skipped by the decoder's post-seek preroll window
    /// (FFmpegSoftwareDecoder.seekPrerollSkipped) - source-side catch-up
    /// progress now that pre-target frames never reach the pump on this
    /// path. nil while no decoder exists - honest absence.
    public var seekPrerollSkipped: Int?
    /// Real AudioUnit render callbacks (every buffer render, all silence
    /// forms included). nil while no audio unit exists.
    public var audioCallbacks: UInt64?
    /// Intentional-pause silence frames rendered while quiesced (the real
    /// pause contract's own counter, AudioUnitSink.pausedSilenceFrames).
    public var audioIntentionalSilenceFrames: UInt64?
    /// Real ring content frames delivered to the unit (underrun shortfall
    /// excluded). nil while no audio unit exists.
    public var audioNonSilenceFrames: UInt64?
    /// BB11: which clock paces this session - "wall" with no audio master attached,
    /// "audio-unanchored" while the master has no accepted anchor, "audio" once it has.
    /// Read from the clock at snapshot time (AudioLegPlan.clockKind), so a teardown that
    /// detaches the master cannot leave a stale value. nil before the clock exists.
    public var pacingClockKind: String?
    /// Seeks committed this session. Pair with seekTrace and
    /// audioLandingFirstSampleSeconds for the landing witnesses.
    public var seekCommittedCount: UInt64 = 0
    /// The last committed seek as a value (target, count, paused flag). nil target
    /// until a seek commits: absence, never a fabricated 0.0.
    public var seekControl: SeekControlReadback = .empty
    /// The pump reached its typed endOfStream terminal reason. Never
    /// inferred from counters or playhead position.
    public var eofReached = false
    /// The pump's typed terminal reason (rawValue); nil while running.
    public var pumpEndReason: String?
    public init() {}
}

public struct NativeStereoEntryReceipt: Equatable, Sendable {
    public let originalMediaID: String
    public let playbackMediaID: String
    public let prepared: Bool
    public let evidence: NativeStereoEntryEvidence
    public init(originalMediaID: String, playbackMediaID: String, prepared: Bool,
                evidence: NativeStereoEntryEvidence) {
        self.originalMediaID=originalMediaID; self.playbackMediaID=playbackMediaID
        self.prepared=prepared; self.evidence=evidence
    }
}

@MainActor
public final class GorAVEmbeddedSession {

    public var onEvent: ((EmbeddedEvent) -> Void)?

    // MARK: Host + identity

    /// Host-owned player view (canonical E1 seam; supersedes the r2
    /// caller-CAMetalLayer shape). The session never creates an NSWindow.
    private let hostView: NSView
    private let runID: String
    /// Host explicitly registers the preparation implementation. No implicit
    /// browser/player fallback. Linux process backend is not Darwin support.
    public typealias SourcePreparer = @Sendable (String, String?, SourcePreparationCancellation) async throws -> PreparedLocalMedia
    private let sourcePreparer: SourcePreparer?
    private var sourcePreparationCancellation: SourcePreparationCancellation?
    private var preparingSource = false
    private var preparedMedia: PreparedLocalMedia?

    // MARK: Real state (PlayerControlPlane, coordinator r2)

    private var plane = PlayerControlPlane()
    /// Pause state captured at seek entry so it survives the seek
    /// (review: preserve paused state across seek).
    private var wasPausedAtSeek = false
    // C10 RUN5 wiring (contract section 1, follow-up F1). The session feeds
    // the seek-leg driver: SeekLandingStateMachine DECIDES through
    // SeekTagAdapter tags, SeekOrchestration.coordinateSeekAudio remains the
    // effect performer of record (O1-O4) until the hook runs in a Mac build.
    // NOT_RUN: compiled-by-Codemagic only until then.
    private var seekLegDriver: SeekLegDriver?
    private var activeSeekTag: SeekTagAdapter.Tag?
    private var seekLegBeginWall: ContinuousClock.Instant?
    private var seekLegLastCounters = SeekTagAdapter.Counters()
    private var seekLegWatch: Task<Void, Never>?
    /// Set by tearDownInternal only (user stop / close / teardown). A
    /// pump-EOF teardown (pumpDidFinish) never sets it, so the gate loop can
    /// tell a real cancel from the RUN5 pump-EOF shape.
    private var userStopRequested = false

    // MARK: Trunk legs (all MainActor-confined)

    private var session: SessionID?
    private var commit: CancelCommit?
    private var clock: ShellClock?
    private var audio: AudioUnitSink?
    /// 2530-8: where this session's decoders come from. `.production` is the FFmpeg adapter, which
    /// is what every app caller gets; a test passes fakes.
    private let dependencies: EmbeddedSessionDependencies
    private var decoder: (any EmbeddedSessionVideoDecoding)?
    private var adec: (any EmbeddedSessionAudioDecoding)?
    private var openedPath: String?
    // R6 (arch-195l): audio track/delay state. The delay applies live
    // (pacing read-side offset) and is re-applied at every open; the track
    // selector applies live via setAudioTrack and at open for .index.
    private var audioDelaySeconds = 0.0
    /// One-line reason the session is video-only: set when the audio leg could not be
    /// brought up (no output device, refused pacing attach, throwing start, or a refused
    /// launch level). Audio-degraded playback (arch 2026-12-16): the audio leg never closes
    /// the video path. Never a fabricated success - nil means audio is live.
    private var audioUnavailableStatus: String?
    /// Why the audio leg is not live, as the value that owns the line and the token. nil while the
    /// leg is live, and nil on a path that never had an audio leg to bring up.
    private var audioUnavailableCause: AudioUnavailableCause?
    /// The cause by name, for the run line and for a later diagnosis. Read-only.
    public var audioUnavailableReason: String? { audioUnavailableCause?.rawValue }
    /// What the audio leg actually is: nil when audio is live, otherwise the one-line
    /// reason this session plays video only. Read-only; the host surfaces it once.
    public var audioStatus: String? { audioUnavailableStatus }
    /// The audio leg's stream substitution: non-nil exactly when the leg is live AND the automatic
    /// selection bound a stream other than the one the file pointed at. A leg that is not live says
    /// so on audioStatus; the two facts never share a field. Read-only; the host surfaces it once.
    public var audioSelectionStatus: String? { audioLegSelection?.fallbackStatus }
    private var audioLegSelection: AudioSelection?
    /// Which clock paced this session, on the rule ShellClock.swift states at
    /// Sources/GorAVMacShell/ShellClock.swift:9-13 (blob 543ceb13):
    /// "Once an AudioMasterPacingClock is attached AND holds a proven anchor, nowSeconds() is
    /// AUDIO-BACKED (the AudioUnit device-consumed position mapped onto THIS wall epoch); before
    /// the anchor, for audio-absent sources, or with no attachment it stays the plain wall clock."
    /// Three values, never more than was proven: "wall" when no audio master is attached,
    /// "audio-unanchored" when the master is attached but no anchor has been accepted yet, and
    /// "audio" once at least one anchor is accepted. Asked of the clock at read time, so a
    /// teardown that detaches the master (`attachAudioMaster(nil)`) cannot leave a stale value;
    /// the anchor count comes from the sink's public counters (AudioPacingCounters,
    /// AudioPacing.swift:56, anchorsAccepted :58). Read-only; the host puts it on the run line.
    public var pacingClockKind: String {
        AudioLegPlan.clockKind(hasAudioMaster: clock?.hasAttachedAudioMaster == true,
                               anchorsAccepted: audio?.pacingCounters?.anchorsAccepted ?? 0).rawValue
    }
    /// TRK-1: the ONE owner of this session's audio-selection and chapter state
    /// (GorAVPlaybackCore/TrackChapterState). These facts used to live in four places - the selector
    /// here, the bound index in the track surface, the chapter only in the observation store, and the
    /// position only in the tracker - so what a host observed depended on which piece a transition
    /// happened to read. Every viewer move on a track or a chapter applies to this value.
    private var trackChapter = TrackChapterState()
    private var openedSourceDescriptor: SourceDescriptor?
    private var openedRootPin: String?
    private var audioSwitchCorrelation: UInt64 = 0
    // G4 (arch-195l, dispatch L6): mpv-style observation surface. Publish
    // points: open (duration/metadata/media-title/eof/idle/hwdec), pause
    // toggles, time-pos (through the existing gated publishTime), eof at
    // endOfStream. width/height/video-params/fps/frame-drop-count are NOT
    // wired yet - their data lives behind decoder/presenter counters that
    // need a Mac compile to verify; recorded in STATUS as the open seam.
    public let observations = ObservationStore()
    private var preparedShot: PreparedShot?
    private var preparedReceipt: PreparedShotCommitReceipt?
    private var preparedOperation = false
    private var preparedAdoption = PreparedAdoption()
    private var source: ShellFrameSource?
    /// P27 (arch-195g G3): newest retained decoded frame for
    /// screenshot/readback consumers. Session- and seek-fence-checked by
    /// the source; nil when no tap is wired (e.g. ungrounded timebase at
    /// open) or the newest frame is stale. Consumers must still treat
    /// TappedFrame.seekGeneration as the frame's admitted seek identity.
    public func latestTappedFrame() -> TappedFrame? { source?.latestTappedFrame() }
    /// P27: FIFO consume of retained decoded frames for analysis consumers
    /// (crop detection, live depth, brightness reads, depth preparation).
    /// Same session/fence checks as latestTappedFrame().
    public func consumeTappedFrame() -> TappedFrame? { source?.consumeTappedFrame() }
    private var pump: FramePump?
    private var presenter: MetalPresenter?
    /// M1a present line: the last time it was printed, on the presenter's own clock.
    private var presentHeartbeatLastEmit: Double?
    // P31-STEREO-LOOK session glue (lane: stereo/photon; RESERVED shared
    // caller files, Ops-confirmed): this session is the ONE place the
    // concrete decoder (B6 metadata drain), the source (frame path) and
    // the presenter (stage seam) meet. The qualified v7 transport is
    // owned here per live source; events apply only through the
    // identity/selection fence in installStereoGlue.
    private var stereoTransport: StereoStreamMetadataTransport?
    /// Typed host-state input seam, PULL MODEL (Ops nativefeed
    /// contract): the presenter pulls this provider synchronously on
    /// its own actor on EVERY admitted frame (nil included) before
    /// stage.frame, passing its own live PATH A sample of the actual
    /// attached view (StereoLookPullContext; nil = detached, geometry
    /// mismatch with the renderer's admitted geometry, or unresolved
    /// display - the provider must vend nil, an absent source never
    /// falls back). Assignment is ATOMIC: direct assignment is
    /// impossible (private(set)); install/remove below immediately
    /// propagate to the live presenter under a fresh registration,
    /// clearing cached state+submission NOW, never next frame. The
    /// ACTUAL stereo look/VR owner snapshot does not exist at this
    /// layer yet; until a real provider is installed AND yields a
    /// snapshot, the pull yields nil and NO host state is applied -
    /// never invented from dimensions or session defaults. The stage
    /// then stays installed-but-unsubmitted (presenter counts
    /// hostStateMissing): that is UNAVAILABLE, not integrated.
    /// Presentation epochs are never minted or derived here; stage-
    /// install epochs are owned by the stage adapter alone.
    public private(set) var stereoHostStateProvider: (@MainActor (StereoLookPullContext?) -> StereoLookHostInput?)?
    /// Monotone provider-registration fence handed to the presenter on
    /// every provider install/replacement (Ops nativefeed contract);
    /// session-owned, never derived from frame or stage state.
    private var stereoHostStateProviderRegistration: UInt64 = 0

    /// Current-source renderer refusal delivery. Synchronous on MainActor;
    /// no polling or Task hop can retarget an old event to a newer source.
    public var stereoProjectionRefusalHandler: ((StereoProjectionRefusalEvent) -> Void)?

    /// full182: forwards the presenter's deduped vrDistance geom-trace
    /// line to the app's installed sink. Same fencing as the refusal
    /// bridge; nil sink = nothing emitted.
    public var stereoDistanceTraceHandler: ((String) -> Void)?

    private func installStereoProjectionRefusalBridge(source: ShellFrameSource,
                                                       presenter: MetalPresenter) {
        presenter.stereoProjectionRefusalHandler = { [weak self, weak source, weak presenter] event in
            guard let self, let source, let presenter,
                  !self.tornDown, !self.fenced,
                  self.source === source, self.presenter === presenter,
                  presenter.isCurrentStereoProjectionRefusal(event),
                  event.hostStateRegistration == self.stereoHostStateProviderRegistration,
                  let custody = presenter.lastStereoHostInputCustody,
                  event.hostSession == custody.session,
                  event.hostSource == custody.source,
                  event.hostSourceGeneration == custody.sourceGeneration,
                  event.hostAcceptanceEpoch == custody.acceptanceEpoch else { return }
            self.stereoProjectionRefusalHandler?(event)
        }
        presenter.stereoDistanceTraceHandler = { [weak self, weak source, weak presenter] line in
            guard let self, let source, let presenter,
                  !self.tornDown, !self.fenced,
                  self.source === source, self.presenter === presenter
            else { return }
            self.stereoDistanceTraceHandler?(line)
        }
    }

    /// P31: install/replace the host-state provider ATOMICALLY (Ops
    /// nativefeed contract): the assignment and the presenter hand-off
    /// are one synchronous step, so a live presenter clears its cached
    /// state+submission at the moment of replacement, not next frame.
    public func installStereoHostStateProvider(_ provider: @escaping @MainActor (StereoLookPullContext?) -> StereoLookHostInput?) {
        stereoHostStateProvider = provider
        propagateStereoHostStateProvider()
    }
    /// P31: remove the provider atomically (same immediate-clear
    /// semantics as install).
    public func removeStereoHostStateProvider() {
        stereoHostStateProvider = nil
        propagateStereoHostStateProvider()
    }
    /// P31: hand the CURRENT provider to the live presenter under a
    /// FRESH monotone registration (the presenter's source/rebind
    /// fence). No-op while no live presenter exists.
    private func propagateStereoHostStateProvider() {
        guard let presenter else { return }
        stereoHostStateProviderRegistration &+= 1
        presenter.setStereoHostStateProvider(stereoHostStateProvider, registration: stereoHostStateProviderRegistration)
    }
    /// Glue outcome counters (applied/refused events, decoder-reported
    /// queue folds): diagnostics, never hidden.
    public private(set) var stereoGlueAppliedEvents: UInt64 = 0
    public private(set) var stereoGlueRefusedEvents: UInt64 = 0
    public private(set) var stereoGlueDroppedEvents: UInt64 = 0
    private var bridge: ShellSeekBridge?
    private var audioStopFlag: AtomicU64?
    private var audioBinding: AudioSourceBinding?
    private var audioCorrelation: UInt64?
    private var audioTask: Task<EmbeddedProducerOutcome, Never>?
    private var pumpTask: Task<PumpStats, Never>?
    /// Terminal counters of the last finished pump run; reset when a
    /// new run starts so a stale generation never leaks forward.
    private var terminalPumpStats: (shown: Int, dropped: Int, waits: Int)?
    /// native102: last teardown's leg timings + drain result, copied into
    /// the close report by close(). Set by tearDownInternal/cleanupLegs on
    /// EVERY teardown path (close, stop, pump-ended teardown).
    private var legTaskAwaitMs: Double?
    private var legPresenterDecoderCloseMs: Double?
    private var legAudioDrainMs: Double?
    private var legAudioStopMs: Double?
    private var lastDrainStartBytes: Int?
    private var lastDrainRemainingBytes: Int?
    private var lastDrainCancelled: Bool?
    private var terminalEndReason: PumpEndReason?
    private var tracker = PlayheadTracker()
    private var timeGate = TimePosGate(maxPerSecond: 4)
    private var volumeGate = VolumeChangeGate()
    /// ITEM 2 r2.3 (LEDGER M1): remembered level vs mute, ONE combined
    /// transaction, accepted-state exposure, seal on fence/teardown.
    /// Portable-tested in GorAVPlaybackCore (embedded-volume-tests); the
    /// session only supplies the EXISTING AudioUnitSink.setVolume closure.
    private var volumeState = EmbeddedVolumeState()
    private var durationSeconds: Double?
    private var timeTask: Task<Void, Never>?
    private var subtitleTask: Task<Void, Never>?
    private var subtitleSidecars: SubtitleSidecarSession?
    /// Embedded subtitle session side (stream registration, selection, counters).
    private var embeddedCueRouter: EmbeddedCueSession?
    /// GORAV-SUBTITLE-TYPOGRAPHY: session-only user scale for the cue
    /// presenter (same session-only rule as embedded delays).
    private var subtitleFontScale = SubtitleTypography.defaultScale
    private var subtitlePosition = 100.0
    private var subtitleLoadTask: Task<Void, Never>?

    // MARK: M1/M2 track surface (items 3+4)
    // The ONE inventory/selection view, fed ONLY by actual facts: the
    // bound decoder stream indices and the COMMITTED sidecar selection.
    // Published through the existing EmbeddedEvent channel, change-only;
    // ObservationStore's 17-case contract is intentionally untouched.
    // UNCOMPILED on Linux (Darwin target): reviewed source, qualification
    // owns the Mac compile.
    private var trackSurfaceIDs = TrackSurfaceIDs()
    /// Source identity the id map belongs to. A new identity resets the
    /// map exactly once (new container-index namespace = new ids, like
    /// mpv on a new file); a same-source inventory refresh keeps it.
    private var trackSurfaceSourceID: String?
    /// The sidecar selection ACCEPTED by SubtitleSidecarSession, never a
    /// requested-but-unaccepted path.
    private var committedSidecarPath: String?
    /// Last actually-read bound indices; reused only by sync republish
    /// paths that cannot re-await the descriptors.
    private var trackSurfaceVideoIndex: Int32?
    private var trackSurfaceAudioIndex: Int32?
    /// A mid-session video replacement composes a new video container
    /// with the original audio leg; the surface cannot honestly merge
    /// two container-index namespaces from one inventory, so it reads
    /// unavailable until the next full open.
    private var trackSurfaceNamespaceBroken = false
    /// Monotonic source revision for the publish fence: bumped at every
    /// sidecar replaceSource and every new-source commit, NEVER at seek
    /// (a normal seek must not invalidate a suspended publish). Path
    /// identity alone is not generation (ABA: A->B->A reuses the path).
    private var trackSurfaceSourceRevision: UInt64 = 0
    public private(set) var trackSurface: TrackSurfaceSnapshot?

    /// Rebuild + publish from CURRENT facts. Change-only: an unchanged
    /// snapshot publishes nothing; a nil publish means unavailable,
    /// never a fabricated empty list. Indices are the caller's just-read
    /// ACTUAL decoder values, never first-stream guesses.
    private func publishTrackSurface(videoStreamIndex: Int32?, audioStreamIndex: Int32?,
                                     inventory snapshotIn: ActiveMediaInventorySnapshot?) {
        guard !tornDown, !fenced else { return }
        trackSurfaceVideoIndex = videoStreamIndex
        trackSurfaceAudioIndex = audioStreamIndex
        _ = publishTrackObservation(.audio, index: audioStreamIndex, to: observations)
        guard !trackSurfaceNamespaceBroken,
              let snapshot = snapshotIn else {
            if TrackSurfaceEmission.shouldEmit(previous: trackSurface, next: nil) {
                trackSurface = nil; onEvent?(.trackSurfaceChanged(nil))
            }
            return
        }
        let inv = snapshot.inventory
        var tracks: [TrackSurfaceContainerTrack] = []
        tracks.reserveCapacity(inv.tracks.count)
        for t in inv.tracks {
            let kind: TrackSurfaceKind
            switch t.kind {
            case .video: kind = .video
            case .audio: kind = .audio
            case .subtitle: kind = .sub
            default: continue // data/other kinds stay out of the mpv-shaped list
            }
            if let mt = TrackSurfaceContainerTrack(index: t.index, kind: kind, codec: t.codec,
                                                   language: t.language, title: t.title,
                                                   isDefault: t.isDefault,
                                                   isAttachedPicture: t.isAttachedPicture) {
                tracks.append(mt)
            }
        }
        let sidecars = (subtitleSidecars?.candidates ?? []).compactMap {
            TrackSurfaceSidecar(path: $0.path, tag: $0.tag, format: $0.format)
        }
        // The still-image fact is KNOWN only when gorav's own
        // image-duration rule fired for this source; otherwise nil, so
        // current-tracks/video/image answers typed unavailable, never a
        // guessed false.
        let stillFact: Bool? =
            inv.effectiveDurationSeconds().provenance == .imageDurationRule ? true : nil
        let sourceID = openedPath ?? openedSourceDescriptor?.id
        if sourceID != trackSurfaceSourceID {
            trackSurfaceIDs = TrackSurfaceIDs()
            trackSurfaceSourceID = sourceID
        }
        switch TrackSurface.build(tracks: tracks, sidecars: sidecars,
                                  selection: TrackSurfaceSelection(
                                      videoStreamIndex: videoStreamIndex.map(Int.init),
                                      audioStreamIndex: audioStreamIndex.map(Int.init),
                                      subtitleSidecarPath: committedSidecarPath),
                                  ids: &trackSurfaceIDs,
                                  selectedVideoIsStillImage: stillFact) {
        case .success(let snap):
            if TrackSurfaceEmission.shouldEmit(previous: trackSurface, next: snap) {
                trackSurface = snap; onEvent?(.trackSurfaceChanged(snap))
            }
        case .failure:
            // Ambiguous inventory: unavailable, never a partial list.
            if TrackSurfaceEmission.shouldEmit(previous: trackSurface, next: nil) {
                trackSurface = nil; onEvent?(.trackSurfaceChanged(nil))
            }
        }
    }

    /// Capture the publish fence BEFORE an await; rebuild after and
    /// require equality (plus tornDown/fenced) before any publish. A
    /// same-object sidecar replaceSource moves sidecarSourcePath, so
    /// owner identity alone is not the fence; a seek moves NOTHING here
    /// (sourcePath survives seekBegan), so seeks never suppress.
    private func currentTrackSurfaceFence() -> TrackSurfaceFence? {
        guard let issued = session else { return nil }
        return TrackSurfaceFence(sourceEpoch: issued.epoch,
                                 decoderOwner: decoder.map(ObjectIdentifier.init),
                                 audioOwner: adec.map(ObjectIdentifier.init),
                                 sidecarOwner: subtitleSidecars.map(ObjectIdentifier.init),
                                 sidecarSourcePath: subtitleSidecars?.sourcePath,
                                 sidecarSourceRevision: trackSurfaceSourceRevision)
    }

    /// Re-read the ACTUAL bound indices from the live legs, then publish.
    /// Async because the audio seek descriptor is async; the legs, source
    /// or sidecar namespace can move under that await (audio replacement,
    /// prepared adoption, close), so EVERYTHING is rechecked after it.
    /// Returns whether the funnel was CURRENT (fence held across the
    /// await); open relies on this so a stale close/reopen under the
    /// await never reaches the .opened event. False does NOT mean the
    /// surface failed - it means this publish was superseded.
    @discardableResult
    private func republishTrackSurfaceFromCurrentLegs() async -> Bool {
        guard !tornDown, !fenced, let issued = session,
              let fence = currentTrackSurfaceFence() else { return false }
        var videoIndex: Int32? = nil
        if let decoder, let binding = decoder.currentBinding(),
           let d = try? decoder.descriptor(for: binding.token) {
            videoIndex = d.videoStreamIndex
        }
        let audioOwner = adec
        let audioIndex = (await audioOwner?.seekDescriptor(session: issued))?.audioStreamIndex
        // AWAITED, not sync: this path runs on the main actor, and a sync query parks the main thread
        // behind the decoder's serial queue (an in-flight open can own that queue for the whole network
        // wait). The recheck below still runs after the await.
        let inventory = await audioOwner?.activeMediaInventoryAsync(session: issued, expected: nil)
        guard !tornDown, !fenced, fence.isCurrent(currentTrackSurfaceFence()) else { return false }
        publishTrackSurface(videoStreamIndex: videoIndex, audioStreamIndex: audioIndex, inventory: inventory)
        return true
    }

    /// Sync republish for callers that cannot await: reuses the last
    /// ACTUALLY READ indices (updated on every publish), still never a
    /// first-stream guess.
    private func republishTrackSurfaceStored() {
        // EXPOSURE, named: this path keeps the SYNC inventory query because removing the last main-thread
        // block here needs an async counterpart of every caller (setTextSubtitles, selectSubtitle,
        // resetSubtitles, replacePreparedVideo), which changes public signatures. Until that slice lands, a
        // subtitle control issued while an open owns the decoder queue still parks the main thread.
        var inventory: ActiveMediaInventorySnapshot? = nil
        if let issued = session { inventory = adec?.activeMediaInventory(session: issued, expected: nil) }
        publishTrackSurface(videoStreamIndex: trackSurfaceVideoIndex,
                            audioStreamIndex: trackSurfaceAudioIndex, inventory: inventory)
    }

    /// Close/failed-open: the surface goes unavailable. Emits once on
    /// change even during teardown (the host's last honest state);
    /// late queued callbacks never reach here - publishTrackSurface
    /// guards tornDown/fenced.
    private func clearTrackSurface() {
        // TRK-1: a closed or failed-open session measured nothing, and a new source must not inherit
        // the last film's chapter claim or selector.
        trackChapter.close()
        committedSidecarPath = nil
        trackSurfaceSourceID = nil
        trackSurfaceVideoIndex = nil
        trackSurfaceAudioIndex = nil
        trackSurfaceNamespaceBroken = false
        guard TrackSurfaceEmission.shouldEmit(previous: trackSurface, next: nil) else { return }
        trackSurface = nil
        onEvent?(.trackSurfaceChanged(nil))
    }

    /// Plaintext track input and sidecar selection share the source-bound owner.
    @discardableResult public func setTextSubtitles(_ controller: SubtitleController) -> Bool {
        let accepted = subtitleSidecars?.setController(controller) ?? false
        if accepted {
            // The displayed track is now caller-provided plaintext, not a
            // discovered sidecar: no sidecar selection to publish.
            committedSidecarPath = nil
            republishTrackSurfaceStored()
        }
        return accepted
    }
    public var subtitleCandidates: [SubtitleAutoLoad.Candidate] { subtitleSidecars?.candidates ?? [] }
/// Outcome of an embedded subtitle stream selection. Typed on both sides, so a
/// caller never mistakes a refusal for a selection.
public enum EmbeddedSubtitleSelection: Equatable, Sendable {
    case selected(index: Int, slot: SubtitleController.Slot)
    case refused(EmbeddedSubtitleRefusal)
}

/// Reasons an embedded subtitle selection was not applied.
public enum EmbeddedSubtitleRefusal: Equatable, Sendable {
    /// No subtitle owner is open on this session.
    case closed
    /// The open container has no registered text subtitle stream.
    case noEmbeddedSubtitles
    /// The container index is not a registered subtitle stream.
    case unknownTrack(Int)
}

    public func selectSubtitle(path: String, slot: SubtitleController.Slot) async -> SubtitleSidecarSelection {
        guard let sidecars = subtitleSidecars else { return .refused(.closed) }
        let fence = currentTrackSurfaceFence()
        let outcome = await sidecars.select(path: path, slot: slot)
        // Record the ACCEPTED selection when the sidecar owner and source
        // are still current (same-object replaceSource moves
        // sidecarSourcePath, adoption the epoch). Unrelated leg changes
        // (audio swap) never discard it; the leg read below is fenced
        // separately. A refused request changes nothing.
        var acceptedPath: String?
        var acceptedSlot: SubtitleController.Slot?
        if case .selected(let path, let slot) = outcome { acceptedPath = path; acceptedSlot = slot }
        if let selected = TrackSurfaceCommit.path(selectedPath: acceptedPath, slot: acceptedSlot, requiredSlot: .primary,
                                                  captured: fence, now: currentTrackSurfaceFence(),
                                                  tornDown: tornDown, fenced: fenced) {
            committedSidecarPath = selected
            await republishTrackSurfaceFromCurrentLegs()
        }
        return outcome
    }
    /// Select one embedded text subtitle stream of the open container and the slot
    /// its cues are emitted under. Typed outcome, never a silent claim: a session
    /// with no subtitle owner or no registered text stream refuses, and an index
    /// that is not a registered subtitle stream refuses with that index.
    /// On acceptance the surface stops claiming a sidecar selection and sid carries
    /// the selected container index.
    public func selectSubtitle(trackIndex: Int, slot: SubtitleController.Slot) -> EmbeddedSubtitleSelection {
        guard subtitleSidecars != nil, let router = embeddedCueRouter else { return .refused(.closed) }
        guard !router.registeredStreamIndices.isEmpty else { return .refused(.noEmbeddedSubtitles) }
        guard router.selectStream(index: trackIndex, slot: slot) else { return .refused(.unknownTrack(trackIndex)) }
        if committedSidecarPath != nil {
            committedSidecarPath = nil
            republishTrackSurfaceStored()
        }
        observations.publish(.sid, .string(String(trackIndex)))
        subtitleSidecars?.recordEmbeddedSelection(trackIndex: trackIndex, slot: slot)
        return .selected(index: trackIndex, slot: slot)
    }

    @discardableResult public func setSubtitleDelay(_ seconds: Double, slot: SubtitleController.Slot) -> SubtitleSidecarRefusal? {
        guard let sidecars = subtitleSidecars else { return .closed }
        return sidecars.setDelay(seconds, slot: slot)
    }
    /// Returns false when no subtitle owner is open, so a caller never announces a change that did not happen.
    @discardableResult public func setSubtitleVisible(_ visible: Bool, slot: SubtitleController.Slot) -> Bool {
        guard let sidecars = subtitleSidecars else { return false }
        sidecars.setVisible(visible, slot: slot); return true
    }
    /// Sidecar reset keeps the primary selection (removes secondary, zeroes
    /// delay, restores visibility) and invalidates pre-reset async loads.
    /// So committedSidecarPath stays; the surface republishes change-only.
    public func resetSubtitles() {
        guard let sidecars = subtitleSidecars else { return }
        sidecars.reset()
        republishTrackSurfaceStored()
    }
    /// GORAV-SUBTITLE-TYPOGRAPHY: apply the user subtitle scale on the real
    /// cue presenter. Typed refusal when torn down, fenced, or out of range;
    /// the accepted value is session-only and re-applied to a presenter
    /// created after the call. Position is separately bounded by the measured
    /// cue surface; tilt/animation are not added here.
    public func setSubtitleFontScale(_ scale: Double) -> EmbeddedRefusal? {
        guard !tornDown, !fenced else { return .illegalState("tornDownOrFenced") }
        guard let accepted = SubtitleTypography.adjustedScale(current: scale, delta: 0, reset: false), accepted == scale else {
            return .unsupportedCommand("subtitle font scale out of range")
        }
        subtitleFontScale = accepted
        presenter?.setSubtitleFontScale(accepted)
        return nil
    }
    @discardableResult public func setSubtitlePosition(_ percent:Double)->EmbeddedRefusal? {
        guard !tornDown,!fenced,let presenter else{return .unsupportedCommand("subtitle presenter not open")}
        guard presenter.setSubtitlePosition(percent) else{return .unsupportedCommand("subtitle position or measured layout unavailable")}
        subtitlePosition=percent
        return nil
    }
    /// SUBTITLE READBACK: what the host answers a property get with, for the
    /// properties mpv answered by name (sub-visibility, secondary-sub-visibility,
    /// sub-delay, sub-scale, sub-pos, sid, secondary-sid). Slots come from the
    /// live sidecar controller and its own selection record; a session with no
    /// subtitle owner reports the controller default (both slots visible, no
    /// delay, no source) rather than a selection it never made.
    public var subtitleControl: SubtitleControlReadback {
        guard let sidecars = subtitleSidecars else {
            return SubtitleControlReadback.unowned(fontScale: subtitleFontScale,
                                                   positionPercent: subtitlePosition)
        }
        return sidecars.controlReadback(fontScale: subtitleFontScale,
                                        positionPercent: subtitlePosition)
    }
    private func clearSubtitleGeneration() { subtitleSidecars?.seekBegan() }
    private func publishSubtitleCues() {
        guard !tornDown, !fenced, let session, let sidecars = subtitleSidecars,
              plane.state == .playing || plane.state == .paused,
              let filmTime = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds) else { return }
        sidecars.sample(session: session.epoch, generation: sidecars.generation, filmTime: filmTime)
    }
    private func replaceSubtitleSource(path: String) {
        subtitleLoadTask?.cancel()
        guard let sidecars = subtitleSidecars else { return }
        guard sidecars.replaceSource(path: path) == nil else { return }
        // ABA guard: bump the monotonic source revision BEFORE the fence
        // capture so an A->B->A path round-trip still stales suspended
        // publishers; captured synchronously after the bump.
        trackSurfaceSourceRevision &+= 1
        let fence = currentTrackSurfaceFence()
        subtitleLoadTask = Task { [weak self] in
            let outcome = await sidecars.loadExactPrimary()
            // Generation guard: a stale task (cancelled, superseded
            // sidecar session or namespace) publishes nothing.
            guard !Task.isCancelled, let self, !self.tornDown, !self.fenced,
                  fence?.isSourceCurrent(self.currentTrackSurfaceFence()) == true else { return }
            // Publish only the ACCEPTED selection, never the request.
            var acceptedPath: String?
            var acceptedSlot: SubtitleController.Slot?
            if case .selected(let path, let slot) = outcome { acceptedPath = path; acceptedSlot = slot }
            if let path = TrackSurfaceCommit.path(selectedPath: acceptedPath, slot: acceptedSlot, requiredSlot: .primary,
                                                  captured: fence, now: self.currentTrackSurfaceFence(),
                                                  tornDown: self.tornDown, fenced: self.fenced) {
                self.committedSidecarPath = path
                await self.republishTrackSurfaceFromCurrentLegs()
            }
            if case .refused(let refusal) = outcome, refusal != .staleCompletion {
                self.onEvent?(.failed("subtitleSidecar:\(refusal)"))
            }
        }
    }
    private func closeSubtitleDelivery() {
        subtitleTask?.cancel(); subtitleTask = nil
        subtitleLoadTask?.cancel(); subtitleLoadTask = nil
        subtitleSidecars?.close()
    }
    private func startSubtitleObserver() {
        subtitleTask?.cancel()
        subtitleTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, !self.tornDown, !self.fenced else { return }
                self.publishSubtitleCues()
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }
    private func trackerClockNow() -> Double { clock?.nowSeconds() ?? .nan }
    private var firstFrameTask: Task<Void, Never>?
    private var seekCounter: UInt64 = 0
    /// SEEK READBACK: the last committed target and its count, fed at the same
    /// two commit sites that emit .seekCommitted. A host reads this instead of
    /// polling a position property to guess whether its seek landed.
    private var seekControlState = SeekControlReadback.empty
    private var diagnosticSequence: UInt64 = 0
    private var seekTrace: [String] = []
    /// native111: backing ring for traceControl. 483bb683d added the
    /// snapshot field, the emitter and the readers but not this
    /// declaration (native compile 369/1364). Capped in traceControl.
    private var controlTrace: [String] = []
    private var landingBoxes: [AudioLandingBox] = []
    private func traceSeek(_ token: String) {
        diagnosticSequence += 1
        // native96 instrumentation (local overlay vs upstream 2112af0d):
        // stamp each token with the master clock so a parked-seek wait can
        // order seekVideoCommitted / frame0Presented / audioProducerRearmed
        // against the landing. Text only; no behavior change.
        seekTrace.append("seq=\(diagnosticSequence) t=\(String(format: "%.3f", trackerClockNow())) \(token)")
    }
    /// Takes the selection of the audio leg that just opened. The surface line and the log token
    /// come from one value, so the sentence and the trace cannot disagree: the plan decides whether
    /// a line is shown at all (a leg that is not live prints audioStatus instead), and the token
    /// carries the two indices and the decoder's note to the log only.
    /// Records why the audio leg is not live: the one line the host surfaces and the cause token
    /// to the trace. One call per observed cause, so no path can set a line without a cause, and a
    /// path that cannot name its cause passes `unknown` rather than borrowing a diagnosis.
    private func recordAudioUnavailable(_ cause: AudioUnavailableCause) {
        audioUnavailableCause = cause
        audioUnavailableStatus = cause.line
        traceSeek(cause.logToken)
    }

    // One stop path for both rejected bring-up and normal/partial teardown.
    // If no producer task was created, declare that absence before stopping.
    private func stopEmbeddedAudioOutput(_ audio: AudioUnitSink) {
        AudioLegPlan.stopOutput(producerWasCreated: audioTask != nil,
            witnessNoProducer: { audio.producerNotExpected(generation: audio.currentGeneration) },
            stop: { _ = audio.stop() })
    }

    private func startEmbeddedAudioOutput(_ audio: AudioUnitSink, clock: ShellClock) -> AudioUnavailableCause? {
        AudioLegPlan.startOutput(
            attachPacing: { audio.attachPacing(hostClock: { clock.rawWallSeconds() }) },
            start: { try audio.start() },
            inventoryAvailable: {
                if case .success = audio.outputDeviceInventory() { return true }
                return false
            },
            discardStarted: { stopEmbeddedAudioOutput(audio) })
    }

    private func adoptAudioSelection(_ selection: AudioSelection?) {
        audioLegSelection = selection
        if let token = selection?.logToken { traceSeek(token) }
    }

    private func traceControl(_ token: String) {
        diagnosticSequence += 1
        // native111 instrumentation (local overlay vs upstream 2112af0d):
        // same stamp discipline as traceSeek; capped so a spammed pause key
        // cannot grow the ring without bound. Text only; no behavior change.
        controlTrace.append("seq=\(diagnosticSequence) t=\(String(format: "%.3f", trackerClockNow())) \(token)")
        if controlTrace.count > 64 { controlTrace.removeFirst(controlTrace.count - 64) }
    }
    private var tornDown = false
    /// Synchronous admission fence (set by fence()); an in-flight open
    /// checks it after every await and fails instead of reporting
    /// success on a superseded session (XBPP P1-2).
    private var fenced = false

    /// Public, read-only, REAL state (review 00:54: no always-idle lie).
    public var lifecycleState: PlayerLifecycleState { plane.state }
    public var generation: UInt64 { plane.generation }

    public init(hostView: NSView, runID: String,
                sourcePreparer: SourcePreparer? = nil,
                dependencies: EmbeddedSessionDependencies = .production) {
        self.hostView = hostView
        self.runID = runID
        self.sourcePreparer = sourcePreparer
        self.dependencies = dependencies
    }

    /// Cheap availability probe for the L8 switch's isAvailable path:
    /// feature presence ONLY. Opens no decoder, no audio unit, no
    /// window, consumes no identity (review: instantiate/discard must
    /// not pay future cost; hasAvailableIdentity does not exist at the
    /// pin and was removed). Identity exhaustion, pacing attach and
    /// audio bring-up refuse typed inside open().
    /// ACTUAL check (XBPP integration; was a constant-true stub, never
    /// acceptable): the one hard runtime dependency of every session
    /// is a Metal device for the presenter (E1 MetalPresenter init
    /// throws without one). Probing it here makes the switch's refusal
    /// honest on a machine where the opt-in can never work; every
    /// other failure mode refuses typed at open time, not here.
    public static func probeAvailable() -> Bool {
        MTLCreateSystemDefaultDevice() != nil
    }

    // MARK: - E1 seam (Metal writer owns)

    /// The ONE call site that depends on the landed E1 embed variant:
    /// host-NSView embedding, presenter owns the layer lifecycle.
    /// Canonical choice per Main 00:53; exact label per landed E1.
    /// ShellFrameSource drives the adapter's own surface, not the seam's: nine of the fifteen members
    /// it calls (withFrameLease, drainStereoMetadataEvents, nativeSourceFrame, framePlaneCopyDerived,
    /// frameDigest and the four l3 notes) are declared by FFmpegSoftwareDecoder and not by
    /// EmbeddedSessionVideoDecoding. So the dependency's existential is narrowed HERE, at the one
    /// boundary that needs it, instead of widening the seam for every caller. A dependency that is not
    /// the adapter cannot drive a frame source, and says so by name.
    /// The audio twin of `concreteVideoDecoder`, for the same reason: the pumps use `nextEvent` and
    /// `nextBoundEvent`, which `EmbeddedSessionAudioDecoding` does not declare (of the three members they
    /// touch, only `seekDescriptor` is in the protocol). So the seam is not widened; the boundary narrows.
    private func concreteAudioDecoder(_ decoder: any EmbeddedSessionAudioDecoding) throws -> FFmpegSoftwareAudioDecoder {
        guard let concrete = decoder as? FFmpegSoftwareAudioDecoder else {
            throw EmbeddedRefusal.illegalState("audioDecoderNotConcrete")
        }
        return concrete
    }

    private func concreteVideoDecoder(_ decoder: any EmbeddedSessionVideoDecoding) throws -> FFmpegSoftwareDecoder {
        guard let concrete = decoder as? FFmpegSoftwareDecoder else {
            throw EmbeddedRefusal.illegalState("videoDecoderNotConcrete")
        }
        return concrete
    }

    private func makePresenter(commit: CancelCommit) throws -> MetalPresenter {
        // Landed E1 r2 signature (verified against e1r2-full-e0f7e7f4.patch):
        // @MainActor init(embedIn hostView: NSView, contract: .sdrDefault,
        // outputTransform: .identity, commit: CancelCommit? = nil) throws.
        // Never creates an NSWindow, never falls back to one; close() leaves
        // the host view hierarchy alone.
        try MetalPresenter(embedIn: hostView, commit: commit)
    }

    /// Synchronous admission fence (L8 rollback handshake): cancel the
    /// commit authority and set the audio stop flag NOW - no new frame
    /// or audio admission after return. The async drain continues in
    /// tearDown(); the callback alone is not the barrier, THIS is.
    /// MainActor-only, non-blocking, safe before/after open.
    public func fence() {
        fenced = true
        volumeState.seal()
        stereoProjectionRefusalHandler = nil
        presenter?.stereoProjectionRefusalHandler = nil
        stereoDistanceTraceHandler = nil
        presenter?.stereoDistanceTraceHandler = nil
        closeSubtitleDelivery()
        commit?.requestCancel()
        audioStopFlag?.store(1)
    }

    // MARK: - Open (mirrors runMuxedBody's proven sequence)

    // MARK: open-intent dispatch (items234 composite port; delegates to the
    // existing trunk open/admission/prepare paths only - the composite open
    // body is intentionally NOT carried).
    public func openIntentLocal(path: String) async throws {
        try await open(path: path)
    }

    public func openIntentRouted(input url: String, route: OpenURLRoute,
                                 selectedFilename: String?) async throws {
        guard !preparingSource else { throw EmbeddedRefusal.alreadyOpen }
        switch route {
        case .directRemote(let id, let seekable):
            try await openRemote(id: id, seekable: seekable)
        case .needsTransferResolver, .needsMegaResolver:
            try await openPreparedSource(url: url, selectedFilename: selectedFilename)
        case .needsWebTorrentBridge:
            throw EmbeddedRefusal.unsupportedSource("torrent/magnet: the wt_server bridge must produce an admitted http(s) URL first (R3)")
        case .refused(let reason):
            throw EmbeddedRefusal.unsupportedSource("open(url:) refused: \(reason.rawValue)")
        }
    }

    /// Exact trunk declaration, preserved: forwards with no launch state.
    public func open(path: String) async throws {
        try await open(path: path, launch: nil)
    }

    /// Launch-state overload (separate, non-defaulted).
    public func open(path: String, launch: LaunchAudioState?) async throws {
        presentHeartbeatLastEmit = nil
        audioUnavailableStatus = nil
        presenter?.markSourceTransition()
        guard !preparingSource else { throw EmbeddedRefusal.alreadyOpen }
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard plane.state == .idle, session == nil else { throw EmbeddedRefusal.alreadyOpen }
        guard FileManager.default.fileExists(atPath: path), !path.contains("://") else {
            // The form the session received, before anything else runs: a URL and a path that is
            // not there both land here, and until this line neither said which one it was.
            GorAVLogLines.defaultSink(GorAVLogLines.openRefusalLine(
                source: path.contains("://") ? "url" : "path",
                path: path, audioIndex: nil, at: "source-form",
                reason: "v0 admits local files only"))
            throw EmbeddedRefusal.unsupportedSource("v0 admits local files only")
        }
        applyOrReport(.beginLoad)

        // The steps of the open, one line each. A run that stopped between "session up" and the
        // source open used to leave its last line at the session and nothing else; each step now
        // names itself and its whole milliseconds since the open began, so the next run's last
        // line is the step it stopped in.
        let stepStart = Date()
        let step: (String) -> Void = { name in
            GorAVLogLines.defaultSink(GorAVLogLines.stepLine(name, ms: Date().timeIntervalSince(stepStart) * 1000))
        }
        step("entry")
        do {
            // S4 identity order: issued BEFORE audio.start; the audio leg
            // SHARES the one identity (no second mint).
            guard let issued = PlaybackIdentityAuthority.shared.issue() else {
                throw EmbeddedRefusal.identityExhausted
            }
            session = issued
            trackSurfaceSourceRevision &+= 1
            let clock = ShellClock()
            self.clock = clock
            // Audio-degraded playback (arch 2026-12-16): a missing output device, a refused
            // pacing attach, a throwing start or a refused launch level no longer closes the
            // video path. The session opens video-only, records the one-line reason in
            // audioUnavailableStatus, and every audio-only command keeps refusing typed. When
            // audio does come up, this block behaves exactly as before.
            step("audio-sink-create")
            if let audio = AudioUnitSink() {
                self.audio = audio
                audio.ledgerSession = issued.epoch
                if let cause = startEmbeddedAudioOutput(audio, clock: clock) {
                    recordAudioUnavailable(cause)
                    self.audio = nil
                } else {
                    // R6: re-apply the persisted user delay on the fresh pacing policy.
                    if audioDelaySeconds != 0 {
                        // F7: a refusal from the fresh policy is never silent - the
                        // cache rolls back to the accepted delay (0 on a fresh policy).
                        if let outcome = audio.pacingPolicy?.setDelay(seconds: audioDelaySeconds) {
                            switch outcome {
                            case .applied: break
                            case .refusedNonFinite, .refusedOutOfRange: audioDelaySeconds = 0
                            }
                        }
                    }
                    // LAUNCH-volume (gor --volume=Int(defaultVolume*100)): the
                    // launch initial state is a DISTINCT request carrying
                    // level+mute COMBINED, applied transactionally through
                    // volumeState BEFORE the audio producer and pump start -
                    // before the first audible frame (program order; the
                    // producer is the only sample source). A muted launch
                    // applies effective 0 while preserving the remembered level.
                    // A sink refusal is reported, never swallowed: audio drops to
                    // unavailable and the video path keeps going.
                    if let launch {
                        if case .applied = volumeState.set(level: launch.initialVolume, muted: launch.initialMuted, apply: { audio.setVolume($0) }) {
                            // applied: audio is live at the requested level
                        } else {
                            recordAudioUnavailable(.launchRefused)
                            stopEmbeddedAudioOutput(audio)
                            self.audio = nil
                        }
                    }
                    if self.audio != nil { clock.attachAudioMaster(audio.pacingClock) }
                }
            } else {
                // AudioUnitSink() cannot return nil today, so this branch is a type-system
                // remainder rather than an observed path. It says `unknown` on purpose: a path
                // that cannot name its cause must not borrow a diagnosis.
                recordAudioUnavailable(.unknown)
            }
            step("audio-leg-up")
            try throwIfSuperseded()
            let root = (path as NSString).deletingLastPathComponent
            let decoder = dependencies.makeVideo()
            let adec = dependencies.makeAudio()
            try await decoder.pinLocalRootsAsync([root])
            try await adec.pinLocalRootsAsync([root])
            step("decoder-created")
            do {
                            try await decoder.open(source: SourceDescriptor(id: path, kind: .local, seekable: true), session: issued)
            } catch {
                // BB4/M1a: a demux admission refusal is a value with its own name; record the engine line
                // before it propagates, the way the audio leg's admission refusal already is.
                if let refused = error as? FFmpegSoftwareDecoder.DemuxRefused {
                    GorAVLogLines.defaultSink(refused.refusal.engineLine)
                }
                throw error
            }
            step("demuxer-open")
            try throwIfSuperseded()
            let audioPreferred: Int32?
            if case let .index(i) = trackChapter.audioSelector { audioPreferred = Int32(i) } else { audioPreferred = nil }
            // BB5: opening the audio LEG is not the video path. An admission refusal is a
            // refusal and stays one - M1a's multi-audio file must keep refusing, and BB4 puts
            // that refusal on the surface. Every other audio-open failure (busy session, no
            // decoder for the admitted codec, allocation) degrades to video-only exactly like
            // the branches above, and self.adec stays unset so nothing downstream reads a
            // decoder that never opened.
            var audioLegOpen = false
            do {
                try await adec.open(source: SourceDescriptor(id: path, kind: .local, seekable: true), session: issued,
                                    format: .sinkContract, preferredAudioStreamIndex: audioPreferred)
                audioLegOpen = true
            } catch {
                if case FFmpegSoftwareAudioDecoder.AudioOpenError.refused(let rule, let detail) = error {
                    // The audio gate's own refusal, recorded before it propagates: the form
                    // received, the stream the open asked for, the rule that refused, and the
                    // decoder's reason with the counts and the codec it refused on.
                    GorAVLogLines.defaultSink(GorAVLogLines.openRefusalLine(
                        source: "local", path: path, audioIndex: audioPreferred,
                        at: "audio-admission", rule: rule, reason: detail))
                    throw error
                }
                // The decoder refused and this vocabulary has no cause for it yet: `unknown` says
                // so, and the token in the trace is the place the missing cause will be named.
                GorAVLogLines.defaultSink(GorAVLogLines.openRefusalLine(
                    source: "local", path: path, audioIndex: audioPreferred,
                    at: "audio-leg", reason: String(describing: error)))
                recordAudioUnavailable(.unknown)
                audioLegSelection = nil
            }
            if audioLegOpen { adoptAudioSelection(adec.audioSelection) }
            step("audio-leg-open")
            try throwIfSuperseded()
            openedSourceDescriptor = SourceDescriptor(id: path, kind: .local, seekable: true)
            openedRootPin = root
            self.decoder = decoder
            if audioLegOpen { self.adec = adec }
            durationSeconds = containerDurationSeconds(ticks: decoder.containerDurationTicks(session: issued))
            if let durationSeconds { onEvent?(.durationKnown(seconds: durationSeconds)) }
            await publishOpenObservations(titleFallback: (path as NSString).lastPathComponent, issued: issued)
            // One shared cancel/commit authority governs pump admissions
            // and the presenter upload fence (r3 S5).
            let commit = CancelCommit(sessionEpoch: issued.epoch)
            self.commit = commit
            let presenter = try makePresenter(commit: commit)   // E1 seam
            self.presenter = presenter
            presenter.bindSubtitleSession(issued.epoch)
            presenter.setSubtitleFontScale(subtitleFontScale)
            _ = presenter.setSubtitlePosition(subtitlePosition)
            subtitleSidecars = SubtitleSidecarSession(session: issued.epoch) { [weak presenter] batch in
                presenter?.consumeSubtitleCues(batch)
            }
            wireEmbeddedSubtitles(decoder: decoder, issued: issued)
            replaceSubtitleSource(path: path)
            // P27 (arch-195g G3): ground ptsSeconds in the REAL descriptor
            // streamTimebase (same rule as the prepared-replacement path
            // below), not the legacy hardcoded 12800 default. The tap is
            // wired ONLY when the timebase is grounded: with the legacy
            // default the source still plays, but nothing is tapped with
            // provisional timestamps (Delivery r3).
            let source: ShellFrameSource
            if let binding = decoder.currentBinding(),
               let descriptor = try? decoder.descriptor(for: binding.token),
               let tb = descriptor.streamTimebase, tb.value > 0 {
                source = ShellFrameSource(decoder: try concreteVideoDecoder(decoder), session: issued,
                                          timeBaseDen: Double(tb.timescale) / Double(tb.value))
                // P27: one session-owned retained-CVPixelBuffer tap per
                // playback session, created through the owner API and held
                // for the session's lifetime (closed by ShellFrameSource's
                // deinit).
                source.frameTap = FrameTap.makeForSession(session: issued.epoch)
            } else {
                source = ShellFrameSource(decoder: try concreteVideoDecoder(decoder), session: issued)
            }
            source.shouldStop = { @MainActor [weak self] in
                guard let self else { return true }
                return self.commit?.isCancelled ?? true
            }
            self.source = source
            let pump = FramePump(source: source, sink: presenter, clock: clock,
                                 ledger: nil, ledgerSession: issued.epoch, ledgerGeneration: 1,
                                 commit: commit,
                                 closeRequested: nil) { seconds in
                do { try await Task.sleep(nanoseconds: UInt64(seconds * 1e9)); return true }
                catch { return false }
            }
            self.pump = pump
            installStereoGlue(source: source, presenter: presenter)
            // Bound pulls FROM THE BEGINNING - a legacy pull would claim
            // legacy mode and refuse every later seek (peer 73d2ea6c).
            guard let flag = AtomicU64(0) else { throw EmbeddedRefusal.stopFlagRefused }
            audioStopFlag = flag
            let landingBox = AudioLandingBox()
            landingBoxes.append(landingBox)
            if audioLegOpen, let d = await adec.seekDescriptor(session: issued), d.seekable, d.referenceOrigin != nil {
                audioBinding = d.binding
            } // else: binding stays nil; seek refuses typed (descriptor-unavailable)
            let bridge = ShellSeekBridge()
            guard bridge.attach(to: decoder) else { throw EmbeddedRefusal.bridgeRefused }
            source.seekBridge = bridge
            self.bridge = bridge
            startAudioProducer(landingBox: landingBox)
            try throwIfSuperseded()
            applyOrReport(.loadReady)
            applyOrReport(.play)
            startPump()
            startFirstFrameWatch()
            startTimeObserver()
            startSubtitleObserver()
            openedPath = path
            // M1/M2 items 3+4: publish the track surface from the JUST
            // OPENED legs' actual bound indices (decoder descriptor and
            // audio seek descriptor), before the opened event.
            // Fenced: a stale close/reopen under the audio-descriptor
            // await means the NEW session owns the legs now - exit
            // WITHOUT cleanupLegs, plane transition or .failed (that
            // catch would destroy the new legs); a plain return sends
            // no late .opened. openedPath was
            // assigned strictly before the close that superseded us, so
            // the newer open's own assignment stands.
            guard await republishTrackSurfaceFromCurrentLegs() else { return }
            GorAVLogLines.defaultSink(GorAVLogLines.openLine(path: openedPath))
            onEvent?(.opened)
            if audioBinding == nil, audio != nil {
                // Honest degradation, NOT a success stub: audio plays
                // unbound (runPaced, trunk fallback); seek refuses typed.
                onEvent?(.audioUnbound)
            }
        } catch {
            // Structured cleanup of the partial open, then typed failure.
            await cleanupLegs()
            _ = plane.apply(.loadFailed)
            onEvent?(.failed(typedToken(error)))
            throw error
        }
    }

    // MARK: - R6 (arch-195l, dispatch L6): audio track selection + audio delay
    // UNCOMPILED on Linux (Darwin target; no Mac here): reviewed source, not
    // measured behavior. The policy, values and pacing offset ARE
    // Linux-tested (audio-delay-tests A1-A27).

    /// mpv audio-delay semantics: positive = audio later; REPLACES the value,
    /// never accumulates. Live through the pacing read-side offset (no audio
    /// re-anchor, no clock discontinuity beyond the requested shift) and
    /// persisted for later opens on this session object.
    public func setAudioDelay(seconds: Double) throws {
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard AudioDelay(seconds) != nil else {
            throw EmbeddedRefusal.unsupportedCommand("audioDelay out of range")
        }
        // F7: a pacing refusal is reported typed, never discarded. With the
        // AudioDelay guard above this is defensive; on a refusal nothing is
        // persisted and the session cache stays at the accepted value.
        if let pacing = audio?.pacingPolicy {
            switch pacing.setDelay(seconds: seconds) {
            case .applied:
                audioDelaySeconds = seconds
            case .refusedNonFinite:
                throw EmbeddedRefusal.unsupportedCommand("audioDelay refused by pacing (not finite)")
            case .refusedOutOfRange(let limit):
                throw EmbeddedRefusal.unsupportedCommand("audioDelay refused by pacing (limit \(limit)s)")
            }
        } else {
            // Before the first open (or without audio): persist for the next
            // open, which re-applies through the same typed path.
            audioDelaySeconds = seconds
        }
    }

    // BEGIN chapter-navigation API (real-source portable extraction boundary)
    /// Snapshot of the opened VIDEO context only. No URL reopen or second probe.
    /// Prepared-video handoffs have a different film timeline and remain refused.
    /// Source facts, not camera authorization. Prepared and original media keep
    /// distinct identities. The active decoder supplies selected uncropped facts.
    public func nativeStereoEntryEvidence(expected: ActiveMediaInventoryIdentity? = nil)
        -> NativeStereoEntryReceipt? {
        guard !tornDown, !fenced, !preparedOperation,
              let decoder, let issued=session, let original=openedPath,
              let evidence=decoder.nativeStereoEntryEvidence(session: issued, expected: expected)
        else { return nil }
        return NativeStereoEntryReceipt(originalMediaID: original,
            playbackMediaID: preparedShot?.video.id ?? original,
            prepared: preparedShot != nil, evidence: evidence)
    }

    /// Identity of the file object this session's decoder is reading, from the decoder's
    /// own open descriptor. nil for prepared-shot playback, a fenced or torn-down session,
    /// a non-local source, or when the open object changed in place after open.
    public func activeSourceOpenReceipt() -> SourceOpenReceipt? {
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              let decoder, let issued = session else { return nil }
        return decoder.activeSourceOpenReceipt(session: issued)
    }

    /// Off-main counterparts of the sync queries above. The sync forms stay for callers that cannot
    /// await (tests, the stored-index republish path); a @MainActor caller uses these, because a sync
    /// query parks the main thread behind the decoder's serial queue and an in-flight open can own that
    /// queue for the whole network wait. Every guard is rechecked AFTER the await, matching
    /// republishTrackSurfaceFromCurrentLegs: the session can be fenced, torn down or replaced under it.
    public func nativeStereoEntryEvidenceAsync(expected: ActiveMediaInventoryIdentity? = nil) async -> NativeStereoEntryReceipt? {
        guard !tornDown, !fenced, !preparedOperation,
              let decoder, let issued = session, let original = openedPath else { return nil }
        let fresh = await decoder.nativeStereoEntryEvidenceAsync(session: issued, expected: expected)
        guard !tornDown, !fenced, !preparedOperation, self.session == issued,
              let fresh else { return nil }
        return NativeStereoEntryReceipt(originalMediaID: original,
            playbackMediaID: preparedShot?.video.id ?? original,
            prepared: preparedShot != nil, evidence: fresh)
    }

    public func activeSourceOpenReceiptAsync() async -> SourceOpenReceipt? {
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              let decoder, let issued = session else { return nil }
        let fresh = await decoder.activeSourceOpenReceiptAsync(session: issued)
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              self.session == issued else { return nil }
        return fresh
    }

    public func chapterInventoryAsync() async throws -> ActiveMediaInventorySnapshot {
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              plane.seekAllowed, let decoder, let issued = session else {
            throw EmbeddedRefusal.seekUnavailable("chapter: session unavailable")
        }
        let fresh = await decoder.activeMediaInventoryAsync(session: issued, expected: nil)
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              self.session == issued, let fresh else {
            throw EmbeddedRefusal.seekUnavailable("chapter: inventory unavailable")
        }
        return fresh
    }

    public func nativeStereoEntryIsCurrentAsync(_ receipt: NativeStereoEntryReceipt) async -> Bool {
        await nativeStereoEntryEvidenceAsync(expected: receipt.evidence.identity) == receipt
    }

    public func nativeStereoEntryIsCurrent(_ receipt: NativeStereoEntryReceipt) -> Bool {
        nativeStereoEntryEvidence(expected: receipt.evidence.identity) == receipt
    }

    public func chapterInventory() throws -> ActiveMediaInventorySnapshot {
        guard !tornDown, !fenced, !preparedOperation, preparedShot == nil,
              plane.seekAllowed, let decoder, let issued = session else {
            throw EmbeddedRefusal.seekUnavailable("chapter: session unavailable")
        }
        guard let snapshot = decoder.activeMediaInventory(session: issued, expected: nil) else {
            throw EmbeddedRefusal.seekUnavailable("chapter: inventory unavailable")
        }
        return snapshot
    }

    /// Uses a caller's inventory receipt, never an unfenced chapter index.
    /// There is no suspension between identity validation and entering real seek.
    /// Return means video seek committed, not a new full A/V readiness claim.
    @discardableResult
    public func navigateChapter(_ direction: ChapterDirection,
                                expected: ActiveMediaInventoryIdentity) async throws -> Double {
        let inventory = try await chapterInventoryAsync()
        guard inventory.identity == expected, let issued = session, let openedDecoder = decoder else {
            throw EmbeddedRefusal.seekUnavailable("chapter: retired inventory")
        }
        let entries = inventory.inventory.chapters.map {
            ChapterNavigationEntry(index: $0.index, startSeconds: $0.startSeconds, endSeconds: $0.endSeconds)
        }
        // TRK-1: the step is the state machine's, because the position it needs is not always the
        // tracker's to give. A committed seek erases the tracker's anchor
        // (PlayheadTracker.seekCommitted(anchor: nil)) until the next first frame binds one, so a
        // second press of a double-press used to refuse with ChapterNavigationRefusal.unknownPosition
        // and "jump forward, come back" was a refusal rather than a return. The state machine steps
        // from the readback when there is one and from the position the last committed chapter seek
        // was proven to land on when there is not.
        trackChapter.setChapters(entries)
        let targetStart: Double
        switch trackChapter.stepChapter(direction,
                                        readback: tracker.read(clockNow: trackerClockNow(),
                                                               durationSeconds: durationSeconds)) {
        case .success(let start): targetStart = start
        case .failure(let refusal): throw EmbeddedRefusal.seekUnavailable("chapter: \(refusal.description)")
        }
        let before = seekCounter
        try await seek(toSeconds: targetStart)
        // Existing seek may return after a requires-close outcome. Do not turn
        // that, teardown, replacement or a superseding seek into chapter success.
        guard !tornDown, !fenced, session == issued, decoder === openedDecoder,
              seekCounter == before &+ 1, plane.state == .playing || plane.state == .paused else {
            throw EmbeddedRefusal.seekUnavailable("chapter: seek not committed or retired")
        }
        // The commit above is what makes the target a fact: from here the next step computes from it
        // even while the tracker has no anchor.
        trackChapter.chapterSeekCommitted(startSeconds: targetStart)
                // Publish where playback LANDED, not the chapter the seek asked for. A clamped or short
        // seek can land in a different chapter, and publishing the target would be a record that
        // claims a landing nothing verified. The tracker answers from a position and the engine
        // exposes no chapter property read, so even a bound readback is an estimate, not decoder
        // truth. And it is not always there: a committed seek leaves the tracker with no anchor
        // until the next first frame binds one, and a readback that has not arrived is "not
        // known", not "no chapter". chapterPublishDecision takes that optional and answers
        // publish or publish-nothing, so a missing readback leaves the last chapter standing
        // instead of clearing it.
        // The readback goes through the state machine, which takes it through the same
        // chapterPublishDecision, records the chapter it measured, and answers what to publish. The
        // publish site keeps the decision's bound name, which tools/check-chapter-publish-site.py
        // holds: a chapter reaches the store only from a landing, never from a target.
        let landedSeconds = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds)
        if case .publish(let landedChapter) = trackChapter.landed(atSeconds: landedSeconds) {
            _ = publishChapterObservation(index: landedChapter, to: observations)
        }
        return targetStart
    }
    // END chapter-navigation API

    /// Audio tracks of the opened container (container stream indices) and the stream currently playing.
    /// Read-only; nil when nothing is open or the inventory is unavailable.
    public func audioTrackInventory() async -> (tracks: [AudioTrackInfo], activeIndex: Int?)? {
        // The inventory query is a serial-queue hop. On this @MainActor path it is AWAITED, not called
        // synchronously: a sync query parks the main thread behind whatever owns that queue, and an open
        // can own it for the whole network wait. (The await this replaced suspended nothing because the
        // old callee was sync; this one really does.)
        guard !tornDown, !fenced, let adec, let issued = session,
              let snapshot = await adec.activeMediaInventoryAsync(session: issued, expected: nil) else { return nil }
        var tracks: [AudioTrackInfo] = []
        for t in snapshot.inventory.tracks where t.kind == .audio {
            if let info = AudioTrackInfo(index: max(0, t.index), language: t.language,
                                         title: t.title, isDefault: t.isDefault) { tracks.append(info) }
        }
        let active = await adec.seekDescriptor(session: issued).map { Int($0.audioStreamIndex) }
        return (tracks, active)
    }

    /// Live audio track switch. The selector is validated against the OPENED
    /// container's own inventory (typed refusal, never a silent fallback);
    /// the audio leg is reopened on the chosen stream, re-anchored at the
    /// current position through the existing seek machinery, and the old leg
    /// is closed after the new one is open. Known limit (recorded in
    /// STATUS): the producer restart means a brief audio gap at the switch;
    /// the video leg is untouched.
    public func setAudioTrack(_ selector: AudioTrackSelector) async throws {
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard let oldAdec = adec, let issued = session, let descriptor = openedSourceDescriptor else {
            throw EmbeddedRefusal.notOpen
        }
        guard let audio, let flag = audioStopFlag else {
            throw EmbeddedRefusal.illegalState("audioTrack: audio sink unavailable")
        }
        guard let snapshot = await oldAdec.activeMediaInventoryAsync(session: issued, expected: nil) else {
            throw EmbeddedRefusal.unsupportedCommand("audioTrack: inventory unavailable")
        }
        // Snapshot tracks carry container indices (track.index); clamp
        // unlabelled entries at index 0 so a pathological container cannot
        // make the requested stream silently bind a different one.
        var audioTracks: [AudioTrackInfo] = []
        audioTracks.reserveCapacity(snapshot.inventory.tracks.count)
        for t in snapshot.inventory.tracks where t.kind == .audio {
            // AudioTrackInfo.init is failable (index < 0 only). The clamp
            // makes nil unreachable, but skip defensively: never append an
            // optional. R6 repair (195n): the direct append of the failable
            // init result failed Darwin typecheck.
            if let info = AudioTrackInfo(index: max(0, t.index), language: t.language,
                                         title: t.title, isDefault: t.isDefault) {
                audioTracks.append(info)
            }
        }
        // TRK-1: the session's one track/chapter state resolves the selection and decides whether
        // this is a re-bind at all; the live descriptor read below stays the authority on what the
        // leg is actually playing. Nothing is recorded here - a request is not a fact, and a switch
        // that fails below must leave the state naming the stream that is still playing.
        trackChapter.audioInventory(audioTracks)
        let choice: AudioTrackInfo
        switch trackChapter.selectAudio(selector) {
        case .success(let plan):
            guard let resolved = audioTracks.first(where: { $0.index == plan.index }) else {
                throw EmbeddedRefusal.unsupportedCommand("audioTrack: resolved stream left the inventory")
            }
            choice = resolved
        case .failure(let refusal):
            throw EmbeddedRefusal.unsupportedCommand("audioTrack: \(refusal.description)")
        }
        if let d = await oldAdec.seekDescriptor(session: issued),
           d.audioStreamIndex == Int32(choice.index) {
            trackChapter.audioSwitchCommitted(selector, index: d.audioStreamIndex)
            await republishTrackSurfaceFromCurrentLegs()  // actual bound index
            return  // already on the requested stream
        }
        let position = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds)
        let fresh = dependencies.makeAudio()
        if let root = openedRootPin { try await fresh.pinLocalRootsAsync([root]) }
        try await fresh.open(source: descriptor, session: issued, format: .sinkContract,
                             preferredAudioStreamIndex: Int32(choice.index))
        adoptAudioSelection(fresh.audioSelection)
        // Re-anchor the fresh leg at the current position BEFORE the swap,
        // through the same native seek path a user seek takes. R6 repair
        // (195n: the result was silently discarded): an attempted seek that
        // fails REFUSES the switch typed and the old leg keeps playing;
        // a source with no seekable position switches unanchored from the
        // fresh leg's start.
        audioSwitchCorrelation &+= 1
        if let position, let d = await fresh.seekDescriptor(session: issued), d.seekable,
           let target = try? SeekTime(value: Int64((position * 1_000_000).rounded()),
                                          timescale: 1_000_000) {
            switch await fresh.seek(binding: d.binding, videoRelativeTarget: target,
                                    correlation: audioSwitchCorrelation) {
            case .nativeReady:
                break
            case .closeRequired(_, _, let nativeCode):
                await fresh.close(session: issued)
                throw EmbeddedRefusal.unsupportedCommand("audioTrack: re-anchor seek closeRequired(\(nativeCode))")
            case .refused(let r):
                await fresh.close(session: issued)
                throw EmbeddedRefusal.unsupportedCommand("audioTrack: re-anchor seek refused: \(r)")
            }
        }
        // Stop + JOIN the old producer and reset the ring through the same
        // quiescence protocol a user seek takes, in the same order
        // (join -> ring reset -> decoder close -> re-arm). R6 repair (195n:
        // the swap started the replacement without stopping/joining the old
        // producer or resetting queued old PCM, and closed the old decoder
        // under a still-running pump).
        let producerGeneration = audio.currentGeneration
        flag.store(1)
        _ = await audioTask?.value            // old producer quiesced: JOINED
        audio.markProducerJoined(generation: producerGeneration)
        guard let resetFence = audio.resetRingForSeek() else {
            // nil has two shapes (AudioUnitSink.resetRingForSeek): EARLY
            // nils (inactive lifecycle, missing unit, AudioOutputUnitStop
            // failure) mutate nothing; LATE nils (session stopping
            // mid-reset, AudioOutputUnitStart failure) return AFTER the
            // fence advanced and the ring was reset, with the unit left
            // stopped. Either way the old producer is joined and a clean
            // switch is impossible: close both legs and refuse typed.
            // Teardown owns the stopped unit on the late shape.
            flag.store(0)
            await oldAdec.close(session: issued)
            await fresh.close(session: issued)
            self.adec = nil
            audioBinding = nil
            throw EmbeddedRefusal.unsupportedCommand("audioTrack: ringResetRefused")
        }
        await oldAdec.close(session: issued)
        self.adec = fresh
        audioBinding = nil
        if let d = await fresh.seekDescriptor(session: issued), d.seekable, d.referenceOrigin != nil {
            audioBinding = d.binding
        }
        guard audio.resumeProducerAfterJoin(expectedSessionGeneration: producerGeneration,
                                            expectedFenceGeneration: resetFence) else {
            // Witness mismatch: the session is stopping or the fence moved
            // under us. No producer is running; close the fresh leg, leave
            // audio muted typed.
            flag.store(0)
            await fresh.close(session: issued)
            self.adec = nil
            audioBinding = nil
            throw EmbeddedRefusal.illegalState("audioTrack: producer re-arm refused")
        }
        flag.store(0)
        let landingBox = AudioLandingBox()
        landingBoxes.append(landingBox)
        startAudioProducer(landingBox: landingBox)
        // The switch committed: the state records the selector asked for and the index the fresh leg
        // actually bound, writes that record, and then the surface funnel publishes the leg's own
        // read - the live leg has the last word, and when the two agree the second publish is a
        // dedup skip.
        let boundIndex = await fresh.seekDescriptor(session: issued)?.audioStreamIndex
        trackChapter.audioSwitchCommitted(selector, index: boundIndex ?? Int32(choice.index))
        _ = trackChapter.write(into: observations)
        await republishTrackSurfaceFromCurrentLegs()
    }

    // MARK: - R3 (arch-195l, dispatch L6): open(url:) for transfer.it / mega / torrent
    // UNCOMPILED on Linux (this target is Darwin-only; no Mac here): reviewed
    // source mirroring open(path:)'s proven sequence, not measured behavior.
    // Classification lives in GorAVCore.OpenURLRouter (Linux-tested). Resolver
    // kinds refuse typed until their bridge/resolver produces an admitted
    // http(s) URL; direct remotes (transfer.it, generic http(s)) open here.

    public func open(url: String, selectedFilename: String? = nil) async throws {
        guard !preparingSource else { throw EmbeddedRefusal.alreadyOpen }
        do {
            try await OpenIntentDispatch.open(url, selectedFilename: selectedFilename, on: self)
        } catch let error as OpenIntentDispatchError {
            switch error {
            case .invalidInput(let reason):
                throw EmbeddedRefusal.unsupportedSource("openIntent:" + reason.rawValue)
            case .unsupportedLocalKind(let kind):
                throw EmbeddedRefusal.unsupportedSource("openIntentUnsupported:" + kind.rawValue)
            }
        }
    }

    /// Preparation is fenced before any local decoder opens. The cache lease
    /// survives until cleanupLegs has closed every decoder and audio handle.
    private func openPreparedSource(url: String, selectedFilename: String?) async throws {
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard plane.state == .idle, session == nil, !preparingSource else { throw EmbeddedRefusal.alreadyOpen }
        guard let sourcePreparer else { throw EmbeddedRefusal.unsupportedSource("sourcePreparerNotRegistered") }
        let cancellation = SourcePreparationCancellation()
        sourcePreparationCancellation = cancellation
        preparingSource = true
        defer { preparingSource = false; sourcePreparationCancellation = nil }
        let media: PreparedLocalMedia
        do {
            media = try await withTaskCancellationHandler(operation: {
                try await sourcePreparer(url, selectedFilename, cancellation)
            }, onCancel: { cancellation.cancel() })
        } catch {
            // Never forward an external exception or URL/key to the UI.
            throw EmbeddedRefusal.unsupportedSource("sourcePreparationRefused")
        }
        guard !tornDown, !fenced, !Task.isCancelled, plane.state == .idle, session == nil else {
            do { try media.release() } catch { onEvent?(.failed("sourceCacheCleanupFailed")) }
            throw EmbeddedRefusal.illegalState("preparedSourceStale")
        }
        preparedMedia = media
        preparingSource = false
        do { try await open(path: media.path) }
        catch {
            // open(path:) owns partial decoder cleanup before throwing.
            do { try media.release(); preparedMedia = nil } catch { onEvent?(.failed("sourceCacheCleanupFailed")) }
            throw error
        }
    }

    /// Remote twin of open(path:): same proven sequence, remote differences
    /// only - no filesystem existence guard, no local root pins, no local
    /// subtitle sidecars, descriptor kind .remote.
    private func openRemote(id: String, seekable: Bool) async throws {
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard plane.state == .idle, session == nil else { throw EmbeddedRefusal.alreadyOpen }
        applyOrReport(.beginLoad)
        do {
            guard let issued = PlaybackIdentityAuthority.shared.issue() else {
                throw EmbeddedRefusal.identityExhausted
            }
            session = issued
            trackSurfaceSourceRevision &+= 1
            let clock = ShellClock()
            self.clock = clock
            // Audio-degraded playback: the same rule on the remote open path.
            if let audio = AudioUnitSink() {
                self.audio = audio
                audio.ledgerSession = issued.epoch
                if let cause = startEmbeddedAudioOutput(audio, clock: clock) {
                    recordAudioUnavailable(cause)
                    self.audio = nil
                } else {
                    // R6: re-apply the persisted user delay on the fresh pacing policy.
                    if audioDelaySeconds != 0 {
                        if let outcome = audio.pacingPolicy?.setDelay(seconds: audioDelaySeconds) {
                            switch outcome {
                            case .applied: break
                            case .refusedNonFinite, .refusedOutOfRange: audioDelaySeconds = 0
                            }
                        }
                    }
                    clock.attachAudioMaster(audio.pacingClock)
                }
            } else {
                recordAudioUnavailable(.unknown)
            }
            try throwIfSuperseded()
            let descriptor = SourceDescriptor(id: id, kind: .remote, seekable: seekable)
            let decoder = dependencies.makeVideo()
            let adec = dependencies.makeAudio()
            do {
                            try await decoder.open(source: descriptor, session: issued)
            } catch {
                // BB4/M1a: a demux admission refusal is a value with its own name; record the engine line
                // before it propagates, the way the audio leg's admission refusal already is.
                if let refused = error as? FFmpegSoftwareDecoder.DemuxRefused {
                    GorAVLogLines.defaultSink(refused.refusal.engineLine)
                }
                throw error
            }
            try throwIfSuperseded()
            let remoteAudioPreferred: Int32?
            if case let .index(i) = trackChapter.audioSelector { remoteAudioPreferred = Int32(i) } else { remoteAudioPreferred = nil }
            // BB5: same rule on the remote path - admission stays a refusal, every other
            // audio-open failure degrades to video-only and self.adec stays unset.
            var audioLegOpen = false
            do {
                try await adec.open(source: descriptor, session: issued,
                                    format: .sinkContract, preferredAudioStreamIndex: remoteAudioPreferred)
                audioLegOpen = true
            } catch {
                // `.refused` is thrown at exactly one site, the admission gate, and that is the
                // only sentence that starts "admission: ": this branch refuses the same set it
                // refused while it matched the sentence's prefix, and it now matches the rule.
                if case FFmpegSoftwareAudioDecoder.AudioOpenError.refused = error { throw error }
                // The decoder refused and this vocabulary has no cause for it yet: `unknown` says
                // so, and the token in the trace is the place the missing cause will be named.
                recordAudioUnavailable(.unknown)
                audioLegSelection = nil
            }
            if audioLegOpen { adoptAudioSelection(adec.audioSelection) }
            try throwIfSuperseded()
            openedSourceDescriptor = descriptor
            openedRootPin = nil
            self.decoder = decoder
            if audioLegOpen { self.adec = adec }
            durationSeconds = containerDurationSeconds(ticks: decoder.containerDurationTicks(session: issued))
            if let durationSeconds { onEvent?(.durationKnown(seconds: durationSeconds)) }
            await publishOpenObservations(titleFallback: (id as NSString).lastPathComponent, issued: issued)
            let commit = CancelCommit(sessionEpoch: issued.epoch)
            self.commit = commit
            let presenter = try makePresenter(commit: commit)
            self.presenter = presenter
            presenter.bindSubtitleSession(issued.epoch)
            presenter.setSubtitleFontScale(subtitleFontScale)
            _ = presenter.setSubtitlePosition(subtitlePosition)
            subtitleSidecars = SubtitleSidecarSession(session: issued.epoch) { [weak presenter] batch in
                presenter?.consumeSubtitleCues(batch)
            }
            wireEmbeddedSubtitles(decoder: decoder, issued: issued)
            // No replaceSubtitleSource: a remote source has no filesystem
            // sidecars. External subtitle add-on remains its own command.
            let source: ShellFrameSource
            if let binding = decoder.currentBinding(),
               let descriptor = try? decoder.descriptor(for: binding.token),
               let tb = descriptor.streamTimebase, tb.value > 0 {
                source = ShellFrameSource(decoder: try concreteVideoDecoder(decoder), session: issued,
                                          timeBaseDen: Double(tb.timescale) / Double(tb.value))
                source.frameTap = FrameTap.makeForSession(session: issued.epoch)
            } else {
                source = ShellFrameSource(decoder: try concreteVideoDecoder(decoder), session: issued)
            }
            source.shouldStop = { @MainActor [weak self] in
                guard let self else { return true }
                return self.commit?.isCancelled ?? true
            }
            self.source = source
            let pump = FramePump(source: source, sink: presenter, clock: clock,
                                 ledger: nil, ledgerSession: issued.epoch, ledgerGeneration: 1,
                                 commit: commit,
                                 closeRequested: nil) { seconds in
                do { try await Task.sleep(nanoseconds: UInt64(seconds * 1e9)); return true }
                catch { return false }
            }
            self.pump = pump
            installStereoGlue(source: source, presenter: presenter)
            guard let flag = AtomicU64(0) else { throw EmbeddedRefusal.stopFlagRefused }
            audioStopFlag = flag
            let landingBox = AudioLandingBox()
            landingBoxes.append(landingBox)
            if audioLegOpen, let d = await adec.seekDescriptor(session: issued), d.seekable, d.referenceOrigin != nil {
                audioBinding = d.binding
            }
            let bridge = ShellSeekBridge()
            guard bridge.attach(to: decoder) else { throw EmbeddedRefusal.bridgeRefused }
            source.seekBridge = bridge
            self.bridge = bridge
            startAudioProducer(landingBox: landingBox)
            try throwIfSuperseded()
            applyOrReport(.loadReady)
            applyOrReport(.play)
            startPump()
            startFirstFrameWatch()
            startTimeObserver()
            startSubtitleObserver()
            openedPath = id
            // M1/M2 items 3+4: remote source - actual bound indices, no
            // filesystem sidecars (committedSidecarPath stays nil).
            // Fenced: a stale close/reopen under the audio-descriptor
            // await means the NEW session owns the legs now - exit
            // WITHOUT cleanupLegs, plane transition or .failed (that
            // catch would destroy the new legs); a plain return sends
            // no late .opened. openedPath was
            // assigned strictly before the close that superseded us, so
            // the newer open's own assignment stands.
            guard await republishTrackSurfaceFromCurrentLegs() else { return }
            GorAVLogLines.defaultSink(GorAVLogLines.openLine(path: openedPath))
            onEvent?(.opened)
            if audioBinding == nil, audio != nil {
                onEvent?(.audioUnbound)
            }
        } catch {
            await cleanupLegs()
            _ = plane.apply(.loadFailed)
            onEvent?(.failed(typedToken(error)))
            throw error
        }
    }

    // MARK: - Pause / resume (pump owns the actual state; plane arbitrates)

    public func setPaused(_ paused: Bool) async throws {
        guard !preparedOperation else { throw EmbeddedRefusal.illegalState("prepared handoff pending") }
        guard let pump else { throw EmbeddedRefusal.notOpen }
        if paused {
            // native111: the idempotent exits are traced (native107's
            // zero-trace toggles); the return itself stays silent.
            guard plane.state == .playing else {
                traceControl("pauseIgnored state=\(plane.state.rawValue)")
                return
            }   // idempotent
            // native92 (J3 quiesce wiring, local overlay vs upstream 2112af0d;
            // ShellFrameSource macro pause precedent): quiesce the sink BEFORE
            // any state moves, so a typed refusal leaves the session fully
            // playing - pause is atomic, never a frozen picture over an
            // un-quiesced sink. The quiesce holds the ring residual (no
            // post-pause audible tail), counts intentional pause silence on
            // its own counter, and keeps underrun accounting from accruing
            // across the hold (native91 B1.silence-advances FAIL without it).
            // pauseAudio's typed false (not active / pacing unattached /
            // already quiesced) is still refused typed and degrades nothing.
            // A nil sink is NOT a refusal any more: a video-only session pauses
            // (measured 2026-12-23, M1 run 51435056639).
            // A video-only session still pauses. The quiesce is the audio leg's business, not the
            // pause's precondition: with no sink (no output device, audio leg degraded) there is
            // nothing to quiesce, and refusing here made pause impossible on such a machine
            // (measured 2026-12-23, M1 run 51435056639: D4.pause-witness FAIL, D4.anchor-witness
            // "no audio device"). With a sink present the atomic rule is unchanged.
            if let audio {
                guard audio.pauseAudio() else {
                    // native111: trace the refused quiesce BEFORE the typed
                    // throw (which half failed + sink/pacing witnesses), so a
                    // venue run never again has to infer a silent refusal.
                    traceControl("pauseAudioRefused state=\(plane.state.rawValue) sink=typedFalse sinkPaused=\(audio.audioPaused == true) pacingPauses=\(audio.pacingCounters?.pauseTransitions ?? 0) anchorRefusals=\(audio.pacingCounters?.anchorRefusals ?? 0)")
                    throw EmbeddedRefusal.illegalState("pauseAudioQuiesceRefused")
                }
            } else {
                traceControl("pauseAudioSkipped state=\(plane.state.rawValue) sink=nil")
            }
            applyOrReport(.pause)
            await pump.pause()
            tracker.pause(clockNow: trackerClockNow())
            observations.publish(.pause, .bool(true))
            publishTime()
            onEvent?(.paused)
        } else {
            guard plane.state == .paused else {
                traceControl("resumeIgnored state=\(plane.state.rawValue)")
                return
            }    // idempotent
            // Symmetric and atomic with the pause leg: un-quiesce (re-anchor
            // a NEW clock generation on the device-consumed counter frozen
            // over the pause, silence receipt folded) BEFORE the pump resumes
            // and PCM production restarts. A typed refusal leaves the session
            // fully paused rather than playing video over a quiesced sink.
            // Symmetric with the pause leg: with no sink there is nothing to un-quiesce, and the
            // session resumes rather than refusing.
            if let audio {
                guard audio.resumeAudio() else {
                    // native111: same refusal trace, symmetric with the pause leg.
                    traceControl("resumeAudioRefused state=\(plane.state.rawValue) sink=typedFalse sinkPaused=\(audio.audioPaused == true) pacingResumes=\(audio.pacingCounters?.resumeTransitions ?? 0) anchorRefusals=\(audio.pacingCounters?.anchorRefusals ?? 0)")
                    throw EmbeddedRefusal.illegalState("resumeAudioQuiesceRefused")
                }
            } else {
                traceControl("resumeAudioSkipped state=\(plane.state.rawValue) sink=nil")
            }
            applyOrReport(.resume)
            await pump.resume()
            tracker.resume(clockNow: trackerClockNow())
            observations.publish(.pause, .bool(false))
            onEvent?(.resumed)
        }
    }

    public func togglePause() async throws {
        traceControl("toggle state=\(plane.state.rawValue)")
        switch plane.state {
        case .playing: try await setPaused(true)
        case .paused: try await setPaused(false)
        default: throw EmbeddedRefusal.illegalState("togglePause from \(plane.state.rawValue)")
        }
    }

    // MARK: - Pause control at the host boundary

    /// Host pause command that never throws for a host command: mpv answered
    /// "cycle pause" and "set pause" from any state, and the host read the pause
    /// property back afterwards. The decision is made in front of setPaused
    /// (decidePauseControl), the pump's own typed pause facts come back with it,
    /// and an audio-quiesce refusal is returned as the answer rather than thrown
    /// where a host cannot read it.
    public func pauseControl(_ op: PauseControlOp) async -> PauseControlOutcome {
        guard let pump else { return .refused("notOpen") }
        let shuttingDown = plane.state == .closing || plane.state == .closed
        let intent = decidePauseControl(op: op, playing: plane.state == .playing,
                                        paused: plane.state == .paused,
                                        shuttingDown: shuttingDown)
        switch intent {
        case .ignored(let why):
            return .ignored(why, pauseControlFacts(from: await pump.pauseReading))
        case .pause:
            do { try await setPaused(true) } catch { return .refused(String(describing: error)) }
            return .paused(pauseControlFacts(from: await pump.pauseReading))
        case .resume:
            do { try await setPaused(false) } catch { return .refused(String(describing: error)) }
            return .resumed(pauseControlFacts(from: await pump.pauseReading))
        }
    }

    /// The pause facts alone, for a host that polls state without commanding it
    /// (the pause property read). nil when no pump is open: absence, never a
    /// fabricated "playing".
    public func pauseControlReading() async -> PauseControlFacts? {
        guard let pump else { return nil }
        return pauseControlFacts(from: await pump.pauseReading)
    }

    // MARK: - Volume (coordinator C3 trunk hook; typed refusal, never a no-op)

    /// Explicit candidate activation. Unsupported command routing remains separate.
    public func setPhotonProducerEnabled(_ enabled:Bool,sharp:Bool=true,grain:Bool=true)->Bool {
        guard !tornDown,!fenced,let presenter else{return false}
        return presenter.setPhotonProducerEnabled(enabled,sharp:sharp,grain:grain)
    }
    /// Freeze-time activation pin pass-through (fail-closed nil semantics live in the renderer).
    public func frozenPhotonActivationPin()->PhotonFrozenActivationPin? {
        guard !tornDown,!fenced else{return nil};return presenter?.frozenPhotonActivationPin()
    }
    /// E0 exact-legs freeze pass-through (nil when torn down / fenced / no presenter; fail-closed).
    public func frozenPhotonNextMintReservation()->PhotonExportNextMintReservation? {
        guard !tornDown,!fenced else{return nil};return presenter?.frozenPhotonNextMintReservation()
    }
    /// E1 export readback handle (nil when torn down / fenced / no presenter; fail-closed). Handed out on the MainActor, callable from the export worker.
    public func exportReadbackHandle()->PhotonExportReadbackHandle? {
        guard !tornDown,!fenced else{return nil};return presenter?.exportReadbackHandle()
    }
    /// Present-evidence session floor pass-through (nil when torn down / fenced / no presenter; fail-closed).
    public func exportSessionFloor()->PhotonPresentSessionFloor? {
        guard !tornDown,!fenced else{return nil};return presenter?.exportSessionFloor()
    }
    /// E0 preflight probe pass-through (typed unavailable when torn down / fenced / no presenter). Identity is required and owner-fenced by the host provider.
    public func exportPreflightProbe(identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
                                     runID: String, exportEpoch: Int64?,
                                     reservation: PhotonExportNextMintReservation) -> PhotonExportReadbackCore.ProbeOutcome {
        guard !tornDown,!fenced,let presenter else{return .unavailable(.sealed)}
        return presenter.exportPreflightProbe(identity: identity, contract: contract, runID: runID, exportEpoch: exportEpoch, reservation: reservation)
    }
    /// Candidate identity of the last UPLOADED (retained, not necessarily presented) frame; the host provider owner-fences it. nil = none.
    public func lastUploadedExportIdentity()->PhotonExportFrameIdentity? {
        guard !tornDown,!fenced else{return nil};return presenter?.lastUploadedExportIdentity()
    }
    public func completedPhotonTelemetry()->PhotonPresentedTelemetry? {
        guard !tornDown,!fenced else{return nil};return presenter?.completedPhotonTelemetry()
    }
    public func photonProducerFailure()->String? {presenter?.photonProducerFailure()}

    @discardableResult
    public func setSourceCrop(x:Double,y:Double,width:Double,height:Double)->SourceCropOutcome {
        guard !tornDown,!fenced else{return .refusedSealed}
        guard let presenter else{return .refusedNotOpen}
        guard let crop=SourceCrop(x:x,y:y,width:width,height:height) else{return .refusedInvalid}
        return presenter.setSourceCrop(crop)
    }

    // MARK: - Host transform (G3 live pan/zoom; reaches the renderer quad every frame, no shader compile)

    /// panX/panY are fractions of the drawable (+x right, +y up), log2Zoom is 0 at aspect-fit (see HostTransform).
    /// Typed outcome: .refusedInvalid for non-finite or out of range, .refusedNotOpen before open or after
    /// teardown, .refusedSealed when fenced or the renderer is sealed. Never clamps, never a silent no-op.
    @discardableResult
    public func setHostTransform(panX: Double, panY: Double, log2Zoom: Double) -> HostTransformOutcome {
        guard !tornDown, !fenced else { return .refusedSealed }
        guard let presenter else { return .refusedNotOpen }
        guard let t = HostTransform(panX: panX, panY: panY, log2Zoom: log2Zoom) else { return .refusedInvalid }
        return presenter.setHostTransform(t)
    }

    /// CAP-volume-mute: the remembered level lives in volumeState; the
    /// event contract is unchanged - .volumeChanged carries the
    /// REMEMBERED/requested level, deduped by the existing gate (a
    /// mute-only change moves no remembered level and emits nothing).
    /// Typed false before open, in terminal states, on invalid input, or
    /// on sink refusal - never a silent no-op. Mute does NOT go through
    /// this method as setVolume(0); use setAudioState.
    @discardableResult
    public func setVolume(_ value: Float) -> Bool {
        switch plane.state {
        case .ready, .playing, .paused, .seeking:
            guard case .applied(let s) = volumeState.setLevel(value, apply: { audio?.setVolume($0) == true }) else { return false }
            // mpv's volume property is a PERCENT: the observation surface
            // publishes mpv's vocabulary, so the sink level is converted here.
            observations.publish(.volume, .double(VolumeControlReading.percent(level: s.rememberedLevel)))
            if let changed = volumeGate.offer(s.rememberedLevel) { onEvent?(.volumeChanged(changed)) }
            return true
        default:
            return false
        }
    }

    /// PROP-mute + CAP-volume-mute: THE host transaction. The combined
    /// remembered level + mute flag is submitted in ONE call; the
    /// returned outcome carries the ACCEPTED state (never assumed).
    /// nil before open / in terminal states; .refusedInvalid /
    /// .refusedSink / .refusedSealed otherwise - on any refusal the
    /// session state is untouched and the caller rolls its own cache
    /// back to acceptedAudioState. NOT ao-mute: there is no
    /// output-device global mute implementation (typed unavailable,
    /// see EmbeddedVolumeState.setOutputDeviceGlobalMute).
    @discardableResult
    public func setAudioState(level: Float, muted: Bool) -> EmbeddedVolumeOutcome? {
        switch plane.state {
        case .ready, .playing, .paused, .seeking:
            let outcome = volumeState.set(level: level, muted: muted, apply: { audio?.setVolume($0) == true })
            if case .applied(let s) = outcome {
                // mpv's volume property is a PERCENT: the observation surface
                // publishes mpv's vocabulary, so the sink level is converted here.
                observations.publish(.volume, .double(VolumeControlReading.percent(level: s.rememberedLevel)))
                observations.publish(.mute, .bool(s.muted))
                if let changed = volumeGate.offer(s.rememberedLevel) { onEvent?(.volumeChanged(changed)) }
            }
            return outcome
        default:
            return nil
        }
    }

    /// The ACCEPTED audio state: mutated only on sink acceptance, never
    /// read back from the device. nil until the first accepted apply.
    public var acceptedAudioState: EmbeddedAudioState? { volumeState.acceptedState }
    /// VOLUME CONTROL at the host boundary: mpv's percent vocabulary ("set
    /// volume N", "add volume N", "cycle mute") over a sink that speaks a
    /// fraction and refuses out-of-range instead of clamping. The decision is
    /// made in decideVolumeControl (percent, clamp, mute rules) and applied as
    /// ONE sink transaction; the accepted state comes back, never an assumed one.
    public func volumeControl(_ op: VolumeControlOp) -> VolumeControlOutcome {
        guard let state = acceptedAudioState else { return .noAcceptedState }
        switch decideVolumeControl(op: op, reading: VolumeControlReading(state)) {
        case .refused(let why):
            return .refused(why)
        case .apply(let percent, let muted, _):
            guard let outcome = setAudioState(level: VolumeControlReading.fraction(percent),
                                              muted: muted) else { return .notOpen }
            if case .applied(let accepted) = outcome { return .applied(accepted) }
            return .refusedBySink(outcome)
        }
    }

    /// PLAYBACK RATE at the host boundary: mpv's "set speed N". The decision is
    /// the sync rule (decidePlaybackRate): unity is always accepted because it
    /// changes nothing; a non-unity rate is refused while an audio master is
    /// attached (the sink has no resampler, so picture would move against sound)
    /// An accepted rate goes to the playhead tracker, which carries it: the clock
    /// side is measured by rate-clock-tests. The audio leg still cannot follow, so
    /// a film with sound refuses a rate change by name until the sink slice lands.
    public func rateControl(_ raw: Double) -> RateDecision {
        let audioMasterAttached = clock?.hasAttachedAudioMaster == true
        let decision = decidePlaybackRate(raw, audioMasterPacesFilm: audioMasterAttached, clockCanScale: true)
        if case .apply(let rate) = decision {
            _ = tracker.setRate(rate.value, clockNow: trackerClockNow())
            _ = publishRateObservation(decision, to: observations)
        }
        return decision
    }

    // MARK: - Seek (LANDED M4 orchestration; producer stop+join enforced)

    /// relative user seek (skip back / forward). Resolves current + delta with SeekTargetResolver.resolve
    /// (clamp to [0, duration]; no duration clamps at 0 only), then goes through the unchanged absolute seek.
    /// Typed refusals instead of guessing: non-finite delta, unknown playhead.
    public func seek(bySeconds delta: Double) async throws {
        guard delta.isFinite else { throw EmbeddedRefusal.seekUnavailable("invalidTarget") }
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard let current = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds) else {
            throw EmbeddedRefusal.seekUnavailable("positionUnknown")
        }
        let target = GorAVCore.SeekTargetResolver.resolve(current: current, delta: delta, duration: durationSeconds)
        try await seek(toSeconds: target)
    }

    public func seek(toSeconds seconds: Double) async throws {
        guard !preparedOperation, preparedShot == nil else {
            throw EmbeddedRefusal.seekUnavailable("prepared shot owns video timeline")
        }
        guard !tornDown, !fenced else { throw EmbeddedRefusal.illegalState("tornDownOrFenced") }
        guard plane.seekAllowed else {
            throw EmbeddedRefusal.seekUnavailable("plane state \(plane.state.rawValue)")
        }
        guard let pump, commit != nil, let decoder, let adec, let audio,
              let issued = session, let bridge, let flag = audioStopFlag else {
            throw EmbeddedRefusal.notOpen
        }
        guard let binding = audioBinding else {
            // Legacy-stale honesty: post-seek audio would continue from its
            // own position; refuse typed instead of folding into an A/V claim.
            throw EmbeddedRefusal.seekUnavailable("descriptor-unavailable:audio-legacy-stale")
        }
        guard seconds >= 0, seconds.isFinite,
              let pos = try? SeekTime(value: Int64(seconds * 1000), timescale: 1000) else {
            throw EmbeddedRefusal.seekUnavailable("invalidTarget")
        }
        wasPausedAtSeek = plane.state == .paused
        traceSeek("seekBegin")
        clearSubtitleGeneration()
        applyOrReport(.beginSeek)
        // C10 machine begin (S1: one begin per user seek; seconds is already
        // absolute). The driver is constructed per seek with the product gate
        // comparison (.greaterThan, the F1 type default; .atLeast survives
        // only as the explicit RUN4 fixture value).
        seekLegWatch?.cancel()
        seekLegDriver = SeekLegDriver(
            performer: SessionSeekLegPerformer(
                trace: { [weak self] e in self?.traceSeek("seekLeg effect=\(e)") },
                fail: { [weak self] r in self?.onEvent?(.failed("seekLeg:\(r)")) }),
            parkedVideo: wasPausedAtSeek,
            gatePollComparison: .greaterThan)
        seekLegLastCounters = await seekLegCounters(pump: pump)
        seekLegBeginWall = ContinuousClock().now
        activeSeekTag = seekLegDriver?.seekBegan(seconds: seconds, cumulative: seekLegLastCounters).tag
        seekCounter &+= 1
        let correlation = seekCounter
        var videoOutcome: ShellSeekWiringOutcome = .noChange
        let landingBox = AudioLandingBox()
        landingBoxes.append(landingBox)
        let producerGeneration = audio.currentGeneration
        let audioOutcome: SeekAudioOutcome = await SeekOrchestration.coordinateSeekAudio(
            audioBinding: binding,
            audioCorrelation: audioCorrelation,
            videoSeek: { [weak self] in
                guard let self else { return false }
                let o = await shellPerformSeek(bridge: bridge, provider: decoder, pump: pump,
                                               position: pos, ledger: nil,
                                               ledgerSession: issued.epoch, ledgerGeneration: 1,
                                               seekLandingTarget: seconds)
                videoOutcome = o
                let legOutcome: SeekTagAdapter.VideoOutcome
                switch o {
                case .committedAndReset: legOutcome = .committedAndReset
                case .noChange: legOutcome = .noChange
                default: legOutcome = .other
                }
                self.seekLegLastCounters = await self.seekLegCounters(pump: pump)
                _ = self.seekLegDriver?.videoOutcome(legOutcome, capturedTag: self.activeSeekTag)
                guard case .committedAndReset = o else { return false }
                self.tracker.seekCommitted(anchor: nil, clockNow: self.trackerClockNow(), wasPaused: self.wasPausedAtSeek)
                self.firstFrameTask?.cancel()
                self.traceSeek("seekVideoCommitted")
                return true
            },
            frame0Gate: { [weak self] in
                guard let self else { return .cancelled }
                // No driver means the composition was wired without its
                // machine: ONE typed failure, traced; the gate never falls
                // back to a default window.
                guard let driver = self.seekLegDriver else {
                    self.traceSeek("seekFrame0Gate:noDriver")
                    self.onEvent?(.failed("seekFrame0Gate:noDriver"))
                    return .timeout
                }
                let wall = ContinuousClock()
                let start = wall.now
                // D2/D4: the wall bound is derived from the machine's gate
                // window through the driver (window + 2 poll intervals),
                // never a session literal. The machine classifies a genuine
                // RUN4 timeout on the first poll strictly past the window;
                // this bound only backstops a machine that never speaks.
                let gatePollInterval = Duration.milliseconds(Int(driver.gatePollIntervalSeconds * 1000))
                let gateWindow = driver.gateWindowSeconds
                let deadline = start.advanced(by: .milliseconds(Int(gateWindow * 1000)) + gatePollInterval + gatePollInterval)
                while wall.now < deadline {
                    if let anchor = await pump.currentPaceAnchor {
                        self.traceSeek("frame0Presented media=\(anchor.mediaSeconds)")
                        return .anchor(anchor)
                    }
                    let elapsed = Self.seekLegElapsed(from: start)
                    self.seekLegLastCounters = await self.seekLegCounters(pump: pump)
                    // cancelled comes ONLY from a real cancel (task cancel,
                    // or a user stop/close/teardown - tearDownInternal sets
                    // userStopRequested; it does not cancel this task). A
                    // pump-EOF tornDown is never a cancel: pumpDidFinish
                    // feeds pumpTeardown and the machine re-arms; the phase
                    // check below must see that first.
                    let cancelled = Task.isCancelled || userStopRequested
                    _ = self.seekLegDriver?.gatePoll(cumulative: self.seekLegLastCounters,
                                                     cancelled: cancelled, elapsedSeconds: elapsed,
                                                     capturedTag: self.activeSeekTag)
                    if let phase = self.seekLegDriver?.phase {
                        if case .rearmedLanding = phase { return .rearmNilAnchor }
                        if case .failed = phase {
                            // D3: the machine's failSeek effect already
                            // emitted the ONE failure event through the
                            // performer; the gate loop never adds a second.
                            return cancelled ? .cancelled : .timeout
                        }
                    }
                    if cancelled { return .cancelled }
                    try? await Task.sleep(nanoseconds: UInt64(driver.gatePollIntervalSeconds * 1_000_000_000))
                }
                // Backstop: one final poll lets the machine classify before
                // the verdict is reported; the phase still wins.
                self.seekLegLastCounters = await self.seekLegCounters(pump: pump)
                _ = self.seekLegDriver?.gatePoll(cumulative: self.seekLegLastCounters,
                                                 cancelled: false,
                                                 elapsedSeconds: Self.seekLegElapsed(from: start),
                                                 capturedTag: self.activeSeekTag)
                if let phase = self.seekLegDriver?.phase {
                    if case .rearmedLanding = phase { return .rearmNilAnchor }
                    if case .failed = phase { return .timeout }   // D3: performer's event, never a second one
                }
                // D2: the wall bound expired with the machine still gating -
                // the machine never spoke. ONE typed failure, traced; the
                // session never invents a timeout verdict of its own.
                self.traceSeek("seekFrame0Gate:machineSilent")
                self.onEvent?(.failed("seekFrame0Gate:machineSilent"))
                return .timeout
            },
            decoder: try concreteAudioDecoder(adec), session: issued, sink: audio,
            target: pos, targetSeconds: seconds, correlation: correlation,
            parkedVideo: wasPausedAtSeek,
            stopAndJoinProducer: { [weak self] in
                guard let self else { return }
                flag.store(1)
                _ = await self.audioTask?.value        // producer quiescence: JOINED
                audio.markProducerJoined(generation: producerGeneration)
            },
            resumeProducer: { [weak self] b, c, anchor, expectedFence in
                guard let self else { return false }
                guard audio.resumeProducerAfterJoin(
                    expectedSessionGeneration: producerGeneration,
                    expectedFenceGeneration: expectedFence) else {
                    _ = self.seekLegDriver?.event(.resumeRefused, capturedTag: self.activeSeekTag)
                    return false
                }
                self.audioBinding = b
                self.audioCorrelation = c
                flag.store(0)
                self.startAudioProducer(landingBox: landingBox, binding: b,
                                        correlation: c, sharedAnchor: anchor)
                self.traceSeek("audioProducerRearmed")
                self.startSeekLandingWatch(landingBox: landingBox)
                return true
            },
            closeAudio: { await adec.close(session: issued) },
            onAudioRingReset: { [weak self] in
                self?.traceSeek("audioRingReset")
                _ = self?.seekLegDriver?.event(.ringResetDone, capturedTag: self?.activeSeekTag)
            },
            onAudioSeekDone: { [weak self] outcome in
                let label: String
                switch outcome {
                case .nativeReady: label = "nativeReady"
                case .closeRequired: label = "closeRequired"
                case .refused: label = "refused"
                }
                self?.traceSeek("audioSeekDone outcome=\(label)")
                // closeRequired has no machine event; the session's close
                // path reports the failure.
                if case .nativeReady = outcome {
                    _ = self?.seekLegDriver?.event(.audioSeekReady, capturedTag: self?.activeSeekTag)
                } else if case .refused = outcome {
                    _ = self?.seekLegDriver?.event(.audioSeekRefused, capturedTag: self?.activeSeekTag)
                }
            })
        // Trunk failure discipline: anything but a clean commit or a
        // pre-mutation video refusal prohibits resume / closes legs.
        if audioOutcome == .ringResetRefusedMuted {
            _ = seekLegDriver?.event(.ringResetRefused, capturedTag: activeSeekTag)
        }
        if audioOutcome != .nativeReady && audioOutcome != .videoRefusedResumed {
            await pump.prohibitResumeAfterSeekFailure()
        }
        switch videoOutcome {
        case .committedAndReset:
            // Paused state survives the seek (review requirement): the pump
            // never clears `paused` in resetPresentation; re-assert guarded
            // so a drifted state can never silently unpause.
            if wasPausedAtSeek, await !pump.isPaused { await pump.pause() }
            _ = plane.apply(.seekCommitted)
            if wasPausedAtSeek { _ = plane.apply(.pause) }
            if audioOutcome == .nativeReady {
                traceSeek("seekCommitted")
                seekControlState.recordCommit(seconds: seconds, pausedAtSeek: wasPausedAtSeek)
                onEvent?(.seekCommitted(seconds: seconds))
                if let anchor = await pump.currentPaceAnchor?.mediaSeconds {
                    acceptFirstFrame(anchor: anchor, generation: tracker.generation)
                } else if wasPausedAtSeek {
                    // native95 (local overlay vs upstream 2112af0d): parked
                    // seek - the RULES.md:69 render-order gate is vacuous
                    // while paused (SeekComposition parkedVideo), so frame0
                    // presents only after resume. The contract there states
                    // "the resume path's first-frame watch delivers
                    // acceptFirstFrame there", but the open-path watch
                    // (:483/:751) was cancelled at seek commit and the resume
                    // leg never re-arms one, so .firstFrame would never fire
                    // for the post-seek generation. Re-arm for the generation
                    // the commit just bumped: the watch polls the pace anchor
                    // and acceptFirstFrame's generation guard plus
                    // tracker.firstFrame's one-per-generation keep emission
                    // single, so this cannot double-signal a non-parked seek.
                    startFirstFrameWatch()
                }
            } else {
                // Audio muted/closed typed; A/V claim is narrowed honestly.
                traceSeek("seekCommitted")
                seekControlState.recordCommit(seconds: seconds, pausedAtSeek: wasPausedAtSeek)
                onEvent?(.seekCommitted(seconds: seconds))
                onEvent?(.failed("audioSeek:\(audioOutcome.rawValue)"))
            }
        case .noChange:
            _ = plane.apply(.seekRefused)
            if wasPausedAtSeek { _ = plane.apply(.pause) }
            throw EmbeddedRefusal.seekUnavailable("refused:no mutation")
        case .committedButPumpRefused:
            _ = plane.apply(.seekRequiresClose)
            await closeLegsAfterSeekFailure(videoOnly: true)
            onEvent?(.failed("seekCommittedButPumpRefused"))
        case .requiresClose:
            _ = plane.apply(.seekRequiresClose)
            await closeLegsAfterSeekFailure(videoOnly: false)
            onEvent?(.failed("seekRequiresClose"))
        }
    }

    // MARK: - Stop / teardown (exactly-once; trunk cleanup order)

    public func stop() async { await tearDownInternal(reason: "userStop") }

    /// Exactly-once teardown, matching the L8 rollback contract
    /// (PlaybackBackendControlling.tearDownForRollback calls here).
    public func tearDown() async { await tearDownInternal(reason: "teardown") }

    /// native87 B-gate (B3): measured close with a full counter snapshot.
    /// Counters are captured at close-REQUEST time (the honest pre-drain
    /// state; the teardown drain may render further callbacks). Close from
    /// any state is legal (plane close is legal from every non-terminal
    /// state); a second close is a typed no-op report, never a hang.
    /// P31: install the stereo glue for a NEW live source+presenter
    /// pair (BOTH construction paths: local open and remote open). A
    /// FRESH transport per live source; the drain handler applies only
    /// while this exact source is the session's live selection; the
    /// presenter's stage is installed (idempotent) and host state is
    /// pushed ONLY when the typed provider actually yields a snapshot.
    private func installStereoGlue(source: ShellFrameSource, presenter: MetalPresenter) {
        let transport = StereoStreamMetadataTransport()
        stereoTransport = transport
        source.stereoEventsHandler = { [weak self, weak source] events, dropped in
            guard let self, let source else { return }
            // Identity + selection fence: a superseded or prepared-but-
            // unadopted source's events are refused whole.
            guard self.source === source else { return }
            self.stereoGlueDroppedEvents &+= dropped
            self.applyStereoMetadataEvents(events, to: transport)
        }
        installStereoProjectionRefusalBridge(source: source, presenter: presenter)
        presenter.installStereoStage()
        // Pull-model hand-off (Ops nativefeed contract): install the
        // CURRENT provider under a fresh registration. The presenter
        // immediately cleared any prior cached state+submission inside
        // the install, and pulls the provider synchronously on every
        // admitted frame (nil included). A nil provider installs as
        // UNAVAILABLE - a prior source's host state is never silently
        // reused under a new source's authority. Nothing is
        // synthesized as a default.
        propagateStereoHostStateProvider()
    }

    /// P31: provider-REPLACEMENT refresh (Ops nativefeed contract):
    /// the owner calls this after replacing its provider; the
    /// re-install under a fresh registration immediately clears cached
    /// state+submission, and the next admitted frame pulls the CURRENT
    /// provider (nil included). Per-frame freshness comes from the
    /// presenter's own pull, not from this call. No-op while no live
    /// presenter exists.
    public func refreshStereoHostState() {
        propagateStereoHostStateProvider()
    }

    /// P31: same-presenter source change (prepared adoption): re-point
    /// the glue at the adopted source and signal the source change to
    /// the presenter (invalidate + fresh stage epoch; the forward-PTS
    /// case no heuristic could see). The fresh transport starts unbound;
    /// the new decoder's open-commit track event rebinds it.
    /// Notified synchronously on the main actor when a source is
    /// ADOPTED (prepared-shot commit) with the adopted source's path,
    /// after the stereo glue rebind. The embedding host uses it to
    /// reset its native input authority: accepted lanes of the old
    /// source must not survive adoption (Ops v4 finding).
    public var onStereoSourceAdopted: (@MainActor (String) -> Void)?

    private func rebindStereoGlue(source: ShellFrameSource, presenter: MetalPresenter,
                                  adoptedPath: String) {
        presenter.stereoSourceChanged()
        // Provider installation below drops old geometry custody first,
        // then requests current geometry at the new authority epoch.
        installStereoGlue(source: source, presenter: presenter)
        onStereoSourceAdopted?(adoptedPath)
    }

    /// P31: apply drained events to the qualified v7 transport, in
    /// drain order, through its typed context-bound admission. Track
    /// metadata rebinds (full atomic replace); codec-SEI events apply
    /// per field (no current producer - the codec tier is suppressed
    /// pending genuine bitstream proof). Typed refusals are counted,
    /// never hidden.
    private func applyStereoMetadataEvents(_ events: [StereoMetadataEvent],
                                           to transport: StereoStreamMetadataTransport) {
        for event in events {
            do {
                switch event.payload {
                case .trackMetadata(let metadata):
                    try transport.rebindSource(to: event.context, track: metadata)
                case .codecSEI(let field, let observation):
                    try transport.applyCodecSEI(context: event.context, field: field,
                                                observation: observation)
                }
                stereoGlueAppliedEvents &+= 1
            } catch {
                stereoGlueRefusedEvents &+= 1
            }
        }
    }

    public func close() async -> EmbeddedCloseReport {
        var report = EmbeddedCloseReport()
        guard !tornDown else {
            report.reason = "alreadyClosed"
            report.cleanShutdown = plane.state == .closed
            return report
        }
        let pre = await snapshot()
        report.audioRingBytesAtRequest = audio?.available   // native102: pre-drain ring depth
        let t0 = ContinuousClock.now
        await tearDownInternal(reason: "close")
        let elapsed = ContinuousClock.now - t0
        report.reason = "close"
        // native102: surface the measured legs + drain result (the drain
        // tuple was previously discarded without observation).
        report.audioDrainStartBytes = lastDrainStartBytes
        report.audioDrainRemainingBytes = lastDrainRemainingBytes
        report.audioDrainCancelled = lastDrainCancelled
        report.taskAwaitMs = legTaskAwaitMs
        report.presenterDecoderCloseMs = legPresenterDecoderCloseMs
        report.audioDrainMs = legAudioDrainMs
        report.audioStopMs = legAudioStopMs
        report.closeMs = Double(elapsed.components.seconds) * 1000 + Double(elapsed.components.attoseconds) / 1e15
        report.presentedFrames = pre.presentedFrames
        report.audioCallbacks = pre.audioCallbacks
        report.audioIntentionalSilenceFrames = pre.audioIntentionalSilenceFrames
        report.audioNonSilenceFrames = pre.audioNonSilenceFrames
        report.eofReached = pre.eofReached
        report.cleanShutdown = plane.state == .closed
        return report
    }

    private func tearDownInternal(reason: String) async {
        userStopRequested = true
        guard !tornDown else { return }
        tornDown = true
        volumeState.seal()
        stereoProjectionRefusalHandler = nil
        presenter?.stereoProjectionRefusalHandler = nil
        sourcePreparationCancellation?.cancel()
        closeSubtitleDelivery()
        if plane.state != .closing { _ = plane.apply(.close) }
        firstFrameTask?.cancel()
        commit?.requestCancel()
        audioStopFlag?.store(1)
        let tTasks = ContinuousClock.now   // native102 leg timing
        _ = await audioTask?.value            // bounded: shouldStop observes the flag
        _ = await pumpTask?.value             // bounded: commit cancel + shouldStop
        legTaskAwaitMs = Self.ms(since: tTasks)
        await cleanupLegs()
        _ = plane.apply(.closed)
        onEvent?(.ended(reason: reason))
    }

    /// native102: ContinuousClock elapsed-ms helper for the leg timings.
    private static func ms(since t: ContinuousClock.Instant) -> Double {
        let e = ContinuousClock.now - t
        return Double(e.components.seconds) * 1000 + Double(e.components.attoseconds) / 1e15
    }

    /// The shared leg-cleanup sequence (trunk order): presenter quiescence
    //  BEFORE decoder/audio teardown; stop only what started, close what
    //  opened; audio unit always drained + stopped when it started.
    private func cleanupLegs() async {
        volumeState.resetAccepted()
        closeSubtitleDelivery()
        subtitleSidecars = nil
        clearTrackSurface()
        timeTask?.cancel(); timeTask = nil
        firstFrameTask?.cancel(); firstFrameTask = nil
        let tLegs = ContinuousClock.now   // native102 leg timing
        if let presenter {
            // E1a819 (Metal writer's landed shape, detach isolation
            // proof PENDING at XBPP - NOT independently verified here):
            // close() detaches the presenter-owned embedded view INSIDE
            // close, after renderer quiescence; window mode and the
            // host view hierarchy are unaffected. The factory serializes
            // teardown before any new open, so if close() performs as
            // described the view-stack concern (P1-2) is covered.
            _ = await presenter.close()
        }
        presenter = nil
        if let adec, let issued = session { await adec.close(session: issued) }
        adec = nil
        if let decoder, let issued = session { _ = await decoder.closeAndReport(session: issued) }
        decoder = nil
        legPresenterDecoderCloseMs = Self.ms(since: tLegs)
        if let audio {
            let tDrain = ContinuousClock.now   // native102 leg timing
            lastDrainStartBytes = audio.available
            // native102 (goreda T2): the drain result is OBSERVED, never
            // discarded. A close from the PAUSED state holds the ring
            // quiesced (AudioUnitSink renders bounded-zero silence without
            // consuming it), so remaining stays > 0 for the full bound.
            // native103 (product fix, embedded close path only): when the
            // pump's pause witness says PAUSED at teardown, the quiesced
            // ring can NEVER drain - drop the residual without the wait
            // (bound 0.0; the residual stays explicit in the native102
            // drain fields and stop() settles it as it does for any
            // undrained remainder today). A PLAYING close keeps the 5.0s
            // drain exactly as before. Precedent: ShellFrameSource's
            // paused/user-closed teardown drains with 0.0. The pause
            // witness is the pump's own isPaused (the session-level pause
            // state), read while the pump is still alive here; no pump
            // means no pause witness, so the legacy 5.0s drain stands.
            let pausedAtTeardown = await pump?.isPaused ?? false
            let drained = await audio.drainBounded(maxSeconds: pausedAtTeardown ? 0.0 : 5.0)
            lastDrainRemainingBytes = drained.remaining
            lastDrainCancelled = drained.cancelled
            legAudioDrainMs = Self.ms(since: tDrain)
            let tStop = ContinuousClock.now   // native102 leg timing
            stopEmbeddedAudioOutput(audio)
            legAudioStopMs = Self.ms(since: tStop)
            audio.drainRTTransitions(segment: .teardown)
        }
        audio = nil
        clock?.attachAudioMaster(nil)
        clock = nil
        preparedAdoption.clear()
        preparedShot = nil; preparedReceipt = nil; openedPath = nil
        pump = nil; source = nil; bridge = nil; commit = nil
        stereoTransport = nil   // P31: glue teardown with the source pair
        audioTask = nil; pumpTask = nil; audioBinding = nil; audioCorrelation = nil
        if let media = preparedMedia {
            do { try media.release(); preparedMedia = nil }
            catch { onEvent?(.failed("sourceCacheCleanupFailed")) }
        }
    }

    private func closeLegsAfterSeekFailure(videoOnly: Bool) async {
        if let decoder, let issued = session { _ = await decoder.closeAndReport(session: issued) }
        self.decoder = nil
        if !videoOnly { await cleanupLegs() }
    }

    // MARK: - Producers

    private func startPump() {
        guard let pump else { return }
        terminalPumpStats = nil
        terminalEndReason = nil
        pumpTask = Task { [weak self] in
            let stats = await pump.run()
            await self?.pumpDidFinish(stats)
            return stats
        }
    }

    private func startAudioProducer(landingBox: AudioLandingBox,
                                    binding: AudioSourceBinding? = nil,
                                    correlation: UInt64? = nil,
                                    sharedAnchor: MediaWallAnchor? = nil) {
        guard let adec, let audio, let issued = session, let flag = audioStopFlag,
              let pump, let clock, let commit else { return }
        let b = binding ?? audioBinding
        let c = correlation ?? audioCorrelation
        // @Sendable closures capture ONLY Sendable locals (no self) -
        // Swift 6 strict-concurrency safe by construction.
        let stopFlag: @Sendable () async -> Bool = { flag.load() != 0 || commit.isCancelled }
        let pauseFlag: @Sendable () async -> Bool = { await pump.isPaused }
        guard let audioAdapter = adec as? FFmpegSoftwareAudioDecoder else {
            onEvent?(.failed("audioDecoderNotConcrete"))
            return
        }
        if let b {
            audioTask = Task {
                let o = await BoundAudioPump.run(decoder: audioAdapter, session: issued, binding: b,
                    correlation: c, sink: audio, clock: clock, sharedAnchor: sharedAnchor,
                    ledger: nil, ledgerSession: issued.epoch, landing: landingBox,
                    shouldStop: stopFlag, shouldPause: pauseFlag)
                return EmbeddedProducerOutcome(pushed: o.pushed, terminal: Self.mapTerm(o.terminal))
            }
        } else {
            // No seek binding (descriptor unavailable): the trunk's proven
            // runPaced fallback keeps real audio playback; seek stays a
            // typed refusal and the host was told via .audioUnbound.
            audioTask = Task {
                let o = await ShellAudioPump.runPaced(decoder: audioAdapter, session: issued, sink: audio,
                    ledger: nil, ledgerSession: issued.epoch,
                    shouldStop: stopFlag, shouldPause: pauseFlag)
                return EmbeddedProducerOutcome(pushed: o.pushed, terminal: o.terminal)
            }
        }
    }

    private static func mapTerm(_ bt: BoundPumpTerminal) -> ShellAudioPump.Terminal {
        switch bt {
        case .endOfStream: return .endOfStream
        case .sourceEnded: return .sourceEnded
        case .cancelled: return .cancelled
        case .stoppedEarly: return .stoppedEarly
        case .failed(let c): return .failed(Int(c))
        }
    }

    /// Honest first-presentation signal: the pump sets its pace anchor at
    /// the FIRST frame decision of a presentation generation. A bounded
    /// watch emits .firstFrame once; timeout emits nothing (no fake).
    private func startFirstFrameWatch() {
        guard let pump else { return }
        firstFrameTask?.cancel()
        let watchGeneration = tracker.generation
        firstFrameTask = Task { [weak self] in
            for _ in 0..<600 {
                if Task.isCancelled { return }
                if let anchor = await pump.currentPaceAnchor?.mediaSeconds {
                    self?.acceptFirstFrame(anchor: anchor, generation: watchGeneration)
                    return
                }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }
    /// C10: cumulative pump counters for the seek-leg driver. The adapter
    /// turns them into per-seek deltas (T3). stalePulls reads the pump's live
    /// stale-fence count; no machine decision branches on it (diagnostic).
    private func seekLegCounters(pump: FramePump?) async -> SeekTagAdapter.Counters {
        var c = SeekTagAdapter.Counters()
        if let pump {
            c.shown = await pump.livePresentedCount
            c.submitted = await pump.liveSeekLandingSubmitMarks
            c.nilSubmitIDs = await pump.liveSeekLandingFencedAdmitNil
            c.refusalCount = await pump.liveSeekLandingFencedSinkFalse
            c.stalePulls = await pump.liveStalePullCount
        }
        return c
    }

    private static func seekLegElapsed(from start: ContinuousClock.Instant?) -> Double {
        guard let start else { return 0 }
        let c = (ContinuousClock().now - start).components
        return Double(c.seconds) + Double(c.attoseconds) / 1e18
    }

    /// C10: bounded landing watch after a producer re-arm. Feeds
    /// firstAudioLanding when the resumed producer's first PCM lands
    /// (AudioLandingBox has no callback) and landing-deadline ticks (L1)
    /// until the machine reaches a terminal phase or the 10s bound expires.
    private func startSeekLandingWatch(landingBox: AudioLandingBox) {
        seekLegWatch?.cancel()
        let wall = ContinuousClock()
        let start = wall.now
        let tag = activeSeekTag
        seekLegWatch = Task { [weak self] in
            var landingFed = false
            // NOT_RUN until a Mac/Codemagic run exercises this path. A
            // pump-EOF teardown (tornDown from pumpDidFinish) is exactly the
            // RUN5 shape this watch must survive: the producer re-armed
            // through it and the machine waits in rearmedLanding for the
            // first landing or the L1 deadline. The watch stops only on a
            // real stop (task cancel, user stop, session release), a
            // terminal phase, or the bound.
            while !Task.isCancelled {
                guard let self, let gateWindow = self.seekLegDriver?.gateWindowSeconds else { return }
                if self.userStopRequested { return }
                let elapsed = Self.seekLegElapsed(from: start)
                if !landingFed, landingBox.admissionWall != nil {
                    landingFed = true
                    _ = self.seekLegDriver?.event(.firstAudioLanding, capturedTag: tag)
                }
                // Tick BEFORE the bound, and let the bound run past the
                // window: the machine fails only on a tick strictly past the
                // landing window (L1/L2), so a tick with elapsed > 10 must
                // reach it. Terminal phases end the watch.
                _ = self.seekLegDriver?.tick(elapsedSeconds: elapsed, capturedTag: tag)
                if let phase = self.seekLegDriver?.phase {
                    switch phase {
                    case .idle, .landed, .failed, .muted: return
                    default: break
                    }
                }
                // D4: the watch bound derives from the machine's gate
                // window through the driver (window + 2 watch ticks of
                // 50 ms), not a literal.
                if elapsed > gateWindow + 0.1 { return }
                try? await Task.sleep(nanoseconds: 50_000_000)
            }
        }
    }

    private func acceptFirstFrame(anchor: Double, generation: Int) {
        guard !tornDown, !fenced,
              tracker.firstFrame(anchor: anchor, clockNow: trackerClockNow(), generation: generation) else { return }
        _ = seekLegDriver?.event(.firstPresentedFrame, capturedTag: activeSeekTag)
        publishTime(newGeneration: true)
        emitFirstFrame()
    }
    /// register the container's subtitle streams with an EmbeddedCueSession and tap the
    /// demux drop: each selected stream's packet decodes to .appeared
    /// events routed into the sidecar session's own emit path. Defaults flagged in EmbeddedCueSession:
    /// first registered stream selected, cue identity (trackContentID 0, parser cueIndex).
    /// The sink runs on the decode queue, so it carries only the packet and hops to the main
    /// actor, where the router and the sidecar session live; that keeps the cue order with the
    /// clock samples that clear a cue at its end time.
    private func wireEmbeddedSubtitles(decoder: any EmbeddedSessionVideoDecoding, issued: SessionID) {
        let router = EmbeddedCueSession()
        for st in decoder.embeddedSubtitleStreams(session: issued) {
            router.registerStream(index: st.index, avcodecName: st.codecName, header: st.extradata)
        }
        embeddedCueRouter = router
        decoder.subtitlePacketSink = { [weak self] stream, payload, pts, duration in
            Task { @MainActor in
                guard let self, let router = self.embeddedCueRouter else { return }
                let events = router.packet(streamIndex: stream, payload: payload, pts: pts, duration: duration)
                if !events.isEmpty { self.subtitleSidecars?.routeEmbedded(events) }
            }
        }
    }
    private func publishTime(newGeneration: Bool = false) {
        guard !tornDown, !fenced, plane.state == .playing || plane.state == .paused else { return }
        let now = trackerClockNow()
        if let value = timeGate.offer(tracker.read(clockNow: now, durationSeconds: durationSeconds), clockNow: now, newGeneration: newGeneration) {
            onEvent?(.timePos(seconds: value, generation: tracker.generation))
            observations.publish(.timePos, .double(value))
        }
    }

    /// G4: open-time property publication. hwdec-current is the constant
    /// "no" (software decode only); a future hwdec path must change this
    /// publish, not paper over it.
    private func publishOpenObservations(titleFallback: String, issued: SessionID) async {
        observations.publish(.eofReached, .bool(false))
        observations.publish(.idleActive, .bool(false))
        observations.publish(.hwdecCurrent, .string("no"))
        if let d = durationSeconds { observations.publish(.duration, .double(d)) }
        else { observations.publish(.duration, .none) }
        if let snap = await adec?.activeMediaInventoryAsync(session: issued, expected: nil) {
            let md = snap.inventory.metadata
            observations.publish(.metadata, .stringDict(md))
            observations.publish(.mediaTitle, .string(md["title"] ?? titleFallback))
        } else {
            observations.publish(.mediaTitle, .string(titleFallback))
        }
    }
    private func startTimeObserver() {
        timeTask?.cancel()
        timeTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, !self.tornDown, !self.fenced else { return }
                self.publishTime()
                self.emitPresentHeartbeatIfDue()
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
        }
    }

    /// The M1a present line. The samples are the presenter's own (one per accepted present),
    /// so nothing is sampled here; the period is checked before the presenter is asked, and the
    /// clock is CACurrentMediaTime(), the same one noteSubmit uses. Present-callback latency,
    /// not scanout.
    private func emitPresentHeartbeatIfDue() {
        let now = CACurrentMediaTime()
        guard PresentEmitGate.isDue(now: now, lastEmit: presentHeartbeatLastEmit) else { return }
        guard let line = presenter?.presentHeartbeatLine(now: now) else { return }
        presentHeartbeatLastEmit = now
        GorAVLogLines.defaultSink(line)
        // C2: the two cadence lines, once per session, when the 60 s window closes.
        // The sink is the same one the present line uses; the app routes it to the
        // per-player app.log, so the numbers land where a session log reads them.
        MetalPresenterTelemetry.emitCadenceIfDue(now: now, sink: GorAVLogLines.defaultSink)
    }

    private func emitFirstFrame() {
        guard plane.state == .playing || plane.state == .paused else { return }
        // One actual signal, one event: the facade maps .firstFrame onto its
        // firstVideoFrame + playing vocabulary (both sourced from the same
        // observed pace anchor, never fabricated).
        onEvent?(.firstFrame)
    }

    private func pumpDidFinish(_ stats: PumpStats) async {
        // Capture the real terminal counters on EVERY pump end,
        // including teardown-cancelled runs, before the tornDown
        // guard drops the event side (XA9 stats wiring).
        terminalPumpStats = (stats.shown, stats.dropped, stats.waits)
        terminalEndReason = stats.endReason
        // C10 (C3): the machine's tornDown comes from THIS signal, the real
        // pump teardown, never from a guessed gate nil.
        if seekLegDriver != nil, activeSeekTag != nil {
            seekLegLastCounters = await seekLegCounters(pump: pump)
            _ = seekLegDriver?.pumpTeardown(cumulative: seekLegLastCounters,
                                            elapsedSeconds: Self.seekLegElapsed(from: seekLegBeginWall))
        }
        guard !tornDown else { return }
        // Pump reached a terminal state on its own (EOS / cancel / failure).
        tornDown = true
        volumeState.seal()
        stereoProjectionRefusalHandler = nil
        presenter?.stereoProjectionRefusalHandler = nil
        closeSubtitleDelivery()
        clearTrackSurface()
        if plane.state != .closing { _ = plane.apply(.close) }
        await cleanupLegs()
        _ = plane.apply(.closed)
        switch stats.endReason {
        case .endOfStream:
            observations.publish(.eofReached, .bool(true))
            onEvent?(.ended(reason: "eof"))
        // source exhausted WITHOUT explicit EOS is NOT a clean EOS
        // (typed source states, S3): keep it distinguishable.
        case .sourceEnded: onEvent?(.ended(reason: "sourceEnded"))
        case .cancelled where stats.windowClosed: onEvent?(.ended(reason: "windowClosed"))
        case .cancelled: onEvent?(.ended(reason: "cancelled"))
        case .failed(let code): onEvent?(.failed("pump:\(code)"))
        default: onEvent?(.ended(reason: "unknown"))
        }
    }

    // MARK: - Snapshot (sourced-only fields)

    public func snapshot() async -> EmbeddedSnapshot {
        var s = EmbeddedSnapshot()
        s.seekTrace = seekTrace
        s.controlTrace = controlTrace
        s.audioFirstAdmissionWallSeconds = landingBoxes.compactMap { $0.admissionWall }
        s.audioLandingFirstSampleSeconds = landingBoxes.flatMap { box in
            box.admittedAll.map { Double($0.firstSample.value) / Double($0.firstSample.timescale) }
        }
        s.durationSeconds = durationSeconds
        s.effectiveVideo = presenter?.effectiveVideo()
        s.pacingClockKind = clock == nil ? nil : pacingClockKind
        if plane.state != .seeking { s.timePositionSeconds = tracker.read(clockNow: trackerClockNow(), durationSeconds: durationSeconds) }
        s.lifecycle = plane.state
        s.generation = plane.generation
        if let pump {
            s.isPaused = await pump.isPaused
            s.anchorMediaSeconds = await pump.currentPaceAnchor?.mediaSeconds
            s.presentedFrames = await pump.livePresentedCount
            s.seekLandingDrops = await pump.liveSeekLandingDrops
            s.seekLandingLastDropPTS = await pump.liveSeekLandingLastDropPTS
            s.seekLandingFencedShows = await pump.liveSeekLandingFencedShows
            s.seekLandingFencedAdmitNil = await pump.liveSeekLandingFencedAdmitNil
            s.seekLandingFencedSinkFalse = await pump.liveSeekLandingFencedSinkFalse
            s.seekLandingSubmitMarks = await pump.liveSeekLandingSubmitMarks
            s.seekLandingLastDecodedPTS = await pump.liveSeekLandingLastDecodedPTS
            s.seekLandingMaxDecodedPTS = await pump.liveSeekLandingMaxDecodedPTS
            s.seekPrerollSkipped = decoder?.seekPrerollSkipped
        } else if let t = terminalPumpStats {
            s.presentedFrames = t.shown
        }
        if let audio {
            s.audioCallbacks = audio.callbackCount
            s.audioIntentionalSilenceFrames = audio.pausedSilenceFrames
            s.audioNonSilenceFrames = audio.nonSilenceFrames
        }
        s.seekCommittedCount = seekCounter
        s.seekControl = seekControlState
        s.eofReached = terminalEndReason == .endOfStream
        s.pumpEndReason = terminalEndReason?.rawValue
        if let t = terminalPumpStats {
            s.shown = t.shown
            s.dropped = t.dropped
            s.waits = t.waits
        }
        return s
    }

    // MARK: - Helpers

    /// An in-flight open must never report success after a fence or
    /// teardown landed across one of its awaits (XBPP P1-2): the failed
    /// transition throws BEFORE any success completion.
    private func throwIfSuperseded() throws {
        if tornDown || fenced || (commit?.isCancelled ?? false) {
            throw EmbeddedRefusal.illegalState("openSuperseded")
        }
    }

    private func applyOrReport(_ control: PlayerControl) {
        // Plane refusals are programming errors at these call sites
        // (guards above pre-validate); record via the typed token path.
        if case .failure(let r) = plane.apply(control) {
            onEvent?(.failed("plane:\(r)"))
        }
    }

    private func typedToken(_ error: Error) -> String {
        if let e = error as? EmbeddedRefusal {
            switch e {
            case .unsupportedSource: return "unsupportedSource"
            case .unsupportedCommand: return "unsupportedCommand"
            case .seekUnavailable: return "seekUnavailable"
            case .identityExhausted: return "identityExhausted"
            case .pacingRefused: return "pacingRefused"
            case .audioRefused: return "audioRefused"
            case .stopFlagRefused: return "stopFlagRefused"
            case .bridgeRefused: return "bridgeRefused"
            case .alreadyOpen: return "alreadyOpen"
            case .notOpen: return "notOpen"
            case .illegalState: return "illegalState"
            }
        }
        // arch-196t r3 item 2: the exact typed reason rides the token so the
        // facade can render "gorav: <reason> -> mpv" without re-deriving it.
        return "openFailed(\(String(describing: error)))"
    }

    /// arch-196t r3: typed fallback reason for the in-window engine switch.
    /// The facade offers every file to gorav first; when open throws, it
    /// renders "gorav: <this string> -> mpv" on the HUD and opens the same
    /// file on mpv. Never a refusal dialog, never a silent fallback.
    public static func fallbackReason(for error: Error) -> String {
        // BB4/M1a: the HUD carries the rule, not the policy's sentence.
        if let refused = error as? FFmpegSoftwareDecoder.DemuxRefused { return refused.refusal.hudLine }
        if let e = error as? EmbeddedRefusal { return String(describing: e) }
        return String(describing: error)
    }
}

/// native87 B-gate close report: measured counters at close-request time
/// plus the measured close duration and the typed shutdown verdict.
public struct EmbeddedCloseReport: Sendable, Equatable {
    public var reason = ""
    public var closeMs = 0.0
    public var presentedFrames: Int?
    public var audioCallbacks: UInt64?
    public var audioIntentionalSilenceFrames: UInt64?
    public var audioNonSilenceFrames: UInt64?
    public var eofReached = false
    public var cleanShutdown = false
    /// native102 (observation only; no behavior/bound change; goreda T2 -
    /// native101 B3 close 5139.1ms ~= drainBounded maxSeconds 5.0): the
    /// teardown drain result and the close leg timings, measured at the
    /// real legs. nil when the leg never ran (e.g. no audio unit) -
    /// honest absence, never a fabricated zero.
    public var audioRingBytesAtRequest: Int?
    public var audioDrainStartBytes: Int?
    public var audioDrainRemainingBytes: Int?
    public var audioDrainCancelled: Bool?
    public var taskAwaitMs: Double?
    public var presenterDecoderCloseMs: Double?
    public var audioDrainMs: Double?
    public var audioStopMs: Double?
    public init() {}
}

/// Diagnostics from the actual decoder, output unit and shared clock, not receipt tokens.
public struct EmbeddedPreparedShotWitness: Equatable {
    public let epoch: UInt64
    public let audioBinding: AudioSourceBinding
    public let videoToken: SourceToken
    public let audioUnit: ObjectIdentifier
    public let clock: ObjectIdentifier
    public let sinkGeneration: UInt64
    public let audioStopCalls: Int
    public let consumedBytes: Int
}

// MARK: - Prepared shots on a live session

/// Adopts this session's live initial sources. It never opens or starts audio.
/// Separate initial audio files and initially idle preparation are refused.
extension GorAVEmbeddedSession: PreparedShotSessionBackend {
    public var preparedShotEpoch: UInt64? { session?.epoch }
    public func preparedShotFilmTime() async -> Double? { await pump?.currentFilmTime }
    public func preparedShotLiveWitness() -> EmbeddedPreparedShotWitness? {
        guard let session, let adec, let binding = adec.preparedShotBinding(session: session),
              let audio, let clock, let videoToken = decoder?.currentBinding()?.token else { return nil }
        return EmbeddedPreparedShotWitness(epoch: session.epoch, audioBinding: binding, videoToken: videoToken,
            audioUnit: ObjectIdentifier(audio), clock: ObjectIdentifier(clock),
            sinkGeneration: audio.currentGeneration, audioStopCalls: audio.stopCallCount,
            consumedBytes: audio.kitConsumedBytes)
    }

    public func prepare(_ shot: PreparedShot) async throws -> PreparedShotCommitReceipt {
        guard preparedShot == nil, !preparedOperation, !tornDown, !fenced,
              let issued = session, let decoder, let adec, let audio,
              let openedPath, let binding = audioBinding,
              let flag = audioStopFlag else {
            throw PreparedShotError.sourceNotPrepared("live bound session required")
        }
        guard shot.filmClockEpoch == issued.epoch else {
            throw PreparedShotError.staleEpoch(expected: issued.epoch, found: shot.filmClockEpoch)
        }
        guard shot.video.kind == .local, shot.video.id == openedPath,
              shot.video.startOffset.value == 0,
              let audioRef = shot.audio, audioRef.kind == .local,
              audioRef.id == openedPath, audioRef.startOffset.value == 0 else {
            throw PreparedShotError.admissionRefused("prepare adopts the live initial local video/audio at offset zero")
        }
        let validator = LivePreparedShotSourceValidator(video: shot.video, decoder: decoder,
            audio: audioRef, audioDecoder: adec, sink: audio, session: issued,
            binding: binding, stopFlag: flag)
        guard validator.canBind(shot.video), validator.canBind(audioRef),
              validator.audioSurvivesVideoReplace(audioRef) else {
            throw PreparedShotError.audioBindingLost(reason: "live source binding unavailable")
        }
        let receipt = PreparedShotCommitReceipt(shotID: shot.shotID, epoch: issued.epoch,
            audioBindingID: binding.source, audioBindingPreserved: true,
            committedAt: shot.video.startOffset, priorVideo: nil)
        preparedAdoption.adopt()
        preparedShot = shot
        preparedReceipt = receipt
        // M1/M2 items 3+4: adoption is the SAME source at offset zero;
        // the republish is a change-only no-op unless facts moved.
        await republishTrackSurfaceFromCurrentLegs()
        return receipt
    }

    /// Narrow gor seam: incoming video timestamps are already absolute film PTS.
    /// Convert against the staged stream's actual origin before seeking it.
    public func replaceVideoPreservingFilmPTS(at filmTime: SeekTime, path: String) async throws -> PreparedShotCommitReceipt {
        try await replacePreparedVideo(at: filmTime,
            with: SourceRef(id: path, kind: .local, startOffset: filmTime), preserveAbsoluteFilmPTS: true)
    }

    public func replaceVideo(at filmTime: SeekTime, with video: SourceRef) async throws -> PreparedShotCommitReceipt {
        try await replacePreparedVideo(at: filmTime, with: video, preserveAbsoluteFilmPTS: false)
    }

    private func replacePreparedVideo(at filmTime: SeekTime, with video: SourceRef,
                                      preserveAbsoluteFilmPTS: Bool) async throws -> PreparedShotCommitReceipt {
        guard !preparedOperation, let shot = preparedShot, let prior = preparedReceipt,
              !tornDown, !fenced, let issued = session, let pump, let oldDecoder = decoder,
              let adec, let audio, let binding = audioBinding, let flag = audioStopFlag,
              let commit, !commit.isCancelled else {
            throw PreparedShotError.sourceNotPrepared("no live prepared shot")
        }
        guard shot.filmClockEpoch == issued.epoch else {
            throw PreparedShotError.staleEpoch(expected: issued.epoch, found: shot.filmClockEpoch)
        }
        guard video.kind == .local, video.startOffset.value >= 0,
              video.id.hasPrefix("/"), !video.id.contains("://"), filmTime.value >= 0,
              FileManager.default.fileExists(atPath: video.id) else {
            throw PreparedShotError.admissionRefused("replacement must be a seekable local video")
        }
        guard preparedAdoption.beginOperation() else {
            throw PreparedShotError.sourceNotPrepared("prepared operation in flight")
        }
        preparedOperation = true
        var didCommit = false
        defer {
            preparedOperation = false
            preparedAdoption.finishOperation(didCommit: didCommit)
        }
        let candidate = dependencies.makeVideo()
        do {
            try await candidate.pinLocalRootsAsync([(video.id as NSString).deletingLastPathComponent])
            do {
                            try await candidate.open(source: SourceDescriptor(id: video.id, kind: .local, seekable: true), session: issued)
            } catch {
                // BB4/M1a: a demux admission refusal is a value with its own name; record the engine line
                // before it propagates, the way the audio leg's admission refusal already is.
                if let refused = error as? FFmpegSoftwareDecoder.DemuxRefused {
                    GorAVLogLines.defaultSink(refused.refusal.engineLine)
                }
                throw error
            }
            guard !tornDown, !fenced, !commit.isCancelled,
                  let cb = candidate.currentBinding() else {
                throw PreparedShotError.audioBindingLost(reason: "session closed during staging")
            }
            let descriptor = try candidate.descriptor(for: cb.token)
            guard descriptor.seekable, let tb = descriptor.streamTimebase, tb.value > 0,
                  let origin = descriptor.startOrigin else {
                throw PreparedShotError.admissionRefused("video timebase/origin unavailable")
            }
            let seekPosition = preserveAbsoluteFilmPTS
                ? try filmTime.mediaRelativePosition(streamOrigin: origin, streamTimebase: tb)
                : video.startOffset
            let candidateBridge = ShellSeekBridge()
            guard candidateBridge.attach(to: candidate) else {
                throw PreparedShotError.admissionRefused("replacement bridge refused")
            }
            switch await candidateBridge.seek(on: candidate, position: seekPosition, commitACK: { _, _ in }) {
            case .committedFlushed: break
            default: throw PreparedShotError.admissionRefused("replacement native seek/flush refused")
            }
            // Use the actual stream timebase rather than ShellFrameSource's legacy default.
            let candidateSource = ShellFrameSource(decoder: try concreteVideoDecoder(candidate), session: issued,
                timeBaseDen: Double(tb.timescale) / Double(tb.value))
            candidateSource.seekBridge = candidateBridge
            // P27: the replacement source serves the SAME session, so its tap
            // is created for the same session identity (the previous
            // source's tap closes with it on teardown).
            candidateSource.frameTap = FrameTap.makeForSession(session: issued.epoch)
            let sourceStart = preserveAbsoluteFilmPTS
                ? Double(filmTime.value) / Double(filmTime.timescale)
                : Double(origin.value) / Double(origin.timescale)
                    + Double(video.startOffset.value) / Double(video.startOffset.timescale)
            let filmStart = Double(filmTime.value) / Double(filmTime.timescale)
            var first: SourceFrame?
            // Bounded preroll. Nothing from this candidate reaches the live presenter yet.
            for _ in 0..<4096 {
                switch await candidateSource.nextEvent() {
                case .frame(let f):
                    guard f.ptsSeconds.isFinite else {
                        throw PreparedShotError.admissionRefused("nonfinite candidate PTS")
                    }
                    if f.ptsSeconds >= sourceStart { first = f }
                default: throw PreparedShotError.admissionRefused("candidate has no decoded landing frame")
                }
                if first != nil { break }
            }
            guard let first, first.pixelPayload != nil else {
                throw PreparedShotError.admissionRefused("candidate landing pixels unavailable")
            }
            guard !tornDown, !fenced, preparedShot?.shotID == shot.shotID,
                  let audioRef = shot.audio else {
                throw PreparedShotError.audioBindingLost(reason: "prepared session superseded")
            }
            let validator = LivePreparedShotSourceValidator(video: video, decoder: candidate,
                audio: audioRef, audioDecoder: adec, sink: audio, session: issued,
                binding: binding, stopFlag: flag)
            guard validator.canBind(video), validator.audioSurvivesVideoReplace(audioRef) else {
                throw PreparedShotError.audioBindingLost(reason: "audio binding changed during staging")
            }
            let mapped = PreparedVideoFrameSource(source: candidateSource, first: first,
                sourceStart: sourceStart, filmStart: filmStart)
            let refusalName = VideoSourceReplacementRefusalName()
            let swapped = await pump.replaceVideoSource(mapped, atFilmTime: filmStart,
                validating: { validator.canBind(video) && validator.audioSurvivesVideoReplace(audioRef) },
                onRefusal: { reason in refusalName.record(reason.rawValue) })
            // The reason by name, in the diag ring: the Bool cannot say which guard refused.
            if let refusal = refusalName.value { traceControl("videoSourceReplacementRefused \(refusal)") }
            // Record the real pump commit before any MainActor continuation checks.
            didCommit = swapped
            guard swapped, !tornDown, !fenced, preparedShot?.shotID == shot.shotID else {
                throw PreparedShotError.audioBindingLost(reason: "handoff refused: clock, cancellation or binding changed")
            }
            // No audio decoder seek/close, producer restart, ring reset or clock rebase.
            replaceSubtitleSource(path: video.id)
            self.decoder = candidate
            // M1/M2 items 3+4: the replacement video is a DIFFERENT
            // container while the audio leg stays on the original one;
            // one inventory cannot honestly describe both namespaces,
            // so the surface reads unavailable until the next full open.
            trackSurfaceNamespaceBroken = true
            republishTrackSurfaceStored()
            self.source = candidateSource
            self.bridge = candidateBridge
            if let presenter { rebindStereoGlue(source: candidateSource, presenter: presenter, adoptedPath: video.id) }
            let receipt = PreparedShotCommitReceipt(shotID: shot.shotID, epoch: prior.epoch,
                audioBindingID: prior.audioBindingID, audioBindingPreserved: true,
                committedAt: filmTime, priorVideo: shot.video)
            preparedShot = PreparedShot(shotID: shot.shotID, video: video, audio: shot.audio,
                filmClockEpoch: shot.filmClockEpoch)
            preparedReceipt = receipt
            _ = await oldDecoder.closeAndReport(session: issued)
            return receipt
        } catch {
            // Only the isolated candidate is closed on failure. Old pump/source/audio
            // and the prior receipt are untouched. The pump swap has no fallible tail.
            _ = await candidate.closeAndReport(session: issued)
            throw error
        }
    }

    public func currentReceipt() async -> PreparedShotCommitReceipt? { preparedReceipt }
    /// Releases only an adoption whose first video swap never committed. A busy
    /// operation refuses; cancel its Task and retry after it returns. No audio teardown.
    public func abortUncommittedPreparation() async -> PreparedAdoptionRelease {
        let result = preparedAdoption.abortUncommitted()
        if result == .released { preparedShot = nil; preparedReceipt = nil }
        return result
    }

    /// Explicit terminal cancel: intentionally stops the whole session, including audio.
    public func cancel() async {
        preparedAdoption.clear()
        preparedShot = nil; preparedReceipt = nil
        await tearDownInternal(reason: "preparedShotCancelled")
    }
}

/// The booleans attest REAL open decoder bindings, not source-name allowlists.
/// Immutable handles only; each call rechecks queue/lock-protected live state.
private final class LivePreparedShotSourceValidator: PreparedShotSourceValidator, @unchecked Sendable {
    let video: SourceRef
    let decoder: any EmbeddedSessionVideoDecoding
    let audio: SourceRef
    let audioDecoder: any EmbeddedSessionAudioDecoding
    let sink: AudioUnitSink
    let session: SessionID
    let binding: AudioSourceBinding
    let stopFlag: AtomicU64
    let sinkGeneration: UInt64
    init(video: SourceRef, decoder: any EmbeddedSessionVideoDecoding, audio: SourceRef,
         audioDecoder: any EmbeddedSessionAudioDecoding, sink: AudioUnitSink,
         session: SessionID, binding: AudioSourceBinding, stopFlag: AtomicU64) {
        self.video = video; self.decoder = decoder; self.audio = audio
        self.audioDecoder = audioDecoder; self.sink = sink; self.session = session
        self.binding = binding; self.stopFlag = stopFlag; self.sinkGeneration = sink.currentGeneration
    }
    func canBind(_ source: SourceRef) -> Bool {
        if source == video, let current = decoder.currentBinding(),
           current.session.rawValue == session.epoch { return true }
        return source == audio && audioSurvivesVideoReplace(source)
    }
    func audioSurvivesVideoReplace(_ source: SourceRef) -> Bool {
        guard case .active = sink.lifecycleState else { return false }
        return source == audio && stopFlag.load() == 0 && sinkGeneration != 0
            && sink.currentGeneration == sinkGeneration
            && audioDecoder.preparedShotBinding(session: session) == binding
            && sink.stoppedReceipt == nil
    }
}

// Host adoption uses the same dispatcher exercised by the portable caller tests.
extension GorAVEmbeddedSession: OpenIntentHost {}
#endif

