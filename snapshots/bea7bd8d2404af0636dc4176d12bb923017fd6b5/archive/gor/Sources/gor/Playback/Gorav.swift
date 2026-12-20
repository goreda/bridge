// Playback/Gorav.swift
// gorav host: player host, host window, host motion, local offer, post-open fallback and stream admission.
// Uses: AppKit, GorAVCore, GorAVEmbeddedShell, GorAVNativeProbeKit, GorAVPlaybackCore, Player, Session, Stereo, CoreGraphics, App, Platform, Foundation
// Engine: gorav
import AppKit
import GorAVCore
import GorAVEmbeddedShell
import GorAVPlaybackCore
import GorAVNativeProbeKit
import CoreGraphics
import Foundation

// MARK: - GorAVPlayerHost.swift

/// Integration-branch host. Never creates an mpv process, IPC or config file.
/// This first slice opens local media and drives real pause/seek/volume controls.
/// Local text sidecars and live time use the embedded session's source/epoch fences.
/// This row is not a full native feature or pixel-parity acceptance claim.
@MainActor
final class GorAVPlayerHost: NSWindowController {
    static let candidate = "2112af0d60df16c5473173b664903f76ce54173e"
    struct SourceContext {
        let path: String
        var headers: [String: String] = [:]
        var cookies: String? = nil
        var startSeconds: Double = 0
    }
    enum Refusal: Error { case missingSource, unsupportedSourceContext, unsupportedCapability(String) }
    private var hostWindow: GorAVHostWindow?
    private(set) var chrome:PPController?
    var onObservation:((EngineObservedState)->Void)?
    private var goravOpenedAt: TimeInterval = 0   // M1a log only
    var onOpenFailure:((String)->Void)?
    var onPostOpenFailure:((String)->Void)?
    let postOpenFallback = GorAVPostOpenFallback()
    private(set) var observed = EngineObservedState()
    /// Last track surface the CURRENT session published (nil = unavailable). Written only from consume, which the identity guard already filters.
    private(set) var trackSurface: TrackSurfaceSnapshot?
    /// The snapshot the track menu last read; a click must still match it (see resolveSelection).
    private var offeredTrackSurface: TrackSurfaceSnapshot?
    private(set) var sourceURL: URL?
    var currentTime: Double? { observed.timePos }
    private(set) var preparedPlayback: PreparedShotPlayback?
    private var lastVideoDimensions: (Int, Int)?
    private var session: GorAVEmbeddedSession?
    /// NATIVE stereo-look input owner (typed vr180_look command route,
    /// Ops nativefeed contract): accepts typed discrete commands at
    /// handleChromeCommand and vends the immutable accepted input to
    /// the session's per-frame pull. The renderer's accepted ack is the
    /// sole applied truth; nothing here is presented as applied state.
    private let stereoLookNativeOwner = StereoLookNativeInputOwner(clock: { ProcessInfo.processInfo.systemUptime })
    /// Monotone SOURCE-ORIGIN generation (Ops v5 finding: the session
    /// token alone is not a source fence). Incremented at every
    /// beginSession AND at every same-session source adoption; the
    /// embedded command closure captures it at install, so a command
    /// queued under a superseded source generation is refused by the
    /// owner after the adoption hook re-points the transport.
    private var stereoLookSourceGeneration: UInt64 = 0
    /// Explicit initialization for this limited native-entry successor.
    /// Neutral pose 0/0/135/0 comes from the existing native reset policy;
    /// calibration 0 is the retired-feature policy. Their labels remain until
    /// real pose commands replace the corresponding values.
    /// shippedLuaPair is a declared initialization policy: Lua sets strength
    /// to 0.4 and disparity to -strength, then copies both into vr_tune.
    /// It is not synthetic set-tune acceptance; later keys mutate independently.
    /// No IPD dial, projection, pack, swap, tools or enabled value is installed
    /// here. Current canonical Store intent must supply every required lane.
    /// Coverage is explicit original native VR180 SBS/TB plus VR180/Off only.
    /// Default blink-On and other camera requests remain visibly refused while
    /// the native viewer-camera consumer path is not integrated. Native runtime/pixels unqualified.
    private static let stereoLookNativeInitial = StereoLookNativeInitial(
        poseYaw: 0, posePitch: 0, poseFov: 135, poseRoll: 0,
        calibration: 0, declaredTune: .shippedLuaPair)
    private var photonHUDTask:Task<Void,Never>?
    private var photonHUDRevision:UInt64?
    private var livePhotonTarget=true
    private var livePhotonSharpTarget=true,livePhotonGrainTarget=true
    private var nativeStereoReceipt: NativeStereoEntryReceipt?
    private var nativeStereoSourceSeal: (sourceID:String, selectedVideoIndex:Int, revision:UInt64, presentationEpoch:UInt64)?
    private var nativeStereoFilmID: FilmID?
    private var nativeStereoOriginalMediaID: String?
    private var nativeStereoOrigin: StereoLookCommandOrigin?
    private let nativeStereoIntent=StereoLookNativeIntentAdapter()
    private struct NativeStereoProjectionRefusalKey: Equatable {
        let sourceGeneration: UInt64
        let reason: String
        let stageEpoch: UInt64?
        let acceptanceEpoch: UInt64
        let providerRegistration: UInt64
    }
    private var nativeStereoProjectionRefusalKey: NativeStereoProjectionRefusalKey?

    private func installNativeStereoProjectionRefusalHandler(
        on session: GorAVEmbeddedSession, origin: StereoLookCommandOrigin,
        receipt: NativeStereoEntryReceipt, film: FilmID
    ) {
        session.stereoProjectionRefusalHandler = { [weak self, weak session] event in
            guard let self, let session,
                  self.session === session, self.identity == origin.session,
                  self.nativeStereoOrigin?.session == origin.session,
                  self.nativeStereoOrigin?.source == origin.source,
                  self.nativeStereoOrigin?.generation == origin.generation,
                  self.stereoLookNativeOwner.matchesOrigin(origin),
                  self.nativeStereoReceipt == receipt,
                  session.nativeStereoEntryIsCurrent(receipt),
                  self.nativeStereoIntent.hasAcceptedSourceEvidence(NativeStereoBridge.evidence(receipt)),
                  ThreeDStore.shared.snapshot.currentFilm == film,
                  event.hostSession == origin.session,
                  event.hostSource == origin.source,
                  event.hostSourceGeneration == origin.generation,
                  let acceptance = event.hostAcceptanceEpoch,
                  acceptance == self.stereoLookNativeOwner.acceptanceEpoch,
                  let chrome = self.chrome else { return }
            // Frame sequence and renderer refusal-counter churn must not
            // produce an OSD every frame. Source adoption resets this key.
            let key = NativeStereoProjectionRefusalKey(
                sourceGeneration: origin.generation, reason: event.reason,
                stageEpoch: event.stageEpoch, acceptanceEpoch: acceptance,
                providerRegistration: event.hostStateRegistration)
            guard key != self.nativeStereoProjectionRefusalKey else { return }
            self.nativeStereoProjectionRefusalKey = key
            chrome.showNativeStereoProjectionRefusal(event.reason)
        }
        session.stereoDistanceTraceHandler = { line in
            // Existing local trace facility, off by default
            // (GOR_TRACE_GEOM); the presenter already dedups and
            // logChanged dedups again harmlessly.
            GeomTrace.logChanged("vrDistance", line)
        }
    }

    private func resetNativeStereoEntry(origin: StereoLookCommandOrigin?, original: String? = nil) {
        session?.stereoProjectionRefusalHandler = nil
        session?.stereoDistanceTraceHandler = nil
        nativeStereoProjectionRefusalKey = nil
        nativeStereoReceipt=nil
        nativeStereoSourceSeal=nil
        nativeStereoOrigin=origin
        nativeStereoIntent.reset(origin: origin)
        chrome?.embeddedThreeDState=nil; chrome?.embeddedThreeDAction=nil
        if let original { nativeStereoOriginalMediaID=original; nativeStereoFilmID=nil }
        if origin == nil { nativeStereoOriginalMediaID=nil; nativeStereoFilmID=nil }
    }

    private func refreshNativeStereoEntry() {
        guard let session, let origin=nativeStereoOrigin,
              identity == origin.session,
              let receipt=session.nativeStereoEntryEvidence(),
              receipt.originalMediaID == nativeStereoOriginalMediaID,
              receipt.playbackMediaID == origin.source else {
            nativeStereoReceipt=nil
            return
        }
        let facts=receipt.evidence
        if let seal=nativeStereoSourceSeal {
            guard seal.sourceID == facts.identity.sourceID,
                  seal.selectedVideoIndex == facts.selectedVideoIndex,
                  facts.identity.revision >= seal.revision,
                  facts.identity.presentationEpoch >= seal.presentationEpoch else {
                nativeStereoReceipt=nil
                return // Only an explicit source-adoption reset can change selection.
            }
        }
        nativeStereoSourceSeal=(facts.identity.sourceID, facts.selectedVideoIndex,
            facts.identity.revision, facts.identity.presentationEpoch)
        if receipt == nativeStereoReceipt { return }
        nativeStereoReceipt=receipt
        // Resolve only the original film. Prepared artifact paths are never
        // fed into identity resolution or the Store's .open action here.
        let opening=nativeStereoFilmID == nil
        if opening {
            let film=ThreeDRecognitionBridge.resolveAtOpen(path: receipt.originalMediaID)
            nativeStereoFilmID=film
            ThreeDStore.shared.bindSource(path: receipt.originalMediaID, id: film)
        }
        guard let film=nativeStereoFilmID else { return }
        installNativeStereoProjectionRefusalHandler(on: session, origin: origin,
                                                    receipt: receipt, film: film)
        chrome?.embeddedThreeDState = { [weak self, weak session] state, effects, revision in
            guard let self, let session, self.identity == origin.session,
                  self.nativeStereoReceipt == receipt else {
                return "native entry: retired host or source receipt"
            }
            return self.nativeStereoIntent.apply(state: state, effects: effects, revision: revision,
                currentState: ThreeDStore.shared.snapshot, currentRevision: ThreeDStore.shared.revision,
                receipt: NativeStereoBridge.evidence(receipt), receiptIsCurrent: session.nativeStereoEntryIsCurrent(receipt),
                origin: origin, filmID: film, owner: self.stereoLookNativeOwner)
        }
        chrome?.embeddedThreeDAction = { [weak self, weak session] action in
            guard let self, let session, self.identity == origin.session,
                  self.nativeStereoReceipt == receipt,
                  self.stereoLookNativeOwner.matchesOrigin(origin),
                  session.nativeStereoEntryIsCurrent(receipt),
                  ThreeDStore.shared.snapshot.currentFilm == film else {
                return "native entry: current original-film evidence required before editing"
            }
            // A command callback cannot edit a previous film while a new file
            // opens, nor reclassify a prepared artifact as the original film.
            switch action {
            case .setSource(let source):
                guard !receipt.prepared, [.vr180SBS, .vr180TB].contains(source.format) else {
                    return "native entry: source choice unavailable"
                }
            case .setOutput(let output):
                guard output == .off || (output == .vr180 && !receipt.prepared) else {
                    return "native entry: output choice unavailable"
                }
            default: return "native entry: action unavailable"
            }
            ThreeDStore.shared.dispatch(action)
            return nil
        }
        if opening {
            // No container-text projection guess, filename guess, still/moving
            // guess or borrowed mpv recognition. Explicit source choices work.
            ThreeDStore.shared.dispatch(.open(film, ThreeDEvidence()))
        } else {
            chrome?.applyThreeDState(ThreeDStore.shared.snapshot, [.reapply])
        }
    }

    private var identity = UUID()
    private let video = NSView()
    private let status = NSTextField(labelWithString: "gorav: no media")
    private var task: Task<Void, Never>?
    private var gateControlTask: Task<Void, Never>?
    private var gateCloseTask: Task<Void, Never>?
    private var gateWindowCloseTask: Task<Void, Never>?
    private(set) var gateFailureCount = 0
    private(set) var gateTerminalCount = 0
    /// Typed engine close report of the last closeSession teardown (native87);
    /// nil until a close completes in this session generation.
    private(set) var gateCloseReport: EmbeddedCloseReport?
    private var muted = false
    private var volume: Float = 1
    private var volumeSessionReady = false
    private var seekValue = NSTextField(string: "0")

    init(inWindowChrome:Bool=false,playerWindow:NSWindow?=nil) {
        super.init(window: nil)
        video.wantsLayer = true
        video.layer?.backgroundColor = NSColor.black.cgColor
        let content:NSView
        if inWindowChrome {
            let root=NSView(frame:NSRect(x:0,y:0,width:640,height:360))
            video.frame=root.bounds;video.autoresizingMask=[.width,.height];root.addSubview(video)
            let controls=PPController(frame:root.bounds,ipcPath:"",embeddedBackend:true)
            controls.autoresizingMask=[.width,.height]
            controls.embeddedCommand={ [weak self] line in self?.handleChromeCommand(line) }
            controls.embeddedDelay={ [weak self] property,seconds in guard let self else {return "host closed"};return self.applyChromeDelay(property,seconds) }
            controls.embeddedSubtitleScale={ [weak self] scale in guard let self else {return "host closed"};return self.applyChromeSubtitleScale(scale) }
            controls.embeddedSubtitlePosition={ [weak self] percent in guard let self else {return "host closed"};return self.applyChromeSubtitlePosition(percent) }
            controls.embeddedTrackList={ [weak self] type in
                guard let self,let surface=self.trackSurface else {return nil}
                self.offeredTrackSurface=surface
                return surface.menuRows(type == "sub" ? .sub : .audio)
            }
            controls.embeddedSourceCrop={ [weak self] source,crop in
                guard let self,self.sourceURL?.path==source,let session=self.session else{return "source/session changed"}
                let result=session.setSourceCrop(x:Double(crop.minX),y:Double(crop.minY),width:Double(crop.width),height:Double(crop.height))
                return result == .applied ? nil:String(describing:result)
            }
            controls.embeddedCropWindow={ [weak self] frame,aspect,finished in
                self?.hostWindow?.applyCropFrame(frame,aspect:aspect,finished:finished) ?? false
            }
            root.addSubview(controls);chrome=controls;content=root
        } else {
            let pause = NSButton(title: "Play / Pause", target: self, action: #selector(togglePause))
            let seek = NSButton(title: "Seek seconds", target: self, action: #selector(seek))
            let mute = NSButton(title: "Mute", target: self, action: #selector(toggleMute))
            let slider = NSSlider(value: 1, minValue: 0, maxValue: 1, target: self, action: #selector(changeVolume(_:)))
            seekValue.widthAnchor.constraint(equalToConstant: 72).isActive = true
            let subtitles = NSButton(title: "Text subtitles", target: self, action: #selector(chooseTextSubtitles(_:)))
            let controls = NSStackView(views: [pause, seekValue, seek, mute, slider, subtitles])
            controls.orientation = .horizontal
            controls.spacing = 12
            let stack = NSStackView(views: [video, controls, status])
            stack.orientation = .vertical
            stack.alignment = .leading
            stack.spacing = 8
            content=stack
        }
        let host = GorAVHostWindow(contentView: content,playerWindow:playerWindow) { [weak self] transform in
            guard let self else { return }
            guard let session = self.session else { return }
            let outcome = session.setHostTransform(panX: transform.panX, panY: transform.panY, log2Zoom: transform.zoom)
            if outcome != .applied { self.fail(Refusal.unsupportedCapability("host transform refused: \(outcome)")) }
        }
        hostWindow = host
        host.onClose = { [weak self] in self?.closeSession() }
        host.onCropInterruption = { [weak self] in self?.chrome?.interruptCropMotion() }
        window = host.window
        host.window.title = inWindowChrome ? "gor":"gor - gorav integration"
        if !inWindowChrome {video.heightAnchor.constraint(greaterThanOrEqualToConstant:180).isActive=true}
        status.lineBreakMode = .byTruncatingTail
    }
    required init?(coder: NSCoder) { nil }

    func open(file: String?) {
        hostWindow?.show();chrome?.startPolling()
        guard let file, !file.isEmpty else { fail(Refusal.missingSource); return }
        open(SourceContext(path: file))
    }
    func open(_ context: SourceContext) {
        guard session == nil, task == nil else { fail(Refusal.unsupportedCapability("replace requires definitive teardown")); return }
        guard !context.path.contains("://"), context.headers.isEmpty, context.cookies == nil,
              context.startSeconds.isFinite, context.startSeconds >= 0 else {
            fail(Refusal.unsupportedSourceContext); return
        }
        sourceURL = URL(fileURLWithPath: context.path)
        let next = beginSession(originalMediaID: context.path)
        let token = identity
        task = Task { [weak self] in
            do {
                try await next.open(path: context.path)
                guard let self, self.identity == token else { await next.tearDown(); return }
                // Video-only playback is a real state, not a failure: when no audio output came up the session names the reason once
                // (GorAVEmbeddedSession.audioStatus, "audio unavailable: video-only") and the video path - and its first frame - is
                // untouched. Printed here, where the engine's other state lines go, so a run shows it without a debugger.
                if let audioStatus = next.audioStatus { print("[gorav] audio \(audioStatus) source=\(context.path)") }
                // Card 1ns (pacingClockKind onto gor's run line): which clock paced this run, asked of the
                // clock at read time (GorAVEmbeddedSession.pacingClockKind): "wall" before an audio master is
                // attached, "audio-unanchored" once attached with no accepted anchor, "audio" after one.
                // Printed beside the audio line, in the same place the engine's other state lines go, so a
                // run records it without a debugger. Read-only; no behaviour change.
                print("[gorav] pacing \(next.pacingClockKind) source=\(context.path)")
                if context.startSeconds > 0 { try await next.seek(toSeconds: context.startSeconds) }
                self.preparedPlayback = PreparedShotPlayback(backend: GorAVLivePreparedAdapter(session: next, source: URL(fileURLWithPath: context.path)))
                self.task = nil
            } catch {
                await next.tearDown()
                guard let self, self.identity == token else { return }
                self.task = nil
                self.session = nil
                self.preparedPlayback = nil
                self.fail(error)
            }
        }
    }
    /// T4 M1 gap 1: remote stream open for magnet/IPTV/archive sources after
    /// gor-side resolution. Admission is caller-side (GorAVStreamAdmission);
    /// the vendored gorav OpenURLRouter stays the authoritative classifier and
    /// typed-refuses anything outside its direct-remote class. Needs vendored
    /// gorav >= 02251193 (R3 session open(url:)); the vendor sync is the
    /// delivery lane's seam.
    func open(url: String) {
        hostWindow?.show();chrome?.startPolling()
        guard session == nil, task == nil else { fail(Refusal.unsupportedCapability("replace requires definitive teardown")); return }
        guard !url.isEmpty else { fail(Refusal.missingSource); return }
        sourceURL = URL(string: url)
        let next = beginSession(originalMediaID: url)
        let token = identity
        task = Task { [weak self] in
            do {
                try await next.open(url: url)
                guard let self, self.identity == token else { await next.tearDown(); return }
                self.task = nil
            } catch {
                await next.tearDown()
                guard let self, self.identity == token else { return }
                self.task = nil
                self.session = nil
                self.preparedPlayback = nil
                self.fail(error)
            }
        }
    }

    /// Shared session bring-up for local and remote opens: observation state,
    /// identity, event tap and host-window sizing are identical for both.
    private func beginSession(originalMediaID: String) -> GorAVEmbeddedSession {
        observed = EngineObservedState()
        trackSurface = nil
        offeredTrackSurface = nil
        volumeSessionReady = false
        lastVideoDimensions = nil
        let token = UUID()
        identity = token
        // Same master target passed to mpv's photon-menu-enabled at launch.
        // Capture once per opening; live controls are a separate candidate.
        let photonOwner=NSApp.delegate as? AppDelegate
        livePhotonTarget=photonOwner?.photonEnabled ?? true
        let photonFamilies=photonOwner?.goravPhotonFamilyTargets ?? (sharp:true,grain:true)
        livePhotonSharpTarget=photonFamilies.sharp;livePhotonGrainTarget=photonFamilies.grain
        let next = GorAVEmbeddedSession(hostView: video, runID: token.uuidString)
        session = next
        // Native stereo-look input route (Ops nativefeed contract):
        // candidate-static initialization at this real host site; the
        // per-lane grounding is documented at
        // Self.stereoLookNativeInitial. The source-origin generation
        // increments per session (Ops v5).
        stereoLookSourceGeneration &+= 1
        let openSourcePath = originalMediaID
        let openGeneration = stereoLookSourceGeneration
        stereoLookNativeOwner.install(session: token, source: openSourcePath,
                                      generation: openGeneration,
                                      initial: Self.stereoLookNativeInitial)
        resetNativeStereoEntry(origin: StereoLookCommandOrigin(session: token,
            source: openSourcePath, generation: openGeneration), original: originalMediaID)
        // Same-session source ADOPTION reset (Ops final v4 finding) +
        // ORIGIN re-point (Ops v5): the session drives this
        // synchronously from rebindStereoGlue with the adopted source's
        // path. The re-install drops every accepted lane of the old
        // source; the generation increments AND the embedded command
        // closure is re-pointed, so a command queued BEFORE the
        // adoption still carries the old (source, generation) and is
        // refused after it.
        next.onStereoSourceAdopted = { [weak self] adoptedPath in
            guard let self, self.identity == token else { return }
            self.stereoLookSourceGeneration &+= 1
            let adoptedGeneration = self.stereoLookSourceGeneration
            self.stereoLookNativeOwner.install(session: token, source: adoptedPath,
                                               generation: adoptedGeneration,
                                               initial: Self.stereoLookNativeInitial)
            self.resetNativeStereoEntry(origin: StereoLookCommandOrigin(session: token,
                source: adoptedPath, generation: adoptedGeneration))
            self.refreshNativeStereoEntry()
            self.chrome?.embeddedCommand = { [weak self] line in
                self?.handleChromeCommand(line, origin: StereoLookCommandOrigin(
                    session: token, source: adoptedPath, generation: adoptedGeneration))
            }
        }
        // Per-frame pull provider, bound to THIS session's token: a
        // closure that outlives the session gets nil, never another
        // session's input. Custody rides the package type.
        // owner14 coherence (v14 review): the pull-model provider
        // hands the presenter's sampled context THROUGH to the owner -
        // the owner vends nil on a nil/invalid context, so the
        // presenter's frame/target correspondence proof gates the
        // input exactly as the contract intends.
        next.installStereoHostStateProvider { [weak self] context in
            guard let self, let receipt=self.nativeStereoReceipt,
                  self.nativeStereoIntent.hasAcceptedSourceEvidence(NativeStereoBridge.evidence(receipt)),
                  self.session?.nativeStereoEntryIsCurrent(receipt) == true else { return nil }
            guard let embedded = self.session else { return nil }
            var input = self.stereoLookNativeOwner.pullInput(expectedSession: token,
                context: context.map(NativeStereoBridge.sample))
                .map { NativeStereoBridge.hostInput($0, session: embedded, receipt: receipt) }
            if let origin = self.nativeStereoOrigin,
               self.nativeStereoIntent.hasCurrentRestrictedProjectionIntent(NativeStereoBridge.evidence(receipt),
                   state: ThreeDStore.shared.snapshot, revision: ThreeDStore.shared.revision,
                   origin: origin) {
                return input
            }
            // Preserve generic host behavior, but never lend projection the
            // old capability after a Store/source intent transition.
            input?.restrictedProjectionAdmission = nil
            return input
        }
        // ORIGIN-bound command transport (Ops corrections: receipt-time
        // identity is not an origin fence; the session token alone is
        // not a source fence): the closure captures (session, source,
        // generation) AT INSTALL TIME, so every queued vr180_look
        // command carries what it was queued under. Re-pointed per
        // session and per adoption; beginCloseSession nils it; the
        // window-setup closure (origin nil) only applies before the
        // first session.
        chrome?.embeddedCommand = { [weak self] line in
            self?.handleChromeCommand(line, origin: StereoLookCommandOrigin(
                session: token, source: openSourcePath, generation: openGeneration))
        }
        next.onEvent = { [weak self, weak next] event in
            guard let self, self.identity == token else { return }
            self.consume(event)
            switch event {
            case .opened, .firstFrame, .timePos, .seekCommitted:
                self.refreshNativeStereoEntry()
            default: break
            }
            switch event {
            case .firstFrame, .timePos:
                Task { [weak self, weak next] in
                    guard let next else { return }
                    let snapshot = await next.snapshot()
                    guard let self, self.identity == token, let geometry = snapshot.effectiveVideo else { return }
                    self.observed.videoParams.displayWidth = Double(geometry.frameWidth)
                    self.observed.videoParams.displayHeight = Double(geometry.frameHeight)
                    self.observed.displayWidth = Double(geometry.frameWidth)
                    self.observed.displayHeight = Double(geometry.frameHeight)
                    EngineObservationCenter.shared.ingest(self.observed)
                    self.chrome?.acceptEmbedded(self.observed,source:self.sourceURL);self.onObservation?(self.observed)
                    let dims = (geometry.frameWidth, geometry.frameHeight)
                    if self.lastVideoDimensions?.0 != dims.0 || self.lastVideoDimensions?.1 != dims.1 {
                        self.lastVideoDimensions = dims
                        self.hostWindow?.open(videoWidth: Double(dims.0), height: Double(dims.1))
                    }
                }
            default: break
            }
            print("[GOR-ENGINE] backend=gorav candidate=\(Self.candidate) session=\(token.uuidString) event=\(event)")
        }
        return next
    }
    /// M1a decode record: the session's published hwdec answer mapped to the log's two fields.
    /// "off" is the ordinary software path and prints reason none (not a fallback); a named decoder is a
    /// real hardware attach and is the only shape that prints zero-copy=yes; a refusal keeps its own case
    /// name so the line never claims a decoder the session did not publish.
    static func decodeLine(_ reading: PlaybackStateReading) -> String {
        switch reading.hardwareDecode {
        case .success(.off): return GorAVLogLines.decodeLine(zeroCopy: false, reason: nil)
        case .success(.decoder(_)): return GorAVLogLines.decodeLine(zeroCopy: true, reason: nil)
        case .failure(.unavailable(_)): return GorAVLogLines.decodeLine(zeroCopy: false, reason: "hwdec-unavailable")
        case .failure(.wrongShape(_)): return GorAVLogLines.decodeLine(zeroCopy: false, reason: "hwdec-wrong-shape")
        case .failure(.emptyName(_)): return GorAVLogLines.decodeLine(zeroCopy: false, reason: "hwdec-empty-name")
        }
    }
    private func consume(_ event: EmbeddedEvent) {
        switch event {
        case .opened:
            // Block dia-20261207-1545 WL-12 M1a (log only, no behaviour change): the first of the [gorav] lines of PLAN v6-3.
            goravOpenedAt = ProcessInfo.processInfo.systemUptime
            print("[gorav] open file=\(sourceURL?.lastPathComponent ?? "?") candidate=\(Self.candidate)")
            postOpenFallback.opened()
            observed.idleActive = false; observed.eofReached = false
            // G4 follow-up (cards 1ns-279 / 1ns-280): the session publishes idle-active and
            // hwdec-current at open (GorAVEmbeddedSession.publishOpenObservations) and nothing read
            // them. Read both through their typed readers and state the answer: a refusal prints its
            // own token instead of a fabricated decoder or a silent "no".
            if let session {
                let reading = PlaybackStateReading(store: session.observations)
                print("[gorav] state \(reading.statusLine)")
                // M1a decode line (PLAN v6-3, the second of the three [gorav] lines). GorAVLogLines.decodeLine
                // has existed since in2-15 and had no call site anywhere in the delivery tree (STATE.md,
                // 2026-12-15: "written, not wired"). It is emitted here, once per open, from the same reading
                // the state line prints: the session's own hwdec publication decides both fields, so no path
                // can print zero-copy=yes on a guess.
                print(Self.decodeLine(reading))
            }
            volumeSessionReady = true
            applyVolume()
            installLivePhotonForCurrentSession()
        case .firstFrame:
            // M1a: measured from the open event of this session; decode mode and present p95 need gorav-side counters (not in this snapshot).
            print("[gorav] first-frame ms=\(Int((ProcessInfo.processInfo.systemUptime - goravOpenedAt) * 1000))")
        case .paused: observed.paused = true
        case .resumed: observed.paused = false
        case .seekCommitted:
            observed.timePos = nil
            // A seek can advance the renderer epoch. Rebind this same target
            // only after the session reports the real committed transition.
            installLivePhotonForCurrentSession()
        case .durationKnown(let seconds): observed.duration = seconds
        case .timePos(let seconds, _): observed.timePos = seconds
        case .volumeChanged: break
        case .trackSurfaceChanged(let snapshot): trackSurface = snapshot
        case .ended(let reason):
            volumeSessionReady = false
            gateTerminalCount += 1
            observed.idleActive = true; observed.eofReached = reason == "eof"
        case .failed(let reason):
            if onPostOpenFailure != nil, GorAVPostOpenFallback.isTerminal(reason), postOpenFallback.claim(reason) {
                gateFailureCount += 1
                chrome?.spineUI.showMPVOSD("gorav failed: " + String(reason.prefix(160)) + "; switching to mpv", force: true)
                print("[GOR-ENGINE] backend=gorav post-open failure=\(reason); fallback pending definitive teardown")
                onPostOpenFailure?(reason)
            } else if !postOpenFallback.wasClaimed {
                fail(Refusal.unsupportedCapability(reason))
            }
        case .audioUnbound: fail(Refusal.unsupportedCapability("audioUnbound"))
        }
        EngineObservationCenter.shared.ingest(observed)
        chrome?.acceptEmbedded(observed,source:sourceURL);onObservation?(observed)
        if case .timePos = event {
            let time = observed.timePos.map { String(format: "%.2f", $0) } ?? "unknown"
            let duration = observed.duration.map { String(format: "%.2f", $0) } ?? "unknown"
            status.stringValue = "gorav: \(time) / \(duration) seconds"
        } else { status.stringValue = "gorav: \(event)" }
    }
    @objc private func chooseTextSubtitles(_ sender: NSButton) {
        guard let session else { fail(Refusal.missingSource); return }
        let menu = NSMenu(title: "Text subtitles")
        let hide = NSMenuItem(title: "Off", action: #selector(selectTextSubtitle(_:)), keyEquivalent: "")
        hide.target = self; hide.representedObject = ""; menu.addItem(hide)
        for candidate in session.subtitleCandidates where candidate.format == "srt" {
            let item = NSMenuItem(title: URL(fileURLWithPath: candidate.path).lastPathComponent,
                                  action: #selector(selectTextSubtitle(_:)), keyEquivalent: "")
            item.target = self; item.representedObject = candidate.path; menu.addItem(item)
        }
        if menu.items.count == 1 {
            let none = NSMenuItem(title: "No local SRT sidecar found", action: nil, keyEquivalent: "")
            none.isEnabled = false; menu.addItem(none)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
    }
    @objc private func selectTextSubtitle(_ sender: NSMenuItem) {
        guard let session, let path = sender.representedObject as? String else { return }
        if path.isEmpty { session.setSubtitleVisible(false, slot: .primary); return }
        let token = identity
        Task { [weak self, weak session] in
            guard let session else { return }
            let result = await session.selectSubtitle(path: path, slot: .primary)
            guard let self, self.identity == token, self.session === session else { return }
            switch result {
            case .selected: session.setSubtitleVisible(true, slot: .primary)
            case .refused(let refusal): self.fail(Refusal.unsupportedCapability("text subtitle: \(refusal)"))
            case .noExactSidecar: self.fail(Refusal.unsupportedCapability("no exact text sidecar"))
            }
        }
    }
    /// Ordinary local and remote openings both reach this after the actual
    /// presenter exists. This is sharp/grain live only, not full Photon parity.
    private func installLivePhotonForCurrentSession() {
        guard let current=session else{return}
        guard setLivePhotonProducer(livePhotonTarget,session:current,sourceIdentity:identity) else {
            chrome?.setEngineRefusalHUD("gorav sharp/grain activation refused")
            return
        }
    }
    /// Open-object identity of the file the native session is playing (decoder descriptor, same
    /// session). nil = no native local-file session, or it is not current. Never a path re-stat.
    func activeSourceOpenReceipt()->SourceOpenReceipt? {session?.activeSourceOpenReceipt()}
    func gatePhotonTelemetryRows()->[String]? {session?.completedPhotonTelemetry()?.rows}
    func gatePhotonSnapshot()->PhotonProducerSnapshot? {session?.completedPhotonTelemetry()?.snapshot}
    /// The freeze-time immutable activation pin for a frozen export request (BUILD2 binds it to the
    /// request). Live producer state via the session chain; nil = unavailable (photon off / stale
    /// activation epoch / producer not initialized on this epoch / no session). An activation-continuity
    /// sub-proof: never completed telemetry, carries no revision, never a full look or seal proof.
    func frozenPhotonActivationPin()->PhotonFrozenActivationPin? {session?.frozenPhotonActivationPin()}
    /// E0 exact-legs freeze: the renderer owner's reservation of its NEXT photon snapshot mint (token, photon epoch, mint counter before the mint, targets), taken under the
    /// renderer lock and passed back into `exportPreflightProbe(reservation:)`. nil = unavailable (no session / photon off / stale activation / not initialized / counter exhausted).
    /// Not the activation pin, not a surface revision, not seal proof.
    func frozenPhotonNextMintReservation()->PhotonExportNextMintReservation? {session?.frozenPhotonNextMintReservation()}
    /// E1 export readback handle through the session chain: nil = no session / torn down / fenced / presenter closed (fail-closed). Taken on the MainActor by the composition root, then used by
    /// the export worker; the host adds no default and no authority.
    func exportReadbackHandle()->PhotonExportReadbackHandle? {session?.exportReadbackHandle()}
    /// The presenter's identity-minting floor through the session chain (taken on the MainActor at reset / early prepare): nil = no session / closed (fail-closed). Needs the one-line
    /// `GorAVEmbeddedSession.exportSessionFloor()` pass-through to `presenter.exportSessionFloor()` beside `exportReadbackHandle()` (that file is not held here).
    func exportSessionFloor()->PhotonPresentSessionFloor? {session?.exportSessionFloor()}
    /// E0 preflight probe through the session chain (BUILD2 export colour). nil session = typed unavailable. Identity is required: the provider owner-fences it; this host adds no default.
    func exportPreflightProbe(identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
                              runID: String, exportEpoch: Int64?,
                              reservation: PhotonExportNextMintReservation) -> PhotonExportReadbackCore.ProbeOutcome {
        guard let session else { return .unavailable(.sealed) }
        return session.exportPreflightProbe(identity: identity, contract: contract, runID: runID, exportEpoch: exportEpoch, reservation: reservation)
    }
    /// Candidate identity of the last uploaded (retained, not necessarily presented) frame, for a provider that owner-fences it.
    func lastUploadedExportIdentity()->PhotonExportFrameIdentity? {session?.lastUploadedExportIdentity()}
    /// Explicit qualification hook retained for older native tests. Production
    /// bring-up does not call this hook or need a test to switch effects on.
    func activatePhotonProducerCandidate()->Bool {
        guard let current=session else{return false}
        return setLivePhotonProducer(true,session:current,sourceIdentity:identity)
    }
    /// Live photon on/off for the gorav engine. The mpv path forwards the F8/F9 pair over IPC and lets
    /// photon's own binding decide; here there is no mpv process to receive that key, so the toggle has
    /// to reach the session directly. Card 2026-12-10 23:09: with the HUD open, F9 could not turn
    /// photon off and on - the key was claimed (Input.swift) and then sent to a player not running.
    func setPhotonUserEnabled(_ enabled:Bool) {
        livePhotonTarget=enabled
        guard let current=session else{return}
        guard setLivePhotonProducer(enabled,session:current,sourceIdentity:identity) else {
            chrome?.setEngineRefusalHUD("gorav sharp/grain activation refused")
            return
        }
    }

    private func setLivePhotonProducer(_ enabled:Bool,session current:GorAVEmbeddedSession,sourceIdentity:UUID)->Bool {
        guard identity==sourceIdentity,session===current,current.setPhotonProducerEnabled(enabled,sharp:livePhotonSharpTarget,grain:livePhotonGrainTarget) else{return false}
        photonHUDTask?.cancel();photonHUDTask=nil;photonHUDRevision=nil
        chrome?.spineUI.clearPhotonHUD()
        guard enabled else{return true}
        photonHUDTask=Task { @MainActor [weak self,weak current] in
            while !Task.isCancelled {
                guard let self,let current,self.identity==sourceIdentity,self.session===current else{return}
                self.publishPhotonHUD(sourceIdentity:sourceIdentity,session:current)
                try? await Task.sleep(nanoseconds:250_000_000)
            }
        }
        return true
    }
    private func publishPhotonHUD(sourceIdentity:UUID,session expected:GorAVEmbeddedSession) {
        guard identity==sourceIdentity,session===expected else{return}
        if let failure=expected.photonProducerFailure() {
            if photonHUDRevision != nil {chrome?.spineUI.clearPhotonHUD();photonHUDRevision=nil}
            chrome?.setEngineRefusalHUD(String(failure.prefix(160)))
            return
        }
        guard let telemetry=expected.completedPhotonTelemetry() else {
            if photonHUDRevision != nil {chrome?.spineUI.clearPhotonHUD();photonHUDRevision=nil}
            return
        }
        guard photonHUDRevision != telemetry.snapshot.revision else{return}
        photonHUDRevision=telemetry.snapshot.revision
        chrome?.spineUI.showPhotonHUD(telemetry.rows.joined(separator:"‖"))
    }
    func showRoute(_ line:String) {chrome?.showEngineRoute(line)}
    private var subtitleVisible=true
    private var subtitleCycleIndex=0   // 0 = off, n = nth SRT candidate; set only after the session accepted it
    private func osd(_ text:String) {chrome?.spineUI.showMPVOSD(text,duration:1.5,force:true)}
    private func applySubtitleVisible(_ visible:Bool) {
        guard let session,session.setSubtitleVisible(visible,slot:.primary) else {fail(Refusal.unsupportedCapability("subtitle visibility: no open subtitle owner"));return}
        subtitleVisible=visible;osd(visible ? "subtitles on" : "subtitles off")
    }
    private func selectTextSubtitle(path:String,candidateIndex:Int?=nil) {
        guard let session else {fail(Refusal.missingSource);return}
        guard path.lowercased().hasSuffix(".srt") else {fail(Refusal.unsupportedCapability("text subtitle: only srt"));return}
        let token=identity
        Task { [weak self,weak session] in
            guard let session else {return}
            let result=await session.selectSubtitle(path:path,slot:.primary)
            guard let self,self.identity==token,self.session===session else {return}
            switch result {
            case .selected:
                if session.setSubtitleVisible(true,slot:.primary) {
                    self.subtitleVisible=true
                    if let candidateIndex {self.subtitleCycleIndex=candidateIndex}
                    self.osd("subtitle: "+URL(fileURLWithPath:path).lastPathComponent)
                } else {self.fail(Refusal.unsupportedCapability("text subtitle: owner closed"))}
            case .refused(let refusal):self.fail(Refusal.unsupportedCapability("text subtitle: \(refusal)"))
            case .noExactSidecar:self.fail(Refusal.unsupportedCapability("no exact text sidecar"))
            }
        }
    }
    /// Menu click on a listed track id. Resolved at click time against the CURRENT
    /// session's surface and the snapshot the menu offered; stale or unknown ids
    /// refuse typed, nothing is applied.
    private func selectEmbeddedTrack(_ kind:TrackSurfaceKind,id:Int) {
        guard let session else {fail(Refusal.missingSource);return}
        guard let surface=trackSurface else {fail(Refusal.unsupportedCapability("track selection: \(TrackSurfaceSelectionRefusal.noSurface)"));return}
        switch surface.resolveSelection(kind:kind,id:id,offered:offeredTrackSurface) {
        case .failure(let refusal):fail(Refusal.unsupportedCapability("track selection: \(refusal)"))
        case .success(.sidecar(let path)):selectTextSubtitle(path:path)
        // gorav refresh: TrackSurfaceSelectionTarget also carries an embedded text subtitle stream.
        // Selected by container index through the session, which answers typed (.selected/.refused);
        // never a default arm, or a subtitle click would silently do nothing.
        case .success(.embeddedSubtitle(let containerIndex)):
            switch session.selectSubtitle(trackIndex:containerIndex,slot:.primary) {
            case .selected(let index,_):
                if session.setSubtitleVisible(true,slot:.primary) {subtitleVisible=true;osd("subtitle track #\(index)")}
                else {fail(Refusal.unsupportedCapability("embedded subtitle: owner closed"))}
            case .refused(let refusal):fail(Refusal.unsupportedCapability("embedded subtitle #\(containerIndex): \(refusal)"))
            }
        case .success(.audio(let index)):
            let token=identity
            gateControlTask=Task { [weak self,weak session] in
                guard let session else {return}
                do {
                    try await session.setAudioTrack(.index(index))
                    guard let self,self.identity==token,self.session===session else {return}
                    self.osd("audio track #\(index)")
                } catch {if let self,self.identity==token,self.session===session {self.fail(error)}}
            }
        }
    }
    private func cycleTextSubtitle(forward:Bool) {
        guard let session else {fail(Refusal.missingSource);return}
        let candidates=session.subtitleCandidates.filter{$0.format=="srt"}
        guard !candidates.isEmpty else {fail(Refusal.unsupportedCapability("no local srt sidecar to cycle"));return}
        let slots=candidates.count+1
        let next=(subtitleCycleIndex+(forward ? 1 : slots-1))%slots
        if next==0 {applySubtitleVisible(false);if subtitleVisible==false {subtitleCycleIndex=0};return}
        selectTextSubtitle(path:candidates[next-1].path,candidateIndex:next)
    }
    private func cycleAudioTrack(forward:Bool) {
        guard let session else {fail(Refusal.missingSource);return}
        let token=identity
        gateControlTask=Task { [weak self,weak session] in
            guard let session else {return}
            let snapshot=await session.audioTrackInventory()
            guard let self,self.identity==token,self.session===session else {return}
            guard let inventory=snapshot,inventory.tracks.count>1 else {
                self.fail(Refusal.unsupportedCapability("audio track: fewer than two tracks or inventory unavailable"));return
            }
            let tracks=inventory.tracks.sorted{$0.index<$1.index}
            let at=tracks.firstIndex{$0.index==inventory.activeIndex} ?? 0
            let target=tracks[(at+(forward ? 1 : tracks.count-1))%tracks.count]
            do {
                try await session.setAudioTrack(.index(target.index))
                guard self.identity==token,self.session===session else {return}
                self.osd("audio track: "+[target.language,target.title].compactMap{$0}.joined(separator:" ")+" (#\(target.index))")
            } catch {if self.identity==token,self.session===session {self.fail(error)}}
        }
    }
    /// Menu/keys chapter step (MENU-CAPABILITY-PARITY slice 1): mpv `add chapter`
    /// routed to the delivered chapter session API. Only +/-1 routes (one
    /// navigation per call); every other delta refuses loudly via the typed
    /// planner - no silent clamp, floor or no-op. Identity-fenced like
    /// cycleAudioTrack; a superseded or retired session drops the result.
    private func navigateChapterMenu(delta:Double?) {
        switch ChapterMenuStep.direction(forDelta:delta) {
        case .failure(let refusal):
            fail(Refusal.unsupportedCapability(refusal.token))
        case .success(let direction):
            guard let session else {fail(Refusal.missingSource);return}
            let token=identity
            gateControlTask=Task { [weak self,weak session] in
                guard let session else {return}
                do {
                    let inventory=try session.chapterInventory()
                    let landed=try await session.navigateChapter(direction,expected:inventory.identity)
                    guard let self,self.identity==token,self.session===session else {return}
                    let chapters=inventory.inventory.chapters
                    if let at=chapters.firstIndex(where:{$0.startSeconds==landed}) {
                        self.osd("chapter: \(at+1)/\(chapters.count)")
                    } else {
                        self.osd(String(format:"chapter: %.1fs",landed))
                    }
                } catch {
                    guard let self,self.identity==token,self.session===session else {return}
                    self.fail(error)
                }
            }
        }
    }
    /// Synchronous typed result: nil when the session accepted the scale, else the refusal text.
    private func applyChromeSubtitlePosition(_ percent:Double)->String? {
        guard let session,volumeSessionReady else{return "no open session"}
        if let refusal=session.setSubtitlePosition(percent) {return "subtitle position: \(refusal)"}
        chrome?.acceptEmbeddedSubtitlePosition(percent)
        return nil
    }
    private func applyChromeSubtitleScale(_ scale:Double)->String? {
        guard scale.isFinite else {return "subtitle font scale must be finite"}
        guard let session,volumeSessionReady else {return "no open session"}
        if let refusal=session.setSubtitleFontScale(scale) {return "subtitle font scale: \(refusal)"}
        return nil
    }
    private func applyChromeDelay(_ property:String,_ seconds:Double)->String? {
        guard seconds.isFinite else {return "delay must be finite"}
        guard let session,volumeSessionReady else {return "no open session"}
        if property == "sub-delay" {
            if let refusal=session.setSubtitleDelay(seconds,slot:.primary) {return "subtitle delay: \(refusal)"}
            return nil
        }
        do {try session.setAudioDelay(seconds:seconds);return nil} catch {return "audio delay: \(error)"}
    }
    func handleChromeCommand(_ line:String, origin:StereoLookCommandOrigin?=nil) {
        guard let data=line.data(using:.utf8),let object=try? JSONSerialization.jsonObject(with:data) as? [String:Any],let command=object["command"] as? [Any],let name=command.first as? String else {return}
        func string(_ index:Int)->String? {guard command.indices.contains(index) else {return nil};return command[index] as? String}
        func number(_ index:Int)->Double? {guard command.indices.contains(index) else {return nil};if let n=command[index] as? NSNumber {return n.doubleValue};return Double(command[index] as? String ?? "")}
        switch name {
        case "cycle" where string(1)=="pause":togglePause()
        case "cycle" where string(1)=="mute":toggleMute()
        case "cycle" where string(1)=="fullscreen":setFullscreen(!(hostWindow?.fullscreen ?? false))
        case "cycle" where string(1)=="ontop":hostWindow?.setOnTop(window?.level != .floating)
        case "seek":
            guard let seconds=number(1),seconds.isFinite else {return}
            let mode=string(2) ?? "relative"
            let parts=mode.split(separator:"+",omittingEmptySubsequences:false).map(String.init)
            guard let kind=parts.first,parts.count<=2,
                  parts.count==1 || ["exact","keyframes"].contains(parts[1]) else {
                fail(Refusal.unsupportedCapability("seek requires a supported mode and known finite timeline"));return
            }
            guard let session else {return}
            switch kind {
            case "relative":
                // in2-140: the session resolves current + delta against its own playhead and clamps to
                // the timeline (SeekTarget.resolve); the last published timePos is not used.
                gateControlTask=Task {do {try await session.seek(bySeconds:seconds)} catch {fail(error)}}
            default:
                guard let target=Self.chromeSeekTarget(seconds:seconds,mode:mode,time:observed.timePos,duration:observed.duration) else {
                    fail(Refusal.unsupportedCapability("seek requires a supported mode and known finite timeline"));return
                }
                gateControlTask=Task {do {try await session.seek(toSeconds:target)} catch {fail(error)}}
            }
        case "set_property" where string(1)=="pause":
            guard command.count>2,let desired=command[2] as? Bool,let session else {return}
            gateControlTask=Task {do {try await session.setPaused(desired)} catch {fail(error)}}
        case "set_property" where string(1)=="mute":
            if command.count > 2, let desired = command[2] as? Bool { muted = desired; applyVolume() }
        case "set_property" where string(1)=="volume":
            if let value=number(2),value.isFinite {volume=Float(max(0,min(100,value))/100);applyVolume()}
        case "add" where string(1)=="volume":
            if let value=number(2),value.isFinite {volume=max(0,min(1,volume+Float(value/100)));applyVolume()}
        case "script-message-to" where string(1)=="gor_fit":
            switch string(2) {
            case "zoom":if let value=number(3) {hostWindow?.zoom(value)}
            case "move":if let x=number(3),let y=number(4) {hostWindow?.move(dx:x,dy:y)}
            case "hold":
                if let x=number(3),let y=number(4),let z=number(5),
                   x.isFinite,y.isFinite,z.isFinite {hostWindow?.hold(dx:x,dy:y,dz:z)}
            case "reset":hostWindow?.resetPicture()
            case "fit":hostWindow?.fit()
            default:fail(Refusal.unsupportedCapability("fit command"))
            }
        case "script-message-to" where string(1)=="vr180_look":
            /// NATIVE typed acceptance (Ops nativefeed contract): the
            /// existing VR180Controller dispatches arrive here through
            /// PPController.ipcCommand l.4378-4379. Typed parse +
            /// validated acceptance into the native input owner under
            /// the command's QUEUE-TIME origin; every refusal fails
            /// loud exactly like any other unsupported chrome command.
            /// Nothing is forwarded to an mpv path.
            switch StereoLookNativeCommands.parse(Array(command.dropFirst(2))) {
            case .success(let parsed):
                if let refusal = stereoLookNativeOwner.accept(parsed, origin: origin) {
                    fail(Refusal.unsupportedCapability("vr180_look: \(refusal)"))
                }
            case .failure(let refusal):
                fail(Refusal.unsupportedCapability("vr180_look: \(refusal)"))
            }
        case "set_property" where string(1)=="sub-visibility":
            let desired:Bool?=(command.count>2 ? (command[2] as? Bool ?? (string(2).map{$0=="yes"||$0=="true"})) : nil)
            guard let desired else {return}
            applySubtitleVisible(desired)
        case "cycle" where string(1)=="sub-visibility":applySubtitleVisible(!subtitleVisible)
        case "sub-add":
            if let path=string(1) {selectTextSubtitle(path:path)} else {fail(Refusal.unsupportedCapability("sub-add without path"))}
        case "cycle" where string(1)=="sub":cycleTextSubtitle(forward:string(2) != "down")
        case "cycle" where string(1)=="audio":cycleAudioTrack(forward:string(2) != "down")
        case "add" where string(1)=="chapter":navigateChapterMenu(delta:number(2))
        case "loadfile":if let path=string(1) {(NSApp.delegate as? AppDelegate)?.launchMPV(file:path)}
        case "stop":closeSession()
        case "quit","quit-watch-later":NSApp.terminate(nil)
        case "set_property" where string(1)=="audio-delay":
            if let value=number(2),let session {do {try session.setAudioDelay(seconds:value)} catch {fail(error)}}
        case "set_property" where string(1)=="sub-pos":
            if let value=number(2),let reason=applyChromeSubtitlePosition(value) {fail(Refusal.unsupportedCapability(reason))}
        case "set_property" where string(1)=="sub-delay":
            if let value=number(2),let session,let refusal=session.setSubtitleDelay(value,slot:.primary) {fail(Refusal.unsupportedCapability("subtitle delay: \(refusal)"))}
        case "set_property" where string(1)=="aid":
            if let value=number(2),value.rounded()==value {selectEmbeddedTrack(.audio,id:Int(value))}
            else {fail(Refusal.unsupportedCapability("set_property aid"))}
        case "set_property" where string(1)=="sid":
            if let value=number(2),value.rounded()==value {selectEmbeddedTrack(.sub,id:Int(value))}
            else if string(2)=="no" {applySubtitleVisible(false)}
            else {fail(Refusal.unsupportedCapability("set_property sid"))}
        case "keypress":
            /// KEYPRESS-PARITY slice 2: mpv default bindings whose gorav
            /// equivalent is already routed re-enter this same command path;
            /// every other key keeps the byte-identical loud refusal below.
            if let key=string(1),let translated=MPVDefaultKeymap.command(forKey:key) {handleChromeCommand(translated, origin:origin)}
            else {fail(Refusal.unsupportedCapability("keypress"))}
        default:
            let detail:String
            if name=="script-message-to" {detail="script "+(string(1) ?? "unknown")+" "+(string(2) ?? "unknown")}
            else if ["set_property","add","cycle","get_property"].contains(name) {detail=name+" "+(string(1) ?? "unknown")}
            else {detail=name}
            fail(Refusal.unsupportedCapability(String(detail.prefix(96))))
        }
    }
    // Resolve only against observed timeline values. Unknown is not zero.
    // The backend has no keyframe/exact distinction, but admits the standard
    // mpv precision flags without treating arbitrary substrings as modes.
    static func chromeSeekTarget(seconds:Double,mode:String,time:Double?,duration:Double?)->Double? {
        guard seconds.isFinite else {return nil}
        let parts=mode.split(separator:"+",omittingEmptySubsequences:false).map(String.init)
        guard let kind=parts.first,parts.count<=2,
              parts.count==1 || ["exact","keyframes"].contains(parts[1]) else {return nil}
        let target:Double
        switch kind {
        case "absolute":target=seconds
        case "relative":
            guard let time,time.isFinite,time>=0 else {return nil}
            target=time+seconds
        case "absolute-percent":
            guard let duration,duration.isFinite,duration>0 else {return nil}
            target=(seconds/100)*duration
        case "relative-percent":
            guard let time,time.isFinite,time>=0,let duration,duration.isFinite,duration>0 else {return nil}
            target=time+(seconds/100)*duration
        default:return nil
        }
        guard target.isFinite else {return nil}
        return max(0,target)
    }
    var pictureInPicture:Bool {hostWindow?.pictureInPicture ?? false}
    func setFullscreen(_ enabled: Bool) { hostWindow?.setFullscreen(enabled) }
    func setPiP(_ enabled: Bool) { hostWindow?.setPiP(enabled) }
    func snapPiP(to frame: NSRect) { hostWindow?.snapPiP(to: frame) }
    @objc private func togglePause() {
        guard let session else { fail(Refusal.missingSource); return }
        // native111 (observability): the toggle route leaves a typed trace.
        // native107's resume toggle completed with zero trace (no resumed/
        // failed event, no refusal print); the request line is printed
        // synchronously so a swallowed task is distinguishable from a
        // no-op, the outcome line records the states the toggle observed.
        print("[GOR-ENGINE] backend=gorav candidate=\(Self.candidate) togglePause requested")
        gateControlTask = Task {
            do {
                let before = session.lifecycleState
                try await session.togglePause()
                let after = session.lifecycleState
                print("[GOR-ENGINE] backend=gorav candidate=\(Self.candidate) togglePause \(before.rawValue) -> \(after.rawValue)")
            } catch { fail(error) }
        }
    }
    @objc private func seek() {
        guard let session, let value = Double(seekValue.stringValue), value.isFinite, value >= 0 else {
            fail(Refusal.unsupportedCapability("seek requires finite nonnegative seconds")); return
        }
        gateControlTask = Task { do { try await session.seek(toSeconds: value) } catch { fail(error) } }
    }
    @objc private func changeVolume(_ sender: NSSlider) {
        volume = sender.floatValue
        applyVolume()
    }
    @objc private func toggleMute() { muted.toggle(); applyVolume() }
    private func applyVolume() {
        // Chrome installs controls before the media session is ready. Retain
        // the latest requested value/mute intent, never call an unready sink.
        guard volumeSessionReady, let session else { return }
        // One transaction: remembered level and mute flag go to the session together
        // (setAudioState). Mute never travels as setVolume(0), so unmute restores the level.
        guard let outcome = session.setAudioState(level: volume, muted: muted), case .applied = outcome else {
            // Refused: roll the local cache back to the last ACCEPTED state, never assume it.
            if let accepted = session.acceptedAudioState { volume = accepted.rememberedLevel; muted = accepted.muted }
            fail(Refusal.unsupportedCapability("volume unavailable")); return
        }
        // Publish only after the real sink accepts. No IPC is sent by this ack.
        chrome?.acceptEmbeddedVolume(volume)
    }
    func closeSession() {
        postOpenFallback.cancel()
        beginCloseSession()
    }
    /// Fallback owns a different close intent from a user close. A user close
    /// before/during this await cancels the permit and cannot replay a file.
    func drainForPostOpenFallback(_ permit: GorAVPostOpenFallback) async -> Bool {
        guard permit === postOpenFallback, permit.beginDrain() else { return false }
        beginCloseSession()
        await gateCloseTask?.value
        await gateWindowCloseTask?.value
        return permit.drained(definitivelyClosed: gateCloseReport?.cleanShutdown == true)
    }
    private func beginCloseSession() {
        photonHUDTask?.cancel();photonHUDTask=nil;photonHUDRevision=nil
        chrome?.spineUI.clearPhotonHUD()
        volumeSessionReady = false
        identity = UUID()
        let opening = task
        task?.cancel()
        task = nil
        let previous = session
        // Native stereo-look input route teardown (Ops nativefeed
        // contract; narrow coexistence with the G5 close/barrier lane
        // approved conceptually 6:41:23): drop the provider (immediate
        // cached-state clear) and uninstall the owner BETWEEN binding
        // `previous` and clearing `session`, preserving the G5 first
        // gateWindowCloseTask and both awaits untouched.
        previous?.stereoProjectionRefusalHandler = nil
        previous?.stereoDistanceTraceHandler = nil
        previous?.removeStereoHostStateProvider()
        stereoLookNativeOwner.uninstall()
        resetNativeStereoEntry(origin: nil)
        session = nil
        preparedPlayback = nil
        previous?.fence()
        // Window reuse must await both media teardown and the actual UI fade
        // completion. Repeated close retains this first in-flight barrier.
        if gateWindowCloseTask == nil, let closingWindow = hostWindow {
            gateWindowCloseTask = Task { await closingWindow.closeAndWait() }
        }
        chrome?.embeddedCommand=nil
        chrome?.embeddedDelay=nil
        chrome?.stopEmbeddedCropWork()
        chrome?.embeddedSourceCrop=nil;chrome?.embeddedCropWindow=nil
        chrome?.embeddedSubtitleScale=nil
        chrome?.embeddedSubtitlePosition=nil
        observed = EngineObservedState()
        trackSurface = nil
        offeredTrackSurface = nil
        sourceURL = nil
        // close() performs the same teardown and returns the measured typed
        // report; a repeated close is a typed no-op report, never a hang.
        if let previous {
            gateCloseReport = nil
            gateCloseTask = Task {
                // A cancelled open may still own teardown. Await it first.
                await opening?.value
                var report = await previous.close()
                // The engine sets tornDown before its asynchronous leg drain.
                // alreadyClosed alone is not definitive closure evidence.
                let deadline = ContinuousClock.now.advanced(by: .seconds(10))
                while previous.lifecycleState != .closed, ContinuousClock.now < deadline {
                    try? await Task.sleep(nanoseconds: 20_000_000)
                }
                report.cleanShutdown = previous.lifecycleState == .closed
                gateCloseReport = report
            }
        }
        // A repeated close with session == nil must retain the in-flight task
        // and its eventual report instead of dropping the teardown barrier.
    }
    // Explicit native gate uses the actual UI action -> session route.
    // No alternative playback implementation or fabricated observations.
    var gateWindowVisible: Bool { window?.isVisible == true }
    func gateSnapshot() async -> EmbeddedSnapshot? { await session?.snapshot() }
    /// BB6: the session's own audio-absent status line ("audio unavailable: video-only"),
    /// nil when audio came up. The gate row reads THIS, never the empty admission array.
    var gateAudioStatus: String? { session?.audioStatus }
    func gateObservation(_ property: ObservationProperty) -> ObservationValue? {
        session?.observations.read(property)
    }
    func gatePauseAction() async { togglePause(); await gateControlTask?.value }
    func gateSeekAction(seconds: Double) async {
        seekValue.stringValue = String(seconds); seek(); await gateControlTask?.value
    }
    func gateCloseAction() async {
        closeSession()
        await gateCloseTask?.value
        await gateWindowCloseTask?.value
    }
    private func fail(_ error: Error) {
        guard !postOpenFallback.wasClaimed else { return }
        gateFailureCount += 1
        // Typed tokens only: never include a source URL, cookie or private path.
        status.stringValue = "gorav refused: \(error)"
        chrome?.spineUI.showMPVOSD("gorav unavailable: "+String(String(describing:error).prefix(160)),force:true)
        print("[GOR-ENGINE] backend=gorav refusal=\(error); no runtime replay on mpv")
    }
}

/// Narrow live-session adapter. It neither opens an idle session nor restarts
/// audio, and it never turns a past requested edit into a new future edit.
@MainActor
private final class GorAVLivePreparedAdapter: PreparedShotSessionBackend {
    private let session: GorAVEmbeddedSession
    private let source: URL
    private var adoptedID: UUID?
    private var audioBinding: UUID?
    init(session: GorAVEmbeddedSession, source: URL) {
        self.session = session; self.source = source
    }
    func applyPreparedShot(_ request: PreparedShotPlayback.Request) async throws -> PreparedShotPlayback.Receipt {
        guard request.sourceAudioURL == source, !request.rebaseStartTime,
              request.preserveRunningAudio, let epoch = session.preparedShotEpoch,
              request.filmTime.isFinite, request.filmTime >= 0,
              request.filmTime * 1_000_000 < Double(Int64.max) else {
            throw GorAVPlayerHost.Refusal.unsupportedCapability("prepared source context")
        }
        guard let now = await session.preparedShotFilmTime(), request.filmTime > now else {
            throw GorAVPlayerHost.Refusal.unsupportedCapability("prepared handoff requires a future boundary; no retiming")
        }
        let time = try RationalTime(value: Int64((request.filmTime * 1_000_000).rounded(.down)), timescale: 1_000_000)
        if request.operation == .adoptRunningSource {
            guard adoptedID == nil else { throw PreparedShotPlayback.Failure.receiptMismatch }
            let zero = try RationalTime(value: 0, timescale: 1)
            let initial = SourceRef(id: source.path, kind: .local, startOffset: zero)
            let adopted = try await session.prepare(PreparedShot(shotID: request.sessionID,
                video: initial, audio: initial, filmClockEpoch: epoch))
            guard adopted.shotID == request.sessionID, adopted.epoch == epoch,
                  adopted.audioBindingPreserved, let binding = adopted.audioBindingID else {
                throw PreparedShotPlayback.Failure.receiptMismatch
            }
            adoptedID = adopted.shotID; audioBinding = binding
        } else {
            guard adoptedID == request.sessionID else { throw PreparedShotPlayback.Failure.noSourceSession }
        }
        let committed: PreparedShotCommitReceipt
        do {
            committed = try await session.replaceVideoPreservingFilmPTS(at: time, path: request.videoURL.path)
        } catch {
            // Release only if no video handoff committed. Never stop working audio.
            if await session.abortUncommittedPreparation() == .released {
                adoptedID = nil; audioBinding = nil
            }
            throw error
        }
        guard committed.shotID == request.sessionID, committed.epoch == epoch,
              committed.audioBindingID == audioBinding, committed.audioBindingPreserved,
              committed.committedAt == time else { throw PreparedShotPlayback.Failure.receiptMismatch }
        return PreparedShotPlayback.Receipt(sessionID: committed.shotID,
            operationID: request.operationID, videoURL: request.videoURL,
            sourceAudioURL: source, requestedFilmTime: request.filmTime,
            committedFilmTime: Double(committed.committedAt.value) / Double(committed.committedAt.timescale),
            rebased: false, preservedRunningAudio: committed.audioBindingPreserved)
    }
}

// MARK: - 199dn 5B native stereo bridge
// App-owned values (Stereo station) <-> package types. Lives here because this file already
// carries the gorav imports; no station file outside Engine imports a GorAV module.
@MainActor
private enum NativeStereoBridge {
    static func evidence(_ r: NativeStereoEntryReceipt) -> StereoLookNativeEntryEvidence {
        let f = r.evidence
        return StereoLookNativeEntryEvidence(
            originalMediaID: r.originalMediaID, playbackMediaID: r.playbackMediaID, prepared: r.prepared,
            sourceID: f.identity.sourceID, inventorySession: f.identity.session,
            inventoryRevision: f.identity.revision, presentationEpoch: f.identity.presentationEpoch,
            selectedVideoIndex: f.selectedVideoIndex,
            uncroppedWidth: f.uncroppedWidth, uncroppedHeight: f.uncroppedHeight,
            pixelAspect: f.pixelAspect, pixelAspectOrigin: f.pixelAspectOrigin?.rawValue,
            attachedPicture: f.attachedPicture)
    }

    static func sample(_ c: StereoLookPullContext) -> StereoLookPullSample {
        StereoLookPullSample(widthPx: c.widthPx, heightPx: c.heightPx, displayID: c.displayID, mmPerPx: c.mmPerPx)
    }

    /// nil unless the live session still vouches for the receipt: the capability is withheld, never defaulted.
    static func admission(_ a: StereoLookRestrictedAdmission, session: GorAVEmbeddedSession,
                          receipt: NativeStereoEntryReceipt) -> StereoLookRestrictedProjectionAdmission? {
        StereoLookNativeBridge.restrictedAdmission(
            session: session, receipt: receipt,
            admissionID: a.admissionID, originSession: a.session, source: a.source,
            sourceGeneration: a.sourceGeneration, acceptanceEpoch: a.acceptanceEpoch,
            acceptedStoreRevision: a.acceptedStoreRevision,
            sourceFormat: a.sourceFormat == .vr180TB ? .vr180TB : .vr180SBS)
    }

    static func hostInput(_ v: StereoLookNativeInputValues, session: GorAVEmbeddedSession,
                          receipt: NativeStereoEntryReceipt) -> StereoLookHostInput {
        let s = v.session, c = v.controls, g = v.geometry, t = v.tune, d = v.distanceTrace
        return StereoLookHostInput(
            state: StereoLookHostState(
                session: StereoLookSession(enabled: s.enabled, toolsActive: s.toolsActive,
                    layout: s.layout, flatSbs: s.flatSbs, flatMono: s.flatMono, flatPack: s.flatPack,
                    pkConv: s.pkConv, pkZoom: s.pkZoom, pkSoft: s.pkSoft, d3Gain: s.d3Gain),
                controls: StereoLookControls(yaw: c.yaw, pitch: c.pitch, fov: c.fov, roll: c.roll,
                    manualYaw: c.manualYaw, manualPitch: c.manualPitch, manualFov: c.manualFov,
                    manualRoll: c.manualRoll, headX: c.headX, headY: c.headY, headZ: c.headZ,
                    baseIpd: c.baseIpd, ipdNudge: c.ipdNudge, appliedIpdBase: c.appliedIpdBase,
                    nativeRawRoll: c.nativeRawRoll, swapEyes: c.swapEyes, crossEye: c.crossEye,
                    calibration: c.calibration),
                geometry: StereoLookGeometry(eyeAspect: g.eyeAspect, sourceX: g.sourceX,
                    sourceY: g.sourceY, sourceW: g.sourceW, sourceH: g.sourceH),
                tune: StereoLookTune(parallaxStrength: t.parallaxStrength,
                    parallaxDisparity: t.parallaxDisparity)),
            session: v.hostSession, source: v.source, acceptanceEpoch: v.acceptanceEpoch,
            withheldLanes: v.withheldLanes, policyConstantLanes: v.policyConstantLanes,
            sourceGeneration: v.sourceGeneration,
            restrictedProjectionAdmission: v.restrictedAdmission.flatMap { admission($0, session: session, receipt: receipt) },
            distanceTrace: StereoLookDistanceTrace(distanceMM: d.distanceMM, sTodayMM: d.sTodayMM,
                sRequestedMM: d.sRequestedMM, sCapMM: d.sCapMM, sTotalMM: d.sTotalMM,
                offsetMM: d.offsetMM, ipdEffMM: d.ipdEffMM, capped: d.capped,
                infeasible: d.infeasible, capMet: d.capMet, reason: d.reason,
                mmPerPx: d.mmPerPx, mmPerPxSource: d.mmPerPxSource,
                eyeWidthMM: d.eyeWidthMM, halfWidthMM: d.halfWidthMM,
                baseIpdRaw: d.baseIpdRaw, appliedIpdBase: d.appliedIpdBase))
    }
}

// MARK: - GorAVHostWindow.swift

// Owned only by the gorav integration backend. Never attach to or search for mpv.
// Retain for the session lifetime; supply the renderer as contentView and upload
// onTransform to the session's typed fit parameter block (zoom is log2 scale).
@MainActor
final class GorAVHostWindow: NSObject, NSWindowDelegate {
    var onClose: (() -> Void)?
    var onCropInterruption:(()->Void)?
    private var cropFrameOwned=false
    let window: NSWindow
    private var motion = GorAVHostMotion()
    private let onTransform: (GorAVHostTransform) -> Void
    private var timer: Timer?
    private var keyMonitor: Any?
    private var flagsMonitor: Any?
    private var placedInitialFrame = false
    private var videoSize = NSSize(width: 16, height: 9)
    private var aspect = NSSize(width: 16, height: 9)
    private var transition = false
    private var applyingFrame = false
    private var keepAspect = true
    private var restorePiPFrame: NSRect?
    private var restorePiPLevel: NSWindow.Level?
    //  Owner 2026-12-11: a PiP request made in fullscreen runs AFTER the exit, on
    //  the restored windowed frame, as one motion — exit, shrink, then the PiP
    //  corner. Queued here, consumed in windowDidExitFullScreen.
    private var pendingPiP: Bool?
    private var heldKeys = Set<UInt16>()

    init(contentView: NSView, playerWindow:NSWindow?=nil, onTransform: @escaping (GorAVHostTransform) -> Void) {
        self.onTransform = onTransform
        // An engine swap preserves the player's actual chrome object and frame.
        // A cold gorav launch uses the same borderless constructor as mpv.
        let frame=Self.initialPlayerFrame(screen:NSScreen.main?.visibleFrame)
        window = playerWindow ?? DraggableOverlayWindow.playerWindow(frame:frame)
        placedInitialFrame = playerWindow != nil
        super.init()
        window.styleMask = [.borderless]
        window.backgroundColor = .black
        window.isOpaque = true
        window.hasShadow = false
        window.level = .normal
        contentView.frame=NSRect(origin:.zero,size:window.contentRect(forFrameRect:window.frame).size)
        window.isReleasedWhenClosed = false
        window.collectionBehavior.insert(.fullScreenPrimary)
        window.contentView = contentView
        window.delegate = self
        window.contentAspectRatio = aspect
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self, event.window === self.window else { return event }
            return self.handleKey(event) ? nil : event
        }
        flagsMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            if !event.modifierFlags.contains([.function, .shift]) { self?.releaseKeys() }
            return event
        }
    }

    static func initialPlayerFrame(screen:NSRect?)->NSRect {
        guard let area=screen,area.width.isFinite,area.height.isFinite,area.width>=160,area.height>=90 else {
            return NSRect(x:0,y:0,width:640,height:360)
        }
        let width=min(area.width,max(160,area.width*0.4))
        let height=min(area.height*0.9,max(90,width*9/16))
        return NSRect(x:area.midX-width/2,y:area.midY-height/2,width:width,height:height)
    }

    private var panelFadeStarted = false
    private var panelFadeFinished = false
    private var panelFadeCompletions: [() -> Void] = []
    private var programmaticCloseRequested = false
    private var closeFinalized = false
    private var closeNotified = false
    private var windowCloseObserved = false
    private var closeCompletions: [() -> Void] = []
    private static let ownedPanelFadeDuration: TimeInterval = 0.77
    // A fade that is genuinely running finishes at ownedPanelFadeDuration. The
    // margin is the headroom a session with no compositing gets before the
    // deadline takes over, so a slow-but-running animation is never cut short.
    private static let ownedPanelFadeDeadlineMargin: TimeInterval = 1.0
    private func afterOwnedPanelFade(_ completion: @escaping () -> Void) {
        if panelFadeFinished { completion(); return }
        panelFadeCompletions.append(completion)
        guard !panelFadeStarted else { return }
        panelFadeStarted = true
        // One-shot: the animation's completion and the deadline both call
        // finish, and whichever arrives second is a no-op. A double resume
        // would be worse than the hang this replaces.
        var finished = false
        let finish: () -> Void = { [self] in
            precondition(Thread.isMainThread)
            guard !finished else { return }
            finished = true
            panelFadeFinished = true
            let pending = panelFadeCompletions
            panelFadeCompletions.removeAll()
            for done in pending { done() }
        }
        // The deadline is elapsed time measured from the start of the fade, not
        // a timer racing the animation: a healthy fade calls finish at
        // ownedPanelFadeDuration and clears `finished`, so this fires only when
        // the animation's completion never ran. That is the session where the
        // window does not composite: there quit otherwise hangs forever, and
        // panelFadeStarted poisons every later close. It rides the main queue,
        // the same queue the fade and its completion run on.
        DispatchQueue.main.asyncAfter(
            deadline: .now() + Self.ownedPanelFadeDuration + Self.ownedPanelFadeDeadlineMargin
        ) { finish() }
        GORInputPanel.fadePanelsOwned(by: window, duration: Self.ownedPanelFadeDuration) { finish() }
    }
    private func stopCloseInputs() {
        motion.releaseHold(immediate: true); heldKeys.removeAll(); stopTimer()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor); self.keyMonitor = nil }
        if let flagsMonitor { NSEvent.removeMonitor(flagsMonitor); self.flagsMonitor = nil }
    }
    private func drainCloseCompletions() {
        let pending = closeCompletions
        closeCompletions.removeAll()
        for done in pending { done() }
    }
    private func finalizeClose(notify: Bool) {
        if !closeFinalized {
            closeFinalized = true
            stopCloseInputs()
        }
        if notify, !closeNotified {
            closeNotified = true
            onClose?()
        }
        // Every terminal path, including a raw-close callback that arrived
        // before a programmatic waiter, resolves all already-joined waiters.
        drainCloseCompletions()
    }
    // Backend teardown preserves the panel fade before unbinding the delegate.
    // Reentry and a concurrent user-close request share the same completion.
    func close(completion: @escaping () -> Void = {}) {
        if closeFinalized { completion(); return }
        closeCompletions.append(completion)
        guard !programmaticCloseRequested else { return }
        programmaticCloseRequested = true
        afterOwnedPanelFade { [self] in
            if !closeFinalized {
                closeFinalized = true
                stopCloseInputs()
                if !windowCloseObserved {
                    window.delegate = nil
                    window.close()
                }
            }
            finalizeClose(notify: false)
        }
    }
    func closeAndWait() async {
        await withCheckedContinuation { continuation in
            close { continuation.resume() }
        }
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender === window else { return false }
        if panelFadeFinished { return !programmaticCloseRequested }
        if !panelFadeStarted {
            afterOwnedPanelFade { [self] in
                guard !programmaticCloseRequested, !closeFinalized else { return }
                window.performClose(nil)
            }
        }
        return false
    }

    // Call after effective display dimensions (pixel aspect and rotation applied) arrive.
    // A new file never repositions a window the user has already placed.
    func open(videoWidth: Double, height: Double) {
        guard videoWidth.isFinite, height.isFinite, videoWidth > 0, height > 0 else { return }
        motion.cancelFrame(); motion.newPlayback(); releaseKeys()
        videoSize = NSSize(width: videoWidth, height: height); aspect = videoSize
        restoreAspect()
        if !placedInitialFrame, !fullscreen, !motion.isPiP, let target = proposedFrame() {
            apply(target); placedInitialFrame = true
        }
        onTransform(motion.transform)
    }

    func show() {
        window.makeKeyAndOrderFront(nil)
    }
    var fullscreen: Bool { window.styleMask.contains(.fullScreen) }
    var pictureInPicture: Bool { motion.isPiP }

    // Explicit fit/rotate/crop actions may resize; delayed metadata must call open, not fit.
    func fit(videoWidth: Double? = nil, height: Double? = nil) {
        if let w = videoWidth, let h = height, w.isFinite, h.isFinite, w > 0, h > 0 {
            videoSize = NSSize(width: w, height: h); aspect = videoSize
        }
        guard !transition, !fullscreen, !motion.isPiP, let target = proposedFrame() else { return }
        motion.animateFrame(from: rect(window.frame), to: rect(target))
        window.contentResizeIncrements = NSSize(width: 1, height: 1)
        startTimer()
    }

    // Crop controller supplies each frame on its shared source/window phase.
    // Do not start a second host spring or let aspect locking jump to the endpoint.
    @discardableResult
    func applyCropFrame(_ frame:NSRect,aspect value:Double,finished:Bool)->Bool {
        guard value.isFinite,value>0,frame.width>0,frame.height>0,
              [frame.minX,frame.minY,frame.width,frame.height].allSatisfy({$0.isFinite}) else{return false}
        aspect=NSSize(width:value,height:1)
        guard !transition,!fullscreen,!motion.isPiP else{return true}
        motion.cancelFrame();cropFrameOwned = !finished
        window.contentResizeIncrements=NSSize(width:1,height:1)
        apply(frame)
        if finished {restoreAspect()}
        return true
    }

    func setKeepAspect(_ enabled: Bool) { keepAspect = enabled; restoreAspect() }
    func setFullscreen(_ enabled: Bool) {
        guard !transition, enabled != fullscreen else { return }
        if motion.isPiP { setPiP(false) }
        motion.cancelFrame(); releaseKeys(); restoreAspect()
        transition = true; window.toggleFullScreen(nil)
    }
    func setPiP(_ active: Bool) {
        //  Every refusal says why: this used to return without a word in fullscreen
        //  (owner 2026-12-11: the PiP shortcut did nothing while fullscreen).
        if transition {
            print("[PIP] refused: window transition in progress active=\(active)")
            return
        }
        if active == motion.isPiP {
            print("[PIP] refused: already \(active ? "in PiP" : "windowed")")
            return
        }
        if fullscreen {
            //  Leave fullscreen first; the request runs from windowDidExitFullScreen
            //  once the windowed frame has landed, so the exit and the PiP move are
            //  one motion instead of a jump out of fullscreen.
            print("[PIP] queued: leaving fullscreen first active=\(active)")
            pendingPiP = active
            setFullscreen(false)
            return
        }
        motion.cancelFrame(); releaseKeys()
        motion.setPiP(active)
        if active {
            restorePiPFrame = window.frame; restorePiPLevel = window.level
            window.level = .floating
            window.collectionBehavior.remove(.fullScreenPrimary)
            window.collectionBehavior.insert(.fullScreenNone)
            if let screen = window.screen ?? NSScreen.main {
                let area = screen.visibleFrame
                let ratio = videoSize.width / videoSize.height
                var w = min(area.width * 0.3, 480.0), h: CGFloat
                h = w / ratio
                if h > area.height * 0.4 { h = area.height * 0.4; w = h * ratio }
                animatePiPEntry(to: NSRect(x: area.maxX - w - 16, y: area.minY + 16, width: w, height: h))
            }
        } else {
            window.level = restorePiPLevel ?? .normal
            window.collectionBehavior.remove(.fullScreenNone)
            window.collectionBehavior.insert(.fullScreenPrimary)
            if let saved = restorePiPFrame { apply(saved) }
            restorePiPFrame = nil; restorePiPLevel = nil
        }
        restoreAspect(); onTransform(motion.transform)
    }
    // Corner-snap an active embedded PiP window; same transform discipline as setPiP.
    func snapPiP(to frame: NSRect) {
        guard motion.isPiP, !transition, !fullscreen else { return }
        motion.cancelFrame(); releaseKeys()
        apply(frame)
    }
    func setOnTop(_ active: Bool) {
        if motion.isPiP { restorePiPLevel = active ? .floating : .normal }
        else { window.level = active ? .floating : .normal }
    }
    func move(dx: Double, dy: Double) { motion.nudge(dx: dx, dy: dy); startTimer() }
    func zoom(_ direction: Double) { motion.nudge(dz: direction); startTimer() }
    func resetPicture() { releaseKeys(); motion.reset(); startTimer() }
    // External crop/reset wins over in-flight picture motion.
    func adoptTransform(_ value: GorAVHostTransform) { motion.adopt(value); onTransform(motion.transform) }
    func hold(dx: Double, dy: Double, dz: Double) {
        motion.hold(dx: dx, dy: dy, dz: dz, now: ProcessInfo.processInfo.systemUptime); startTimer()
    }

    private func proposedFrame() -> NSRect? {
        guard let screen = window.screen ?? NSScreen.main else { return nil }
        let c = window.contentRect(forFrameRect: window.frame)
        let area = rect(screen.visibleFrame)
        guard let result = GorAVHostFit.frame(videoWidth: videoSize.width, videoHeight: videoSize.height,
            usable: area, chromeWidth: window.frame.width - c.width, chromeTop: window.frame.height - c.height) else { return nil }
        return nsrect(result)
    }
    private func rect(_ r: NSRect) -> GorAVHostRect {
        GorAVHostRect(x: r.minX, y: r.minY, width: r.width, height: r.height)
    }
    private func nsrect(_ r: GorAVHostRect) -> NSRect { NSRect(x: r.x, y: r.y, width: r.width, height: r.height) }
    private func apply(_ frame: NSRect) {
        guard !transition, !fullscreen else { return }
        applyingFrame = true
        window.setFrame(frame, display: true, animate: false)
        applyingFrame = false
    }
    //  Consume a PiP request queued in fullscreen. Drops it with one line if the
    //  window is still fullscreen or in a transition when the turn comes.
    private func runPendingPiP() {
        guard let wanted = pendingPiP else { return }
        pendingPiP = nil
        if transition || fullscreen {
            print("[PIP] pending request dropped: fullscreen=\(fullscreen) transition=\(transition) active=\(wanted)")
            return
        }
        print("[PIP] pending request runs active=\(wanted)")
        setPiP(wanted)
    }
    //  PiP entry rides the host's own critically damped frame spring (HostSpring,
    //  omega 16), the same curve fit() and the crop hand-off use — not a stock
    //  ease. It starts from the frame the window holds right now, which after a
    //  fullscreen exit is the restored windowed frame, so exit, shrink and the PiP
    //  corner read as one motion with no dwell frame in between.
    private func animatePiPEntry(to target: NSRect) {
        if transition || fullscreen {
            print("[PIP] entry not animated: fullscreen=\(fullscreen) transition=\(transition)")
            return
        }
        motion.animateFrame(from: rect(window.frame), to: rect(target))
        window.contentResizeIncrements = NSSize(width: 1, height: 1)
        startTimer()
    }
    private func restoreAspect() {
        if cropFrameOwned {return}
        // Clear aspect locking while the frame spring owns the size. Restore the
        // latest requested lock once settled, cancelled or entering fullscreen.
        if keepAspect && !motion.frameMoving { window.contentAspectRatio = aspect }
        else { window.contentResizeIncrements = NSSize(width: 1, height: 1) }
    }
    private func startTimer() {
        guard timer == nil else { return }
        motion.tick(now: ProcessInfo.processInfo.systemUptime)
        let t = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in
            // Timer is installed only on the main run loop.
            MainActor.assumeIsolated { self?.tick() }
        }
        timer = t; RunLoop.main.add(t, forMode: .common)
    }
    private func stopTimer() { timer?.invalidate(); timer = nil }
    private func tick() {
        let old = motion.transform
        motion.tick(now: ProcessInfo.processInfo.systemUptime)
        if !transition, !fullscreen, let frame = motion.frame { apply(nsrect(frame)) }
        if motion.transform != old { onTransform(motion.transform) }
        if !motion.frameMoving { motion.cancelFrame(); restoreAspect() }
        if !motion.busy { stopTimer() }
    }
    // The one owner of fn+shift hold while the gorav host is the active engine. InputController calls this same
    // predicate to pass the WHOLE event through (monitor and view fallback), so the two can never disagree.
    // Admission matches the mpv route: shift and fn, no command/option/control; a plain arrow counts only while
    // fn is physically down (arrows always carry .function); Home/End/PageUp/PageDown (115/119/116/121) and the
    // physical comma/period keys (43/47) count by key code.
    nonisolated static func holdKeyAdmitted(keyCode: UInt16, flags: NSEvent.ModifierFlags, physicalFnDown: Bool) -> Bool {
        let mods = flags.intersection([.command, .shift, .option, .control, .function])
        guard mods.contains(.shift), mods.contains(.function),
              !mods.contains(.command), !mods.contains(.option), !mods.contains(.control) else { return false }
        switch keyCode {
        case 43, 47, 115, 119, 116, 121: return true
        case 123, 124, 125, 126: return physicalFnDown
        default: return false
        }
    }
    private func handleKey(_ event: NSEvent) -> Bool {
        let keys: Set<UInt16> = [123, 124, 125, 126, 43, 47, 115, 119, 116, 121]
        guard keys.contains(event.keyCode) else { return false }
        if event.type == .keyUp {
            guard heldKeys.remove(event.keyCode) != nil else { return false }
        } else {
            guard Self.holdKeyAdmitted(keyCode: event.keyCode, flags: event.modifierFlags,
                                       physicalFnDown: CGEventSource.flagsState(.combinedSessionState).contains(.maskSecondaryFn))
            else { return false }
            heldKeys.insert(event.keyCode)
        }
        // Existing host directions are kept: left/right x, up/down y, period/comma z. The navigation keys share
        // the arrow direction. The rendered direction of y and z is unverified against the mpv route.
        hold(dx: (!heldKeys.isDisjoint(with: [124, 119]) ? 1 : 0) - (!heldKeys.isDisjoint(with: [123, 115]) ? 1 : 0),
             dy: (!heldKeys.isDisjoint(with: [126, 116]) ? 1 : 0) - (!heldKeys.isDisjoint(with: [125, 121]) ? 1 : 0),
             dz: (heldKeys.contains(47) ? 1 : 0) - (heldKeys.contains(43) ? 1 : 0))
        return true
    }
    private func releaseKeys() {
        heldKeys.removeAll(); motion.releaseHold()
        if motion.busy { startTimer() }
    }
    func windowWillStartLiveResize(_ notification: Notification) {
        cropFrameOwned=false;onCropInterruption?()
        placedInitialFrame = true; motion.cancelFrame(); restoreAspect()
    }
    func windowWillMove(_ notification: Notification) {
        if !applyingFrame { cropFrameOwned=false;onCropInterruption?();placedInitialFrame = true; motion.cancelFrame(); restoreAspect() }
    }
    func windowDidResignKey(_ notification: Notification) { releaseKeys() }
    func windowWillClose(_ notification: Notification) {
        guard (notification.object as? NSWindow) === window else { return }
        windowCloseObserved = true
        // Direct NSWindow.close can bypass windowShouldClose. Still finish
        // owned panels before notifying teardown, with one completion only.
        afterOwnedPanelFade { [self] in
            finalizeClose(notify: true)
        }
    }
    func windowWillEnterFullScreen(_ notification: Notification) {
        cropFrameOwned=false;onCropInterruption?()
        transition = true; motion.cancelFrame(); releaseKeys(); restoreAspect()
    }
    func windowDidEnterFullScreen(_ notification: Notification) { transition = false }
    func windowWillExitFullScreen(_ notification: Notification) {
        transition = true; motion.cancelFrame(); releaseKeys()
    }
    func windowDidExitFullScreen(_ notification: Notification) {
        transition = false; restoreAspect()
        //  AppKit has just put the window back on its pre-fullscreen frame. The PiP
        //  request waits one run-loop turn so the frame spring starts from that
        //  frame, not from the fullscreen one (owner 2026-12-11: "smooth olmali").
        if pendingPiP != nil {
            DispatchQueue.main.async { [weak self] in self?.runPendingPiP() }
        }
    }
    func windowDidFailToEnterFullScreen(_ window: NSWindow) {
        transition = false; restoreAspect()
        //  A queued PiP request must not outlive the failure and fire on some later
        //  exit: clear it here, with one line.
        if pendingPiP != nil {
            print("[PIP] pending request dropped: fullscreen enter failed active=\(pendingPiP!)")
            pendingPiP = nil
        }
    }
    func windowDidFailToExitFullScreen(_ window: NSWindow) {
        transition = false; restoreAspect()
        //  Same rule on a failed exit: the request does not stay queued.
        if pendingPiP != nil {
            print("[PIP] pending request dropped: fullscreen exit failed active=\(pendingPiP!)")
            pendingPiP = nil
        }
    }
}

// MARK: - GorAVHostMotion.swift

// Ported from gor-fit.lua at d8b677b. Points throughout; no mpv properties or IPC.
struct GorAVHostRect: Equatable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var valid: Bool { [x, y, width, height].allSatisfy(\.isFinite) && width > 0 && height > 0 }
}

struct GorAVHostTransform: Equatable {
    var panX = 0.0
    var panY = 0.0
    // Log2 zoom, matching video-zoom. Presenter scale is pow(2, zoom).
    var zoom = 0.0
}

struct GorAVHostFit {
    // Usable screen coordinates in AppKit's bottom-left origin.
    static func frame(videoWidth: Double, videoHeight: Double, usable: GorAVHostRect,
                      chromeWidth: Double = 0, chromeTop: Double = 0) -> GorAVHostRect? {
        guard usable.valid, videoWidth.isFinite, videoHeight.isFinite,
              videoWidth > 0, videoHeight > 0, chromeWidth.isFinite, chromeTop.isFinite,
              chromeWidth >= 0, chromeTop >= 0 else { return nil }
        let pw: Double, ph: Double
        if videoWidth >= videoHeight {
            pw = max(1, floor(usable.width * 0.4 * max(1, sqrt(videoWidth / 1280))))
            ph = max(1, floor(pw * videoHeight / videoWidth))
        } else {
            ph = max(1, floor(usable.height * 0.9))
            pw = max(1, floor(ph * videoWidth / videoHeight))
        }
        var w = pw + chromeWidth, h = ph + chromeTop
        let scale = min(1, min(floor(usable.width) / w, floor(usable.height) / h))
        w = floor(w * scale); h = floor(h * scale)
        guard w.isFinite, h.isFinite, w >= 160, h >= 90,
              w > chromeWidth, h > chromeTop else { return nil }
        return GorAVHostRect(x: usable.x + floor((usable.width - w) / 2),
                             y: usable.y + floor((usable.height - h) / 2), width: w, height: h)
    }
}

private struct HostSpring {
    var value: Double
    var velocity = 0.0
    var target: Double
    var omega: Double
    var epsilon: Double
    var moving: Bool { value != target || velocity != 0 }
    mutating func retarget(_ next: Double) {
        guard next.isFinite else { return }
        target = next
        let d = value - target
        if d > 0 { velocity = max(velocity, -omega * d) }
        else if d < 0 { velocity = min(velocity, -omega * d) }
        else { velocity = 0 }
    }
    mutating func step(_ dt: Double) {
        let d = value - target, b = velocity + omega * d, e = exp(-omega * dt)
        let nd = (d + b * dt) * e
        velocity = (velocity - omega * b * dt) * e
        value = target + nd
        if abs(nd) < epsilon && abs(velocity) < epsilon * (omega == 16 ? 12 : 8) {
            value = target; velocity = 0
        }
    }
}

// Value state is testable without AppKit. The host supplies one monotonic clock.
struct GorAVHostMotion {
    private var frameSprings: [HostSpring] = []
    private var picture: [HostSpring] = [
        HostSpring(value: 0, target: 0, omega: 20, epsilon: 0.0005),
        HostSpring(value: 0, target: 0, omega: 20, epsilon: 0.0005),
        HostSpring(value: 0, target: 0, omega: 20, epsilon: 0.003)]
    private var holdVelocity = [0.0, 0, 0]
    private var directions = [0.0, 0, 0]
    private var holdAt: Double?
    private var lastTime: Double?
    private var suspendedZoom: Double?
    private(set) var isPiP = false
    var transform: GorAVHostTransform {
        GorAVHostTransform(panX: picture[0].value, panY: picture[1].value, zoom: picture[2].value)
    }
    var frame: GorAVHostRect? {
        guard frameSprings.count == 4 else { return nil }
        let p = frameSprings.map { $0.value }
        return GorAVHostRect(x: p[0], y: p[1], width: p[2], height: p[3])
    }
    var frameMoving: Bool { frameSprings.contains { $0.moving } }
    var busy: Bool { frameMoving || picture.contains { $0.moving } ||
        directions.contains { $0 != 0 } || holdVelocity.contains { $0 != 0 } }

    mutating func animateFrame(from: GorAVHostRect, to: GorAVHostRect) {
        guard from.valid, to.valid else { return }
        let a = [from.x, from.y, from.width, from.height]
        let b = [to.x, to.y, to.width, to.height]
        if frameSprings.isEmpty { frameSprings = a.map { HostSpring(value: $0, target: $0, omega: 16, epsilon: 0.5) } }
        for i in 0..<4 { frameSprings[i].retarget(b[i]) }
    }
    mutating func cancelFrame() { frameSprings.removeAll() }
    mutating func adopt(_ value: GorAVHostTransform) {
        guard [value.panX, value.panY, value.zoom].allSatisfy(\.isFinite) else { return }
        let a = [value.panX, value.panY, isPiP ? max(0, value.zoom) : value.zoom]
        for i in 0..<3 { picture[i].value = a[i]; picture[i].target = a[i]; picture[i].velocity = 0 }
        holdVelocity = [0, 0, 0]; directions = [0, 0, 0]; holdAt = nil
    }
    mutating func nudge(dx: Double = 0, dy: Double = 0, dz: Double = 0) {
        guard [dx, dy, dz].allSatisfy(\.isFinite) else { return }
        releaseHold(immediate: true)
        for (i, delta) in [dx * 0.05, dy * 0.05, dz * 0.1].enumerated() where delta != 0 {
            let lead = i == 2 ? 0.15 : 0.075
            var target = min(picture[i].value + lead, max(picture[i].value - lead, picture[i].target + delta))
            if i == 2 && isPiP { target = max(0, target) }
            picture[i].retarget(target)
        }
    }
    mutating func hold(dx: Double, dy: Double, dz: Double, now: Double) {
        guard now.isFinite, [dx, dy, dz].allSatisfy(\.isFinite),
              lastTime == nil || now >= lastTime!, holdAt == nil || now >= holdAt! else { return }
        directions = [dx, dy, dz].map { max(-1, min(1, $0)) }; holdAt = now
        if directions.contains(where: { $0 != 0 }) {
            for i in 0..<3 { picture[i].target = picture[i].value; picture[i].velocity = 0 }
        }
    }
    mutating func releaseHold(immediate: Bool = false) {
        directions = [0, 0, 0]; holdAt = nil
        if immediate { holdVelocity = [0, 0, 0] }
    }
    mutating func reset() {
        suspendedZoom = nil; releaseHold(immediate: true)
        for i in 0..<3 { picture[i].retarget(0) }
    }
    mutating func setPiP(_ active: Bool) {
        guard active != isPiP else { return }
        isPiP = active
        if active {
            suspendedZoom = picture[2].target
            setZoomImmediately(max(0, suspendedZoom!))
        } else if let saved = suspendedZoom {
            setZoomImmediately(saved); suspendedZoom = nil
        }
    }
    // Source replacement keeps the owner's frame but never inherits suspended old-file zoom.
    mutating func newPlayback() {
        suspendedZoom = nil; releaseHold(immediate: true)
        picture[2].target = picture[2].value; picture[2].velocity = 0
        if isPiP { suspendedZoom = picture[2].value; setZoomImmediately(max(0, picture[2].value)) }
    }
    private mutating func setZoomImmediately(_ value: Double) {
        picture[2].value = value; picture[2].target = value; picture[2].velocity = 0
        holdVelocity[2] = 0; directions[2] = 0
    }
    mutating func tick(now: Double) {
        guard now.isFinite else { return }
        guard let previous = lastTime else { lastTime = now; return }
        guard now >= previous else { return }
        lastTime = now
        let dt = min(0.05, now - previous)
        for i in frameSprings.indices { frameSprings[i].step(dt) }
        if holdAt == nil || now - holdAt! > 0.6 { directions = [0, 0, 0] }
        let k = 1 - exp(-dt / 0.045)
        for i in 0..<3 {
            if directions[i] != 0 || holdVelocity[i] != 0 {
                holdVelocity[i] += (directions[i] * (i == 2 ? 1 : 0.6) - holdVelocity[i]) * k
                if directions[i] == 0 && abs(holdVelocity[i]) < picture[i].epsilon * 4 { holdVelocity[i] = 0 }
                let lo = i == 2 ? (isPiP ? 0.0 : -1.0) : -1.5, hi = i == 2 ? 4.0 : 1.5
                let next = picture[i].value + holdVelocity[i] * dt
                picture[i].value = max(lo, min(hi, next))
                if next < lo || next > hi { holdVelocity[i] = 0 }
                picture[i].target = picture[i].value; picture[i].velocity = 0
            } else { picture[i].step(dt) }
        }
    }
}

// MARK: - GorAVLocalOffer.swift

// ================================================================
//  GorAVLocalOffer.swift - per-file gorav offer for local media (arch-196t r3)
//  Owns: probing a local file with ffprobe and evaluating the exact same
//  DemuxerPolicy the gorav engine applies, so the owner's HUD reason is the
//  engine's own verdict ("gorav: <reason> -> mpv", never a refusal dialog).
//  A refusal or a probe failure never blocks playback: the caller plays the
//  same file on mpv in the same window at once.
//  The offer never decides from filename or container sniffing alone
//  (DemuxerPolicy contract); the ffprobe stream inventory mirrors the
//  engine's avformat_find_stream_info counting in FFmpegSoftwareDecoder.swift
//  (video/audio counted by codec type, first video/audio codec named, every
//  remaining stream type counted as other).
// ================================================================

enum GorAVLocalOffer {
    enum Outcome: Equatable {
        /// The engine's policy would take the file; the in-window gorav host
        /// rides the integrator's playback-path item, so today the caller
        /// still falls back to mpv with this detail in the HUD reason.
        case admitted(String)
        /// The engine's own DemuxerPolicy rejection, with the facts that decided it.
        case refused(RefusalReport)
        /// ffprobe missing/failed; mpv plays, the offer never blocks it. Carries every path tried.
        case probeUnavailable(String, tried: [String])
    }

    /// One refusal, reduced to the fields a log line can carry. `rule` is a stable token; `sentence`
    /// is the policy's own wording, kept for the HUD.
    struct RefusalReport: Equatable {
        var rule: String
        var audio0: String
        var videoStreams: Int
        var audioStreams: Int
        var subtitleStreams: Int
        var sentence: String
    }

    /// Stopgap until the vendored policy returns a typed rule: the token is derived here from the
    /// policy's own sentences. An unrecognised sentence is `unclassified` and is never guessed.
    static func ruleToken(_ sentence: String) -> String {
        let t = sentence.lowercased()
        if t.contains("expected at most one audio stream") { return "multi-audio-old" }
        if t.contains("mixed-media audio profile") { return "mixed-audio-profile" }
        if t.contains("expected exactly one video stream") { return "video-stream-count" }
        if t.contains("video codec not admitted") { return "video-codec" }
        if t.contains("container not admitted") { return "container-not-admitted" }
        if t.contains("unsupported stream types") { return "other-streams" }
        return "unclassified"
    }

    static func report(_ f: ProbeFacts, sentence: String) -> RefusalReport {
        RefusalReport(rule: ruleToken(sentence), audio0: f.audioCodec ?? "none",
                      videoStreams: f.videoStreams, audioStreams: f.audioStreams,
                      subtitleStreams: f.subtitleStreams, sentence: sentence)
    }

    struct ProbeFacts: Equatable {
        var containerName = ""
        var videoCodec: String? = nil
        var audioCodec: String? = nil
        var videoStreams = 0
        var audioStreams = 0
        var subtitleStreams = 0
        var otherStreams = 0
    }

    static func offer(path: String) -> Outcome {
        switch probe(path: path) {
        case .failure(let reason): return .probeUnavailable(reason, tried: probeCandidates())
        case .success(let facts): return decide(facts)
        }
    }

    static func decide(_ f: ProbeFacts) -> Outcome {
        switch DemuxerPolicy().evaluate(containerName: f.containerName,
                                        videoCodecName: f.videoCodec,
                                        videoStreamCount: f.videoStreams,
                                        audioStreamCount: f.audioStreams,
                                        otherStreamCount: f.otherStreams,
                                        subtitleStreamCount: f.subtitleStreams,
                                        audioCodecName: f.audioCodec) {
        case .admit(let container, let videoCodec):
            return .admitted("\(container)/\(videoCodec)")
        case .reject(let reason):
            return .refused(report(f, sentence: reason))
        }
    }

    /// The probe's search order. The vendor root is the app's own resolver, the same one the mpv
    /// lookup uses; the two absolute Homebrew paths are reached only from a dev checkout.
    static func probeCandidates() -> [String] {
        var out: [String] = []
        if let root = AppDelegate.devVendorRoot() {
            out.append(root.appendingPathComponent("ffmpeg/bin/ffprobe").path)
        }
        let devCheckout = FileManager.default.fileExists(atPath: NSHomeDirectory() + "/Downloads/gor")
        if devCheckout || out.isEmpty {
            out.append("/opt/homebrew/bin/ffprobe")
            out.append("/usr/local/bin/ffprobe")
        }
        return out
    }

    /// Probe outcome; the failure carries the plain-language reason for the HUD
    /// and the diagnostics record. String is not an Error, so no Result<_, String>.
    enum ProbeResult {
        case success(ProbeFacts)
        case failure(String)
    }

    /// ffprobe JSON probe, same established binary locations as FileBrowser's
    /// aspect probe (ffmpeg/bin/ffprobe is the documented PENDING vendor gap).
    /// Hard-bounded (A-D successor reading, 2026-11-15): the read + reap run on
    /// a utility queue under a semaphore deadline; on expiry the child is
    /// SIGKILLed - which also ends the stuck read, and the background wait then
    /// reaps it - and the offer refuses with a reason, so a hung ffprobe can
    /// never wedge the open path.
    static func probe(path: String, timeoutSeconds: Double = 5) -> ProbeResult {
        // Vendor first, always. A shipped build resolves the vendor root only; a dev checkout may
        // fall back to Homebrew, and says so on one line so a shipped build can never be mistaken
        // for a dev one. Neither present is a refusal that names every path tried.
        let candidates = probeCandidates()
        guard let ffprobe = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            return .failure("probe-missing (tried: " + candidates.joined(separator: ", ") + ")")
        }
        if ffprobe != candidates.first { print("[GOR-ENGINE] probe=dev-fallback path=\(ffprobe)") }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: ffprobe)
        // End option parsing so a local filename beginning with "-" stays a file.
        p.arguments = ["-v", "error", "-show_format", "-show_streams", "-of", "json", "--", path]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return .failure("ffprobe launch failed") }
        final class ProbeBox { var data = Data(); var status: Int32 = -1 }
        let box = ProbeBox(), done = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .userInitiated).async {
            box.data = out.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            box.status = p.terminationStatus
            done.signal()
        }
        guard done.wait(timeout: .now() + timeoutSeconds) == .success else {
            if p.isRunning { kill(p.processIdentifier, SIGKILL) }
            return .failure("ffprobe timed out")
        }
        guard box.status == 0,
              let obj = try? JSONSerialization.jsonObject(with: box.data) as? [String: Any] else {
            return .failure("ffprobe could not read the file")
        }
        var f = ProbeFacts()
        f.containerName = (obj["format"] as? [String: Any])?["format_name"] as? String ?? ""
        guard !f.containerName.isEmpty else { return .failure("ffprobe reported no container") }
        for case let s as [String: Any] in (obj["streams"] as? [Any]) ?? [] {
            switch s["codec_type"] as? String {
            case "video": f.videoStreams += 1; if f.videoCodec == nil { f.videoCodec = s["codec_name"] as? String }
            case "audio": f.audioStreams += 1; if f.audioCodec == nil { f.audioCodec = s["codec_name"] as? String }
            // arch-196t r2 item 4a: embedded subtitle streams (PGS, VobSub,
            // WebVTT) are admitted and counted separately, never as "other".
            case "subtitle": f.subtitleStreams += 1
            default: f.otherStreams += 1
            }
        }
        return .success(f)
    }
}

// MARK: - GorAVPostOpenFallback.swift

/// Per-host, per-source one-shot permit. MainActor serializes event and UI races.
/// No playback occurs here. The caller must verify host and open generation at
/// every suspension and immediately before consuming this permit.
@MainActor
final class GorAVPostOpenFallback {
    enum Phase { case waiting, opened, claimed, draining, ready, consumed, cancelled }
    private(set) var phase: Phase = .waiting
    private(set) var reason: String?
    private(set) var wasClaimed = false
    static func isTerminal(_ reason: String) -> Bool {
        reason.hasPrefix("pump:") || reason.hasPrefix("plane:") ||
        reason.hasPrefix("audioSeek:") ||
        ["seekFrame0Timeout", "seekCommittedButPumpRefused", "seekRequiresClose"].contains(reason)
    }
    func opened() { if phase == .waiting { phase = .opened } }
    func claim(_ reason: String) -> Bool {
        guard phase == .opened, !reason.isEmpty else { return false }
        self.reason = reason; wasClaimed = true; phase = .claimed
        return true
    }
    func beginDrain() -> Bool {
        guard phase == .claimed else { return false }
        phase = .draining; return true
    }
    func drained(definitivelyClosed: Bool) -> Bool {
        guard phase == .draining else { return false }
        phase = definitivelyClosed ? .ready : .cancelled
        return definitivelyClosed
    }
    var isReady: Bool { phase == .ready }
    func consume(current: Bool) -> Bool {
        guard phase == .ready, current else { return false }
        phase = .consumed; return true
    }
    func cancel() { if phase != .consumed { phase = .cancelled } }
}

// MARK: - GorAVStreamAdmission.swift

// ================================================================
//  GorAVStreamAdmission.swift - pre-open stream admission for the gorav engine (T4 M1 gap 1)
//  Owns: deciding whether a playMedia URL may open on the gorav engine.
//  Contract: admission is PRE-OPEN only, mirroring PlayerBackendRoute: an
//  admitted URL goes to gorav, and a gorav-side typed refusal then never
//  replays on mpv; a refused URL falls through to the mpv load path
//  untouched. Owner-signed-off mpv behavior is unchanged on every refusal.
// ================================================================

enum GorAVStreamAdmission {
    enum Refusal: String, Error {
        case notRemoteHTTP = "not an http(s) stream URL"
        case needsTunnel = "blocked host: WARP tunnel is mpv-only"
        case carriesHeaders = "per-load cookie/gofile headers are mpv-only"
        case carriesSubtitles = "companion subtitles are mpv-only for streams"
        case carriesStart = "start offset is mpv-only for streams"
    }

    /// gorav opens only plain, already-resolved http(s) streams. Every gap-1
    /// source reaches playMedia in that form: wt_server torrent URLs (port
    /// 2222), the mega relay (port 2223), IPTV channel URLs, archive.org
    /// download URLs and the transfer.it relay. The owner's torrent app stays
    /// the resolver; gorav's own OpenURLRouter remains the authoritative
    /// classifier engine-side and typed-refuses anything outside its
    /// direct-remote class. Per-load headers, companion subtitles, a start
    /// offset and WARP-tunneled hosts have no gorav path yet and stay on mpv.
    static func admit(url: String, headerCount: Int, subtitleCount: Int, startPos: Double?, needsTunnel: Bool) -> Result<String, Refusal> {
        guard let c = URLComponents(string: url), let scheme = c.scheme?.lowercased(),
              scheme == "http" || scheme == "https", c.host != nil else { return .failure(.notRemoteHTTP) }
        guard !needsTunnel else { return .failure(.needsTunnel) }
        guard headerCount == 0 else { return .failure(.carriesHeaders) }
        guard subtitleCount == 0 else { return .failure(.carriesSubtitles) }
        if let startPos, startPos > 0 { return .failure(.carriesStart) } // explicit 0 is "from the beginning", gorav's default
        return .success(url)
    }
}
