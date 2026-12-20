// Controller/PPController.swift
// Playback controller: window, view, IPC, geometry and poll handling (part 1, through poll result handling).
// Uses: AppKit, CoreImage, Foundation, IOKit, CoreGraphics, Darwin, QuartzCore
// Engine: both
import AppKit
import CoreImage
import Foundation
import CoreFoundation
import IOKit
import IOKit.ps
import CoreGraphics
import Darwin
import QuartzCore

// MARK: - PPController.swift
// ================================================================
//  PPController.swift - central overlay NSView
//  Owns: construction, mpv IPC polling and dispatch, frame layout, cross-feature decisions
//  Answers: I11 I14 I16 I27 I31 I34 I35 I36 I37 I41 I42 I44 · TRAP-04 TRAP-06 TRAP-07 TRAP-10
//  Contract: applyVideoFrame() is the only writer of spineUI/sidebarUI/subtitleView frames
//  Not here: self-contained features (PPController_Features.swift)
// ================================================================
//  Rules: New narrow feature state goes in PPController_Features.swift;
//  broad or cross-feature decisions stay here. Read mode flags through
//  forwarding properties. Keep unmigrated callers behind named shims.
// ================================================================
// ================================================================
//  PPController - overlay composition and dispatch
// ================================================================
// I14: construction sites are AppDelegate's launchMPV checkTimer, handleWakeUp (and its recovery timer), and attachOverlay.
final class PPController: NSView {

    func pausePlayback() {playbackOperations.pause()}
    func enableLivePhoton() {playbackOperations.photonLive()}

    // MARK: - State
    static let shadowRadius:  CGFloat = 2.2
    static let shadowOpacity: Float   = 0.5
    static var globalShadow: NSShadow {
        let s = NSShadow()
        s.shadowColor      = NSColor.black.withAlphaComponent(0.5)
        s.shadowBlurRadius = PPController.shadowRadius
        s.shadowOffset     = .zero
        return s
    }

    // ── UI state ────────────────────────────────────────────────────────
    let spineUI      = SpineUI(frame: .zero)
    let sidebarUI    = SidebarUI(frame: .zero)
    let subtitleView = SubtitleView(frame: .zero)
    let cameraWireView = WireframeView(frame: .zero)   // set camera-overlays (Camera/Wireframe.swift)
    let cameraFeedbackView = CameraFeedbackView(frame: .zero)   // set camera-feedback (Camera/RecordFeedback.swift)

    // ── IPC state ───────────────────────────────────────────────────────
    let ipcPath: String
    let ipcClient: IPCClient
    // Typed channel, not the concrete handle: the backend-owner factory extension in
    // Engine/MPVCommand.swift composes it; construction stays on the owner path at attach.
    let persistentConnection: any PlayerPersistentEventChannel

    let pollEngine: PollEngine
    /// Observation snapshot of the producer run (NOT a commit-owning lease) and the wire observer that feeds it on the connection queue.
    let exportLease: ExportRunLeaseBox   // assigned in init from a local: no read of self before every stored property is set
    let exportWire: ExportWireObserver
    /// The frame-request settlement tracker (per-attempt ACK/fail; single-wait, never-reused epoch/ordinal). Bound to the observer's ack/fail/purge below.
    let exportSettlement = ExportFrameSettlement()
    /// The export wire emitter bound to the persistent connection's REAL persistent enqueue: Bool = queued (entered the connection-owned outbox), never delivered.
    /// Raw emitter plumbing only (progress, not a full consumer): each line is tagged with its connection generation, owner load, prepared run and pending
    /// settlement attempt, and the persistent enqueue refuses anything stale or disconnected. The tag mint is Engine-owned: Player hands
    /// engine-neutral origin/run/attempt legs and never names the tag type. The per-frame channel (typed seal re-query + lease-source
    /// construction) is deliberately NOT composed: the live product keeps no channel and every frame acquisition refuses closed.
    lazy var exportEmitter = ExportWireEmitter(enqueue: { [persistentConnection, exportWire, exportSettlement, exportLease] line in
        let owner = exportWire.currentOwner()
        return persistentConnection.enqueueExportLine(line,
                                                      session: owner?.session ?? "", opening: owner?.opening ?? 0,
                                                      runId: exportLease.preparedRun()?.run.runId,
                                                      attempt: exportSettlement.pendingAttempt?.raw)
    })
    var exportHubToken: ScriptMessageHub.ObserverToken?
    let exportStartCoordinator = ExportStartCoordinator()
    let exportStartProviderCell = ExportStartProviderCell()
    /// The composition root's bound capability source, installed through `ExportAsSeenAction.installStartProvider` together with the
    /// Start provider (Lane E, adapted to the landed root-owned source: the root builds and binds it, the controller reads it here).
    /// nil before the root installs it: the snapshot read below falls back to the unbound default built from live cell state.
    var exportCapabilitySource: ExportCapabilitySource?
    /// The launch-scoped export frame-channel wiring (W-gdb-199eb-21, PANELS): owns the seal query client; its
    /// request-id blocks are the connection's own (MPVCommand.sealQueryIdRange/sealDirtyQueryIdRange). Replies reach
    /// the client through the connection's sealReplySink (consumed on the connection queue before the generic onLine
    /// chain — MPVCommand.swift drainCompleteLines); cancel/unload/reconnect/load change invalidate it below.
    /// nil = no channel composed: every frame acquisition keeps refusing typed (the state before the root installs it).
    var exportFrameChannelWiring: ExportFrameChannelWiring? {
        didSet { (persistentConnection as? PersistentEventConnection)?.sealReplySink = exportFrameChannelWiring.map { w in { obj in w.handleReply(obj) } } }
    }
    let exportStartBackground = DispatchQueue(label: "gor.export.start", qos: .utility)

    /// The owner fence for the E0 preflight probe: the owner's CURRENT accepted-load state read on the connection's
    /// work queue (the emitter's own owner-read pattern, :69). nil = no owner state readable now (fail-closed).
    func exportOwnerFence() -> ExportProbeFence? {
        let owner = persistentConnection.workQueue.sync { exportWire.currentOwner() }
        return owner.map { ExportProbeFence(session: $0.session, opening: $0.opening, path: $0.path,
                                            connectionEpoch: $0.connectionEpoch, receiptRunId: $0.receiptRunId) }
    }

    /// The evidence readers' fence read: the same owner as `exportOwnerFence`, but the work queue gets 1 s to answer. nil = no owner OR the queue did not answer in time
    /// (the frames-baked leg reads absent, which is the honest state). Never call from workQueue.
    func exportOwnerFenceBounded(seconds: TimeInterval) -> ExportProbeFence? {
        let wire = exportWire
        let owner = exportBoundedCall(seconds: seconds, on: persistentConnection.workQueue) { wire.currentOwner() } ?? nil
        return owner.map { ExportProbeFence(session: $0.session, opening: $0.opening, path: $0.path,
                                            connectionEpoch: $0.connectionEpoch, receiptRunId: $0.receiptRunId) }
    }

    /// Start/cancel intent from the panel (PARSE-ONLY DRAFT, Mac-only file: swiftc -parse, no full-tree compile). The App passes ONLY the preflight result and a terminal handler; it never sees
    /// the owner queue, wire lines, backend factory, source or runner. The per-plan products (adapter, readback contract, renderer source, backend factory, filesystem, admission, timebase,
    /// feed factory) come from `exportStartProvider`, which only the composition root sets; nil (today's state) = `.noProvider`, so Start keeps its typed refusal and nothing binds. The
    /// controller owns the single-flight: a start while a previous operation is in flight or tearing down answers that typed decision without building anything.
    /// Callbacks arrive on `exportStartBackground`; the App binds main delivery.
    var exportStartProvider: ((ExportPreflightResult) -> ExportStartInputs?)? {
        get { exportStartProviderCell.value }
        set { exportStartProviderCell.value = newValue }
    }
    func exportStartFromPanel(result: ExportPreflightResult,
                              onTerminal: @escaping (ExportStartOperation.Terminal) -> Void) -> ExportStartOperation.Decision {
        let provider = exportStartProviderCell.value   // snapshot; the provider itself runs outside every controller lock (ExportStartCoordinator)
        return exportStartCoordinator.start(
            hasPlan: result.job != nil && result.capture != nil,
            prepare: provider.map { p in { p(result) } },
            build: { [self] inputs in
                let legs = ExportControllerLegs(box: exportLease, wire: exportWire, ownerQueue: persistentConnection.workQueue,
                                                enqueueLine: { [persistentConnection] line, session, opening, runId, attempt in
                                                    persistentConnection.enqueueExportLine(line, session: session, opening: opening, runId: runId, attempt: attempt)
                                                },
                                                dropRun: { [persistentConnection] runId in persistentConnection.dropExportRun(runId) })
                return ExportStartOperation.production(background: exportStartBackground, legs: legs, inputs: inputs, onTerminal: onTerminal)
            },
            onCancelledWhilePreparing: { onTerminal(.cancelledBeforeRun) })
    }
    /// Cancel before Export = nothing; while preparing it latches (inputs dropped); during start/run it latches or stops (see ExportStartOperation.cancel).
    func exportCancelFromPanel() { exportStartCoordinator.cancel(); exportFrameChannelWiring?.invalidate(.cancel) }

    let brightness:   BrightnessController
    let cropDetector: CropDetector
    /// This player's automatic-scan anchor and evidence; never shared with another player.
    let cropScanGuard: CropScanGuard

    var hideTimer:    Timer?
    var eventMonitor: Any?
    var trackListCache: [String: [(id: Int, title: String)]] = [:]

    var currentTime: Double = 0
    var duration:    Double = 0

    // Owner-log 260918 items 1+2: one mpv-poll-derived liveness signal feeds
    // the SCE dead-tap rebuild (item 1) and the dimming stall-hold (item 2).
    // Main-thread only; driven from handlePollResults.
    var livenessLastTimePos: Double?
    var livenessLastAdvanceAt: TimeInterval = 0
    var livenessLastNoteAt: TimeInterval = 0
    var playbackStalled = false
    var isPlaying:   Bool   = false
    
    static let defaultVolume: Float = 1.0

    /// Monotonic generation of confirmed file loads. Bumped on the persistent
    /// connection queue inside handleMPVEvent on "file-loaded" - mpv only
    /// emits it once the file opened, so failed loads never move it.
    var fileLoadedGeneration: Int = 0
    // Only touched by handleMPVEvent on the persistent connection queue.
    var lastPlaybackDiagnosticGeneration = -1
    var lastPlaybackFilenameGeneration: Int?
    let playbackDiagnosticQueue = DispatchQueue(label: "gor.playback.diagnostic", qos: .utility)
    /// Callback fired right after each fileLoadedGeneration bump on the
    /// persistent connection queue.
    var onFileLoaded: ((Int) -> Void)?
    /// gor-fit publishes user-data/gor/fit-natural (the opening owner's untiled natural size, bound to
    /// session/opening/path). Observed on the persistent connection and forwarded on main; the consumer
    /// (AppDelegate.noteFitNatural) owns admission. nil = nobody consumes, the publication is inert.
    var onFitNatural: ((Any?) -> Void)?
    var volume: Float = PPController.defaultVolume

    var cursorHidden = false
    var cursorTimer: Timer?

    // ── Feature state ───────────────────────────────────────────────────
    var dragDropHandler: DragDropHandler?
    var inputController: InputController?
    var contentAdaptiveDimming: ContentAdaptiveDimming?

    var currentPath: String? { currentFilePath.isEmpty ? nil : currentFilePath }
    var isPaused: Bool { !isPlaying }

    struct PlayerState {
        var path:   String?
        var time:   Double
        var paused: Bool
    }

    lazy var playerViewStub: PlayerViewStub = PlayerViewStub(controller: self)

    var nativeVideoAspect: Double?
    var videoLayoutAspect: Double?
    var videoLayoutRotation: Double = 0

    static func rotatedAspect(width: Double, height: Double, rotation: Double) -> Double? {
        guard width > 0, height > 0 else { return nil }
        return abs(rotation.truncatingRemainder(dividingBy: 180)) == 90 ? height / width : width / height
    }

    static func rotatedCropRect(_ rect: CGRect, rotation: Double) -> CGRect {
        let angle = (Int(rotation) % 360 + 360) % 360
        switch angle {
        case 90: return CGRect(x: 1 - rect.maxY, y: rect.minX, width: rect.height, height: rect.width)
        case 180: return CGRect(x: 1 - rect.maxX, y: 1 - rect.maxY, width: rect.width, height: rect.height)
        case 270: return CGRect(x: rect.minY, y: 1 - rect.maxX, width: rect.height, height: rect.width)
        default: return rect
        }
    }

    var videoDisplayW: Double = 0
    var videoDisplayH: Double = 0
    var appliedVideoFrame:           CGRect = .zero
    var appliedVideoFrameWindowSize: CGSize = .zero

    var vr180Controller: VR180Controller?
    // 191b: the store subscription replaces the source-resolution callback.
    // Set menus-soft-gaze: Soft surround in 2D fullscreen shares the head / blink plain shader path, so it owns crop and fit the same way.
    var cropPackingNeedsRedetect=false
    /// Set ui-transition-hold: the file's settled crop (see cropDetector.onResult) and the packing it was measured in.
    var settledCrop: (path: String, key: String, rect: CGRect)?
    var settledSkipCount: Int = 0
    /// Set transition-findings: a file settled as having no bars (three automatic full "no bars" results in a row), and the run of them.
    var settledNoBars: (path: String, key: String)?
    var noBarsRun: (path: String, key: String, n: Int)?
    static func withinSettledCrop(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) <= 0.01 && abs(a.minY - b.minY) <= 0.01 && abs(a.maxX - b.maxX) <= 0.01 && abs(a.maxY - b.maxY) <= 0.01
    }
    var applyingThreeDWrapper=false
    func applyThreeDState(_ state:ThreeDState,_ effects:[ThreeDEffect]) {
        if embeddedBackend {
            guard let apply=embeddedThreeDState else {
                nativeStereoRefusal("native entry: opened-source adapter unavailable"); return
            }
            if let reason=apply(state, effects, ThreeDStore.shared.revision) { nativeStereoRefusal(reason) }
            return
        }
        let wasEnabled=vrModeEnabled
        let explicitPresentation=effects.contains(.reapply)
        let targetOff=ThreeDPresentationPlan.make(state:state).output == .off
        applyingThreeDWrapper=true;defer {applyingThreeDWrapper=false}
        // Entering/changing a 3D output resets before the controller flips; leaving 3D must reset AFTER the controller
        // has left VR, otherwise requestRealCrop() takes its vrModeEnabled early return and skips the window refit.
        if !targetOff && !wasEnabled {noteTransition("3d",entering:true)}   // set behaviour-restore
        if explicitPresentation && !targetOff {offReset()}
        vr180Controller?.applyThreeDState(state,effects)
        // Set shot-3d (owner 2026-12-06 02:02, see restoreWindowAfterIdle3D): 3D can already be off when the store's off arrives (the
        // file ended and vr180_look closed 3D itself). A 3D round trip that is still open is closed here as well, and with no file
        // the window goes back to its size before 3D.
        let open3D: Bool = activeTransitions.contains("3d")
        if targetOff {
            if wasEnabled || explicitPresentation || open3D {
                let before3D: NSRect? = transitionBaselines["3d"]?.window
                offReset();redetectCropAfter3DOff()
                if wasEnabled || open3D {noteTransition("3d",entering:false)}
                if open3D && (currentFilePath.isEmpty || ambientPlaybackFileEnded) {restoreWindowAfterIdle3D(before3D)}
            }
            return
        }
        if vrModeEnabled, explicitPresentation || !wasEnabled {
            menuCropOwnsSelection=false;stereoRestorePending=false;cropDetector.resetLastFile()
            startAutomaticCropDetection(needsRedetect:true)
        }
        if wasEnabled != vrModeEnabled {stereoGeometryKey="";refreshStereoMenuGeometry(force:true);appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)}
    }
    // MARK: - VR stereo chrome (block 180 3d / 181 2 / v2)
    /// Per-eye clip mask for the stereo chrome container (VR only).
    let vrChromeMask = CALayer()
    /// Root overlay clip: both SBS eye bands, or the single 2D film frame.
    let uiChromeMask = CAShapeLayer()
    /// Last chrome geometry handed to updateUIChromeClip, so the mask can be rebuilt on clip change
    /// without waiting for the next layout pass.
    var lastChromeClip: (rect: CGRect, eyeShift: CGFloat)? = nil
    weak var chromeClipHost: CALayer? = nil

    /// The tiling bleed clip in content coordinates (nil = no clip). Intersected into the chrome mask
    /// so titlebar/content/controls render only inside this player's reserved cell. The setter
    /// re-applies the mask with the current chrome geometry in the SAME main-thread transaction, so a
    /// new clip - or nil on fullscreen / PiP / peer departure - never leaves the previous mask in
    /// place until an unrelated layout pass.
    var tilingContentClip: CGRect? = nil { didSet { refreshTilingClipMask() } }
    // AppKit-owned button/sidebar backing layers cannot be moved into a CAReplicator without breaking
    // AppKit's view ownership. Mirror their actual rendered pixels instead, after their final layout.
    // The right eye is visual only. The original left-eye controls keep all actions and hit testing.
    let vrControlMirrorRoot = CALayer()
    let vrControlInput = VRStereoControlInput()
    var vrControlMirrorLayers: [CALayer] = []
    var vrPipMirrorIndex = -1       // set 2026-12-07: which mirror layer is the camera pip's right-eye copy
    var vrChromeFactor: Float = 1   // the chrome fade target, applied per mirror layer (not on the root)
    var vrControlMirrorShift: CGFloat = 0
    var vrControlSourceOffset: CGFloat = 0
    var vrShiftedFrames:[ObjectIdentifier:(CGRect,CGFloat)] = [:]
    var vrControlMirrorClip: CGRect = .zero
    var vrControlMirrorOn = false
    var trackedUIRoll = 0.0; var trackedUICenter = NSPoint.zero; var trackedUILeftOffset: CGFloat = 0
    var trackedUITiltFitScale: CGFloat = 1
    // Non-affine/TB/anaglyph preview compatibility only. Normal2D/SBS never enters here.
    var filmBandMasks:[ObjectIdentifier:(CALayer,CALayer?,CAShapeLayer)]=[:]
    func restoreFilmBandMasks() {
        for (_,entry) in filmBandMasks {entry.0.mask=entry.1}
        filmBandMasks.removeAll()
    }
    /// The MPV window's fullscreen, as the app tells this controller (AppDelegate:2633 entry, :2342 entry-settled,
    /// :2634 exit). gor's fullscreen IS mpv's: the overlay window follows it and never carries AppKit's .fullScreen style
    /// mask, so anything that reads that mask reads 0 in fullscreen. Owner session 20261219-191249 read fs=0 with the osd
    /// at 2048x1280 and [SURROUND] mpv-fullscreen=true for exactly that reason.
    private(set) var mpvFullscreen = false
    /// Block 2500: the 3D SBS overlay's pre-zoom state (ChromeGeometry.swift, ThreeDZoomHold).
    var threeDZoomHold = ThreeDZoomHold()
    var committedFilmFrame:[String:Double]?
    var lastPolledSidebarKey: PollApplyGate.SidebarKey?   // camera-poll-gate: last values poll.frame pushed to the sidebar
    var lastPollSnapshot: PollSnapshot?   // H-0759: last snapshot poll.frame applied (pollDiff decides what changed)
    var filmFrameSequenceFloor:[String:Double]=[:]
    var filmFramePath="",pendingFilmFrame:[String:[String:Any]]=[:]
    var filmIdentityQuery=9_194_000,filmIdentityPending=false
    var filmIdentityAt=Date.distantPast,filmFirstReceiptAt=Date.distantPast
    func beginFilmIdentity() {
        filmIdentityPending=true;clearCommittedFilmFrame();pendingFilmFrame.removeAll()
        filmFirstReceiptAt = .distantPast;applyTrackedUITilt()
        requestFilmIdentity()
    }
    static func flatSourceGeometry(_ values:[String:Any])->(w:Double,h:Double,par:Double,basis:String) {
        func positive(_ v:Double)->Bool {v.isFinite && v>0}
        for (domain,coded) in [("video-dec-params/",true),("video-dec-params/d",false),("video-params/d",false)] {
            let w=values[domain+"w"] as? Double ?? 0,h=values[domain+"h"] as? Double ?? 0
            guard positive(w),positive(h) else{continue}
            let raw=values["video-dec-params/par"] as? Double ?? 1
            let par=coded && positive(raw) ? raw:1
            guard positive(w*par/h) else{continue}
            return (w,h,par,domain+(coded ? "coded-par":"display"))
        }
        return (0,0,1,"pending-current-paired-geometry")
    }
    var filmGeometryBasis="unchanged"
    func missingFlatFilmBounds(in bounds:CGRect)->CGRect? {
        guard committedFilmFrame == nil,vrModeEnabled,let vr=vr180Controller,
              vr.presentsFlatSBSGeometry,!vr.usesLegacyPreviewChrome,vr.recognitionPath==currentFilePath,
              cropRect==nil,manualMenuCropAspect==nil,stereoManualAspect==nil,stereoMenuCropAspect==nil,
              vr.latestWidth>0,vr.latestHeight>0,let gap=effectiveVrGap?.value else{return nil}
        let aspect=vr.knownEyeAspect(kind:"flat-2d3d",filename:currentFilePath,width:vr.latestWidth,height:vr.latestHeight)
        guard aspect.isFinite,aspect>0 else{return nil}
        let bw=bounds.width*CGFloat(0.5-gap*0.25),bh=bounds.height
        guard bw>0,bh>0 else{return nil}
        let w=min(bw,bh*CGFloat(aspect)),h=min(bh,bw/CGFloat(aspect))
        return CGRect(x:bounds.minX+(bw-w)/2,y:bounds.minY+(bh-h)/2,width:w,height:h)
    }
    var filmUITraceAt=Date.distantPast,filmUITraceKey=""
    func traceFilmUI(_ reason:String,receiptPath:String?=nil) {
        let key=currentFilePath+"|"+reason
        let now=Date();guard key != filmUITraceKey || now.timeIntervalSince(filmUITraceAt)>=1 else{return}
        filmUITraceKey=key;filmUITraceAt=now
        let t=vrChromeContainer.sublayerTransform,r=controlChromeBounds
        let value:[String:Any]=["reason":reason,"path":currentFilePath,"receiptPath":receiptPath ?? "",
            "identityPath":filmFramePath,"identityAt":filmIdentityAt.timeIntervalSince1970,"firstReceiptAt":filmFirstReceiptAt.timeIntervalSince1970,"geometryBasis":filmGeometryBasis,"frame":committedFilmFrame ?? [:],"eyeAspect":vr180Controller?.flatUIEyeAspect ?? 0,
            "vr":vrModeEnabled,"window":[bounds.width,bounds.height],"display":[videoDisplayW,videoDisplayH],
            "chrome":[r.minX,r.minY,r.width,r.height],"finalTransform":[t.m11,t.m12,t.m21,t.m22,t.m41,t.m42]]
        if let data=try? JSONSerialization.data(withJSONObject:value,options:.sortedKeys),let text=String(data:data,encoding:.utf8) {Diag.log("3D-FILM-UI "+text)}
    }
    var vrControlPixelEvidenceSaved = false
    var vrControlMirrorRefreshing = false
    var vrMirrorThrottle = VRMirrorThrottle()
    var presentationIsQuitting = false
    // Timer-only idempotence. Direct layout/pose/mode calls still use the original
    // refresh path without a gate. Stereo pixel mirroring and legacy chrome must
    // continue refreshing even when geometry is unchanged.
    struct FlatControlTimerStamp: Equatable {
        var film: [String: Double]
        var geometry: [CGFloat]
        var objects: [ObjectIdentifier?]
        var flags: [Bool]
    }
    var flatControlTimerGate = FlatControlRefreshGate<FlatControlTimerStamp>()
    func flatControlTimerStamp() -> FlatControlTimerStamp {
        let panels = subviews.filter {
            $0 !== spineUI && $0 !== sidebarUI && $0 !== subtitleView && $0 !== vrControlInput && !$0.isHidden
        }
        let sources = spineUI.vrControlViews + [sidebarUI] + panels
        var stamp = FlatControlTimerStamp(film: committedFilmFrame ?? [:],
            geometry: [trackedUILeftOffset, vrControlMirrorShift, vrControlSourceOffset,
                       window?.backingScaleFactor ?? 1], objects: [],
            flags: [committedFilmFrame != nil, vrControlMirrorRoot.isHidden,
                    vrControlInput.superview === self, vrControlInput.active])
        func rect(_ r: CGRect) { stamp.geometry += [r.minX, r.minY, r.width, r.height] }
        func layerState(_ l: CALayer?) {
            stamp.objects += [l.map { ObjectIdentifier($0) }, l?.mask.map { ObjectIdentifier($0) }]
            guard let l else { return }
            rect(l.bounds)
            stamp.geometry += [l.position.x, l.position.y, l.anchorPoint.x, l.anchorPoint.y]
            let t = l.transform, u = l.sublayerTransform
            stamp.geometry += [t.m11,t.m12,t.m13,t.m14,t.m21,t.m22,t.m23,t.m24,
                               t.m31,t.m32,t.m33,t.m34,t.m41,t.m42,t.m43,t.m44,
                               u.m11,u.m12,u.m13,u.m14,u.m21,u.m22,u.m23,u.m24,
                               u.m31,u.m32,u.m33,u.m34,u.m41,u.m42,u.m43,u.m44]
        }
        rect(bounds); rect(controlChromeBounds); rect(vrControlMirrorClip)
        rect(subtitleView.frame); rect(subtitleView.bounds); rect(spineUI.frame)
        layerState(layer); layerState(vrChromeContainer); layerState(vrChromeReplicator)
        layerState(vrControlMirrorRoot); layerState(subtitleView.layer)
        stamp.objects += [ObjectIdentifier(spineUI), ObjectIdentifier(subtitleView)]
        for source in sources {
            stamp.objects.append(ObjectIdentifier(source))
            rect(source.frame); rect(source.bounds); rect(source.convert(source.bounds, to: self))
            stamp.flags.append(source.isHidden)
            layerState(source.layer)
            if let previous = vrShiftedFrames[ObjectIdentifier(source)] {
                rect(previous.0); stamp.geometry.append(previous.1)
            }
        }
        return stamp
    }
    var vrMirrorThermalSkip: UInt = 0
    func refreshVRControlMirrorsFromTimer() {
        guard Thread.isMainThread, !presentationIsQuitting, !vrControlMirrorRefreshing else { return }
        guard !vrControlMirrorOn, (committedFilmFrame?["layout"] ?? 0) == 0,
              vr180Controller?.usesLegacyPreviewChrome != true else {
            flatControlTimerGate.invalidate()
            // Owner 2026-11-15 (95 C report): under thermal pressure an idle mirror pass runs every 4th cursor
            // tick (2.5 Hz) - the per-tick stamp walk over every panel's layer tree is the sustained cost.
            // Interaction (hover/drag, held 1.5 s by VRMirrorThrottle.interactiveUntil) keeps the full 10 Hz,
            // and a cool machine never divides.
            if HeatTelemetry.thermalPressure, ProcessInfo.processInfo.systemUptime >= vrMirrorThrottle.interactiveUntil {
                vrMirrorThermalSkip &+= 1
                if vrMirrorThermalSkip % 4 != 0 { return }
            } else { vrMirrorThermalSkip = 0 }
            refreshVRControlMirrors()
            return
        }
        let before = flatControlTimerStamp()
        guard flatControlTimerGate.needsRefresh(before) else { return }
        refreshVRControlMirrors()
        // Capture after layout writes; recording the pre-write state would force
        // a redundant transaction on the next tick. A transition always runs once.
        flatControlTimerGate.recordApplied(flatControlTimerStamp())
    }
    /// The shader's live published gap (user-data/vr180-look/physical-gap-frac,
    /// written by vr180-look.lua on init/enable/shader-write as a %.6f string;
    /// 0 means pure-look mode - no replicable band mapping).
    var liveGapFrac: Double?
    /// Block 2502g: the vr180-look zoom, published as manual_fov in degrees (user-data/vr180-look/fov).
    /// The overlay reads it; nothing writes it back, and the window growth never reads the hold because of it.
    var vrManualFov: Double = 0
    /// 2D->3D eye crop per side (owner 2026-12-03 09:56, "THERE HAS TO BE A CROP"): vr180-look.lua publishes the margin its
    /// shader crops from each eye (user-data/vr180-look/d3-margin, %.6f string). The window plan takes the eye at the same
    /// cropped aspect, so the window and the UI film frame sit on the cropped picture: no stretched edge column, no band.
    var liveD3Margin: Double = 0
    func noteD3MarginPublication(_ data: Any?) {
        guard let v = Self.parseGapPublication(data), v.isFinite, v >= 0, v < 0.25, abs(v - liveD3Margin) > 0.0001 else { return }
        liveD3Margin = v
        print(String(format: "[3d-crop] eye margin %.4f per side (eye aspect x %.4f)", v, 1 - 2 * v))
        guard vrModeEnabled else { return }
        stereoGeometryKey = ""
        refreshStereoMenuGeometry(force: true)
        appliedVideoFrame = .zero
        appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds: bounds)
    }
    /// The publication arrives as a decimal STRING (lua %.6f); accept a number
    /// too for the test drive path.
    static func parseGapPublication(_ data: Any?) -> Double? {
        if let d = data as? Double { return d }
        if let s = data as? String { return Double(s) }
        return nil
    }
    /// Replicator + container hosting chrome whose frames are in this view's
    /// coordinates (photon HUD rows, mpv OSD lines, HUD scroll indicator).
    /// In VR instance 1 is the right-eye copy (visual only; replicator
    /// replicas are never hit-testable, so hit-testing stays on instance 0).
    /// Outside VR instanceCount is 1 - no behavior change.
    let vrChromeReplicator = CAReplicatorLayer()
    let vrChromeContainer = CALayer()
    func adjustSubtitleDepth(by delta: Double) {
        if refuseEmbedded("subtitle depth") {return}
        vr180Controller?.adjustSubtitleDepth(by: delta)
        applySubtitleDepthOffset()
    }
    /// Trace the depth factor and force a geometry pass. StereoDepth applies the physical-pixel
    /// default, eye order and comfort clamp at placement time.
    func applySubtitleDepthOffset() {
        let dial = ThreeDSubtitleDepth.dial(vr180Controller?.subtitleDepthPoints ?? 0)
        let signedOffset = dial * (swapEyes ? -1 : 1)
        let had = vr180Controller?.hasSubtitleDepthPref ?? false
        GeomTrace.logChanged("vrSubDepth", String(format: #"{"k":"vrSubDepth","dial":%.1f,"offset":%.1f,"swap":%d,"had":%d}"#,
            dial, signedOffset, swapEyes ? 1 : 0, had ? 1 : 0))
        appliedVideoFrame = .zero
        appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds: bounds)
    }
    var cropRect: CGRect? = nil
    static let fullSourceCrop=CGRect(x:0,y:0,width:1,height:1)
    var cropMotionTimer:Timer?
    var cropMotionGeneration:UInt64=0
    var cropMotionActive=false
    var pendingMotionRefitAspect: Double?
    var cropGeometryOwnedUntil:Double=0
    var cropGeometryTransitionActive:Bool {cropMotionActive || ProcessInfo.processInfo.systemUptime<cropGeometryOwnedUntil}
    // Suspected contention mitigation, sampling fail-safe only: never receipt, acceptance or landing evidence.
    // gor-fit publishes user-data/gor/crop-window-motion while its window spring runs. cropGeometryOwnedUntil is
    // unchanged. This is a BOUNDED mitigation, not guaranteed whole-animation coverage: the cap assumes at most a
    // 16384 px window move from rest (Lua law, OMEGA 9, settles in 1.45 s) plus margin. A spring retargeted with
    // nonzero velocity, a stalled scheduler or a lost false can outlive it; sampling then resumes by design.
    var cropWindowMotion=CropWindowMotionHold()
    var cropWindowMotionHoldActive:Bool {
        cropWindowMotion.holding(now:ProcessInfo.processInfo.systemUptime,token:cropPacketToken,path:currentFilePath,
                                 intent:cropPacketIntentGen,motion:cropMotionGeneration,mediaPending:mediaTransitionPending)
    }
    /// Cheap and main-safe: memory reads only, no IPC. Used by the screen samplers.
    var cropCaptureDeferred:Bool {cropGeometryTransitionActive || cropWindowMotionHoldActive}
    func noteCropWindowMotion(_ data:Any?) {cropWindowMotion.note(data,now:ProcessInfo.processInfo.systemUptime)}
    // BEGIN CropWindowMotionHold (pure state; extracted verbatim by Tests/CropDetect/crop_window_motion_hold_test.py)
    struct CropWindowMotionHold {
        static let startBound:Double=0.5+0.5      // Lua source-layout wait (0.5 s) + margin
        static let holdCap:Double=1.5+0.5         // assumed spring bound (see comment above) + margin
        static let maxGen=1_000_000
        var gate:(token:String,path:String,intent:UInt64,motion:UInt64,sequence:UInt64,expires:Double)?
        var watermark = -1            // newest gen seen for this gate, kept after false
        var held:(gen:Int,until:Double)?
        mutating func arm(token:String,path:String,intent:UInt64,motion:UInt64,sequence:UInt64,now:Double) {
            gate=(token,path,intent,motion,sequence,now+Self.startBound);watermark = -1;held=nil
        }
        mutating func clear() {gate=nil;watermark = -1;held=nil}
        private static func flag(_ v:Any?)->Bool? {
            guard let n=v as? NSNumber,String(cString:n.objCType)=="c" else{return nil}
            return n.boolValue
        }
        private static func generation(_ v:Any?)->Int? {
            guard let n=v as? NSNumber,String(cString:n.objCType) != "c" else{return nil}   // reject Bool
            let d=n.doubleValue
            guard d.isFinite,d>=0,d<=Double(maxGen),d==d.rounded() else{return nil}
            return Int(d)
        }
        mutating func note(_ data:Any?,now:Double) {
            guard let d=data as? [String:Any],let g=gate,let active=Self.flag(d["active"]),let gen=Self.generation(d["gen"]),
                  d["token"] as? String==g.token,d["path"] as? String==g.path,
                  d["intent"] as? String==String(g.intent),d["motion"] as? String==String(g.motion),
                  d["sequence"] as? String==String(g.sequence) else{return}
            if active {
                // Strictly newer gen only: duplicates, reordered or post-completion trues cannot re-arm or renew.
                guard gen>watermark,now<g.expires else{return}
                watermark=gen;held=(gen,now+Self.holdCap)   // hard expiry anchored once per accepted motion
            } else {
                guard gen>=watermark else{return}
                watermark=gen;held=nil
            }
        }
        func holding(now:Double,token:String?,path:String,intent:UInt64,motion:UInt64,mediaPending:Bool)->Bool {
            guard let h=held,let g=gate,h.until>now,g.token==token,g.path==path,g.intent==intent,
                  g.motion==motion,!mediaPending else{return false}
            return true
        }
    }
    // END CropWindowMotionHold
    var cropMotionPlanning=false
    var cropMotionWindowTarget:NSRect?
    var cropMotionTargetRect:CGRect?
    var cropPresentationRect=CGRect(x:0,y:0,width:1,height:1)
    var visualCropRect:CGRect? {cropMotionActive ? cropPresentationRect:cropRect}
    var cropLastCommandValue:String?
    var cropLayoutReadback:(tag:String,intent:UInt64,command:String)?
    var cropPropertyLayout:(session:String,path:String,opening:UInt64,tag:String?,crop:String,aspect:Double)?
    // Property geometry, not decoder-frame presentation or target success.
    var currentOpeningPropertyAspect:Double? {
        guard let layout=cropPropertyLayout,layout.session==cropBoundLaunchSession,
              layout.path==currentFilePath,layout.opening==cropSourceOpening else{return nil}
        return layout.aspect
    }
    static func canonicalSourceCrop(_ value:String)->[Int]? {
        let trimmed=value.trimmingCharacters(in:.whitespacesAndNewlines)
        if trimmed.isEmpty {return []}
        let pattern="^[0-9]+x[0-9]+[+][0-9]+[+][0-9]+$"
        guard trimmed.range(of:pattern,options:.regularExpression) != nil else{return nil}
        let parts=trimmed.split(whereSeparator:{$0=="x" || $0=="+"})
        let n=parts.compactMap{Int($0)}
        guard n.count==4,n[0]>0,n[1]>0,n[2]>=0,n[3]>=0 else{return nil}
        return n
    }
    var cropPropertyMatchesCommand:Bool? {
        guard currentOpeningPropertyAspect != nil,let layout=cropPropertyLayout,
              let readback=cropLayoutReadback,readback.intent==cropPacketIntentGen,
              layout.tag==readback.tag,let actual=Self.canonicalSourceCrop(layout.crop),
              let expected=Self.canonicalSourceCrop(readback.command) else{return nil}
        return actual==expected
    }
    func noteCropPropertyLayout(_ results:[String:Any],tag:String?)->Bool {
        guard usesCropCommandReceipts,!mediaTransitionPending,
              results["path"] as? String==currentFilePath,!currentFilePath.isEmpty,
              let crop=results["video-crop"] as? String,
              let w=results["dwidth"] as? Double,let h=results["dheight"] as? Double,
              w.isFinite,h.isFinite,w>0,h>0 else{return false}
        let previous=currentOpeningPropertyAspect
        cropPropertyLayout=(cropBoundLaunchSession,currentFilePath,cropSourceOpening,tag,crop,w/h)
        return previous != currentOpeningPropertyAspect
    }
    var cropMenuOwnsPresentation:Bool {menuCropOwnsSelection && (!cropMotionActive || manualMenuCropAspect != nil || stereoMenuCropAspect != nil)}
    var nativePresentedCropAspect:Double? {
        if usesCropCommandReceipts {
            // Observed source layout follows current-opening property geometry even on target mismatch.
            // Never let an unconfirmed planned sample masquerade as the engine's settled aspect.
            return currentOpeningPropertyAspect ?? videoLayoutAspect ?? nativeVideoAspect
        }
        guard cropPresentationRect != Self.fullSourceCrop,videoDisplayH>0,
              embeddedBackend || (!vrModeEnabled && !surfaceToolsEnabled && sourceCropPropertyRequested) else{return nil}
        let base = nativeVideoAspect ?? videoDisplayW/videoDisplayH
        return base*Double(cropPresentationRect.width/cropPresentationRect.height)
    }
    var menuCropOwnsSelection=false
    var manualMenuCropAspect:Double?
    var selectedMenuCropAspect:Double? {manualMenuCropAspect ?? stereoMenuCropAspect}
    var lastSourceCropValue=""
    var sourceCropPropertyActive=false
    var sourceCropPropertyRequested=false
    /// gor 514: real mpv crop for a committed crop-detect rect (labelled @gorcrop). While it is verified
    /// live the overlay is the identity; in every other state the existing overlay crop path is untouched.
    var cropMPV = GorCropMPV()
    var cropAutoRetries = 0
    var lastMediaTitle:   String = ""
    var currentFilePath:          String = ""
    /// gor 514 opening-fit wiring (candidate 2026-11-01 v6, static review
    /// only). PER-OPEN identity: a path change, the dimension arrivals and
    /// the FIRST file-loaded of one logical opening all refer to the SAME
    /// open identity (openingFitOpenSeq), so at most one fit is emitted
    /// per opening and no later event of that opening (dims hop, the
    /// trailing file-loaded, a duplicate file-loaded) can re-apply over a
    /// user resize. A same-path reopen is detected structurally: mpv
    /// emits end-file before the new file-loaded of the same path, so a
    /// file-loaded arriving with an intervening end-file (and no path
    /// change) mints the next identity; a file-loaded with NO intervening
    /// end-file is a duplicate of the current opening and can never
    /// re-apply. v6: a music-exit (non-baseline, 0.38) arm or just-applied
    /// resume OWNS the load that follows its own stop end-file - the
    /// reopen re-mint must not clobber it to baseline, in EITHER event
    /// order (end-file -> file-loaded -> dims, end-file -> dims ->
    /// file-loaded). currentFilePath is never touched (playhead/stall
    /// identity). R-adjacent assumptions, both conservative: a same-path
    /// reload with no intervening end-file is indistinguishable from a
    /// duplicate file-loaded and is treated as the same opening; a
    /// reopen inside a music-exit epoch is taken for the resume's own
    /// load. Either way a refit is skipped, never an override of a user
    /// resize.
    var openingFitOpenSeq: Int = 0
    var openingFitArmedOpen: Int? = nil
    var openingFitPendingFraction: Double = GorVideoFit.openBaselineFraction
    /// True after a path change until that opening's first file-loaded.
    var openingFitAwaitingFirstLoad: Bool = false
    /// End-file seen since the last accepted file-loaded: the structural
    /// marker separating a same-path reopen (next identity) from a
    /// duplicate file-loaded (same identity).
    var openingFitSawEndFile: Bool = false
    /// A non-baseline (music-exit) fit was emitted since the last accepted
    /// file-loaded: the next same-path file-loaded still belongs to that
    /// resume even though its arm is already consumed (order end-file ->
    /// dims -> file-loaded).
    var openingFitNonBaselineApplied: Bool = false
    /// gor 514 trigger/clamp: arm visibility for AppDelegate's clamp
    /// guard (opening/clamp isolation). Read-only.
    var openingFitPending: Bool { openingFitArmedOpen != nil }
    /// Freshness for the file-loaded immediate attempt: display dims only
    /// count when measured for the path currently loaded.
    var lastDisplayDimsValid: Bool = false
    var lastDisplayDimsPath: String = ""
    /// gor 514: mint the NEXT open identity and arm it. Only three sites
    /// mint: a path change, a structural same-path reopen, a music exit.
    func mintOpeningFitOpen(fraction: Double) {
        guard !currentFilePath.isEmpty else { return }
        openingFitOpenSeq &+= 1
        openingFitArmedOpen = openingFitOpenSeq
        openingFitPendingFraction = fraction
    }
    /// gor 514: one-shot opening fit - propose a resolution-sensitive size
    /// (GorVideoFit.proposedOpenSize), contain the chrome-inclusive frame
    /// inside the usable screen on BOTH axes (GorOpeningFit, pinned mpv
    /// v0.41.0 semantics), then hand mpv an absolute DEVICE-PIXEL geometry.
    /// At most one apply per open identity: the arm is consumed here, so
    /// nothing later in the same opening can re-apply over a user resize.
    /// Fullscreen windows are skipped while still consuming the arm (D7,
    /// unresolved choice).
    func applyOpeningFitIfArmed(videoW: Double, videoH: Double) {
        guard openingFitArmedOpen != nil, !currentFilePath.isEmpty,
              videoW > 0, videoH > 0 else { return }
        openingFitArmedOpen = nil
        defer {
            // Source crop first: a deferred crop refit must not land the final window fit while the
            // source crop is still unconfirmed. Hold it while a receipt is awaited; the accepted
            // source-layout path refits on layout-ready, and the bounded deadline lands the fit
            // 500ms later if confirmation never arrives.
            if let aspect=deferredWindowRefitAspect,cropPacketAcceptance=="awaiting" {
                let holdPath=currentFilePath,holdOpening=cropSourceOpening,holdIntent=cropPacketIntentGen
                DispatchQueue.main.asyncAfter(deadline:.now()+0.5) { [weak self] in
                    guard let self,self.currentFilePath==holdPath,self.cropSourceOpening==holdOpening,
                          self.cropPacketIntentGen==holdIntent,self.deferredWindowRefitAspect==aspect else{return}
                    self.deferredWindowRefitAspect=nil
                    self.refitWindowForCrop(aspect:aspect)
                }
            } else if let aspect=deferredWindowRefitAspect {refitWindowForCrop(aspect:aspect)}
            reconcileCropPropertyWindow()
        }
        // gor-fit.lua already sized this window before the first frame (baseline opens only). A second geometry
        // here would be the visible resize after show. Music-exit restores (non-baseline fraction) keep the old path.
        if Self.gorFitScriptActive && openingFitPendingFraction == GorVideoFit.openBaselineFraction { return }
        // D7 (corrected in v6): mpv's OWN fullscreen state, IPC-observed on
        // AppDelegate. The overlay window is borderless
        // (DraggableOverlayWindow, .fullScreenAuxiliary) and can NEVER carry
        // .fullScreen - reading window?.styleMask here made the guard a
        // compile-time no-op in v3-v5.
        guard (NSApp.delegate as? AppDelegate)?.playerFullscreenState != true,
              let geom = GorOpeningFit.openingGeometry(
                  videoW: videoW, videoH: videoH,
                  screen: window?.screen ?? NSScreen.main,
                  floorFraction: openingFitPendingFraction) else { return }
        ipcCommand(MPVCommand.make(["set_property", "geometry", geom]))
        if openingFitPendingFraction != GorVideoFit.openBaselineFraction {
            openingFitNonBaselineApplied = true
        }
    }
    var lastShownMPVOSD:  String = ""
    var visiblePictureBounds:CGRect = .zero
    // Overlay chrome uses the cropped film frame. Keeping the rect PPController-owned
    // lets SpineUI and the 3D tune overlay track one layout.
    var controlChromeBounds:CGRect = .zero
    var onVideoFrameApplied: ((CGRect, CGRect, CGRect) -> Void)?
    struct VideoFramePanelEntry {
        weak var view: NSView?
        let padL: CGFloat
        let padR: CGFloat
        let padT: CGFloat
    }
    var videoFramePanels: [VideoFramePanelEntry] = []
    func registerVideoFramePanel(_ view: NSView, padL: CGFloat, padR: CGFloat, padT: CGFloat) {
        videoFramePanels.append(VideoFramePanelEntry(view: view, padL: padL, padR: padR, padT: padT))
        reflowVideoFramePanel(view, padL: padL, padR: padR, padT: padT, base: stereoPanelBounds)
    }
    func unregisterVideoFramePanel(_ view: NSView) {
        videoFramePanels.removeAll { $0.view == nil || $0.view === view }
    }
    var stereoManualAspect: Double?
    var stereoMenuCropAspect: Double?
    var stereoGeometryKey = ""
    var stereoProjectionBaseAspect: Double?
    var stereoWindowOwned = false
    var stereoRestorePending = false
    var stereoMenuOriginalFrame: NSRect?
    func applyMenuCrop(aspect: Double) -> Bool {
        if refuseEmbedded("video crop") {return false}
        if !vrModeEnabled {
            cropDetector.cancel();manualRedetectInFlight=false
            manualMenuCropAspect=aspect;menuCropOwnsSelection=true
            requestRealCrop(CGRect(x:0,y:0,width:1,height:1),newIntent:true)
            refitWindowForCrop(aspect:aspect)
            return true
        }
        cropDetector.cancel(); manualRedetectInFlight = false
        stereoRestorePending = false
        if stereoMenuOriginalFrame == nil { stereoMenuOriginalFrame = window?.frame }
        if stereoProjectionBaseAspect == nil { stereoProjectionBaseAspect = nativeVideoAspect.map { $0 * 0.5 } }
        menuCropOwnsSelection=true
        stereoMenuCropAspect = aspect
        refreshStereoMenuGeometry(force:true)
        return true
    }
    static var cropPacketSession=""
    var cropBoundLaunchSession=PPController.cropPacketSession
    /// Called only by AppDelegate's actual new-receiver launch path, never by receiver content.
    /// The launch path's failure hook: the receiver process was never started (capture admission or spawn failed after the vouch). Revokes the
    /// intent voucher so the minted session can never establish a fresh-lifecycle basis for a process that does not exist. No-op when the session
    /// is not the current launch intent.
    func cropReceiverLaunchFailed(_ session:String) {
        guard !session.isEmpty,session==Self.cropPacketSession else{return}
        exportLease.revokeVerifiedLaunch(session:session)
    }
    func beginCropReceiverLaunch(_ session:String) {
        guard !session.isEmpty,session==Self.cropPacketSession,session != cropBoundLaunchSession else{return}
        cropDetectionStopped=false
        cropBoundLaunchSession=session
        cropFreshFollowup &+= 1;cropSourceOpening &+= 1;cropMeasurementEpoch &+= 1
        cropPacketIntentGen &+= 1;cropPacketIntent=nil;cropPacketPending=nil;cropPacketFinal=nil;cropPacketToken=nil
        cropReceiverCount=0;cropReceiverSeekGeneration=0;cropReceiverSeekToken=nil
        cropPacketTokenAttempts=0;cropPacketAcceptance="unresolved";cropConfirmedRect=nil;cropConfirmedIdentity=nil;cropSourceAcceptanceAnchor=nil
        cropSeekFenceActive=false;cropFreshMeasurementRequired=false;manualRedetectInFlight=false
        // The exclusive issuer's fresh-process INTENT: AppDelegate minted this session and is about to launch a new receiver, and THIS path is the only
        // caller. The voucher is launch intent, not proof of a started process: AppDelegate revokes it via cropReceiverLaunchFailed on every failure
        // exit before MPVLifeline.run succeeds (capture admission, process spawn). Only the vouched session's first load (opening 1) may establish the
        // fresh-lifecycle watermark bound to that load's origin.
        exportLease.noteVerifiedLaunch(session:session)
        // Wire query ids and sample sequence stay launch-monotonic for this controller.
        cancelCropMotion()
        if !embeddedBackend,!vrModeEnabled,!surfaceToolsEnabled {cropDetector.invalidateMeasurementContext()}
    }
    var cropPacketOpeningStamp:UInt64=0 // persistent connection queue only
    var cropPacketLocalStamp:UInt64=0 // main queue
    var cropPacketToken:String?
    var cropPacketQueryId=9_196_000_000
    var cropPacketPending:(id:Int,stamp:UInt64,path:String,rect:CGRect,gen:UInt64)?
    var cropPacketIntent:(rect:CGRect,path:String,automatic:Bool,measured:Bool,epoch:UInt64,opening:UInt64)?   // unfulfilled crop request kept across token retry/refresh
    // One manual request may wait behind a running automatic scan. Its
    // detector token also fences every cancel/invalidation, including same-path reuse.
    var queuedManualCrop:(path:String,opening:UInt64,epoch:UInt64,token:Int)?
    func finishQueuedManualCrop(terminal:Bool,decisive:Bool,usable:Bool) {
        guard let queued=queuedManualCrop else{return}
        if usable {queuedManualCrop=nil;return}
        guard terminal else{return}
        queuedManualCrop=nil
        guard !decisive,!cropDetector.isPending,!presentationIsQuitting,!cropDetectionStopped,
              !mediaTransitionPending,!menuCropOwnsSelection,
              queued.path==currentFilePath,queued.opening==cropSourceOpening,
              queued.epoch==cropMeasurementEpoch,queued.token==cropDetector.retryToken else{return}
        // The completed automatic batch remains automatic. Only this new
        // invocation obtains the detector's fresh/manual sample semantics.
        reDetectCrop()
    }
    var cropMeasurementEpoch:UInt64=0
    var cropSourceOpening:UInt64=0
    var cropReceiverSeekToken:String?
    var cropSeekFenceActive=false
    var cropFreshMeasurementRequired=false
    func fenceCropMeasurementForSeek() {
        queuedManualCrop=nil
        guard !embeddedBackend,!vrModeEnabled,!surfaceToolsEnabled,Self.gorFitScriptActive else{return}
        guard !cropSeekFenceActive else{return}
        cropSeekFenceActive=true;cropMeasurementEpoch &+= 1
        // A manual measurement is stale after seek too; explicit reset is not a measurement.
        let staleMeasurement=manualRedetectInFlight || cropDetector.isPending
        manualRedetectInFlight=false
        cropDetector.invalidateMeasurementContext()
        if staleMeasurement {cropFreshMeasurementRequired=true}
        if cropPacketIntent?.measured==true {
            dropCropPacketIntent();cancelCropMotion()
            cropFreshMeasurementRequired=true
            wtCropRetry[currentFilePath]=nil
        }
    }
    var cropDetectionStopped=false
    func stopCropFreshFollowthrough() {
        queuedManualCrop=nil
        cropSearchWake &+= 1;cropSearchWakePending=false
        cropFreshFollowup &+= 1
        cropFreshMeasurementRequired=false
        cropDetectionStopped=true
    }
    var cropFreshFollowup:UInt64=0
    func scheduleCropFreshFollowthrough(_ attempt:Int=0) {
        guard !presentationIsQuitting,!cropDetectionStopped,cropFreshMeasurementRequired,!currentFilePath.isEmpty,!menuCropOwnsSelection else{return}
        cropFreshFollowup &+= 1
        let ticket=cropFreshFollowup,path=currentFilePath,opening=cropSourceOpening,measurement=cropMeasurementEpoch
        let delay=[0.05,0.5,2.0][min(attempt,2)]
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard let self,self.cropFreshFollowup==ticket,self.currentFilePath==path,
                  self.cropSourceOpening==opening,self.cropMeasurementEpoch==measurement,
                  !self.presentationIsQuitting,!self.cropDetectionStopped,self.cropFreshMeasurementRequired,!self.mediaTransitionPending,!self.menuCropOwnsSelection else{return}
            if self.cropDetector.isPending {return} // an existing fresh scan owns completion/retry
            if self.isPlaying,!HeatTelemetry.thermalPressure,self.cropDetector.isMainPlaybackReady(),
               self.videoDisplayW>0,self.videoDisplayH>0 {
                self.startAutomaticCropDetection(needsRedetect:true)
                if self.cropDetector.isPending {return}
            }
            if attempt<2 {self.scheduleCropFreshFollowthrough(attempt+1)}
            else {self.showCropDetectOSD("crop waiting for a fresh measurement")}
            // Three bounded admission attempts only. Playback/dims/user events retain their existing triggers.
        }
    }
    var cropPacketIntentGen:UInt64=0   // bumped on every set/drop so delayed retries and late replies die with the intent they served
    var cropPacketSampleSequence:UInt64=0
    var cropPacketFinal:(token:String,path:String,intent:UInt64,motion:UInt64,sequence:UInt64,crop:String,rect:CGRect)?
    var cropConfirmedIdentity:(session:String,path:String,opening:UInt64,intent:UInt64,token:String)?
    // Last source-command acceptance in this opening, not a displayed frame and not current-target success.
    // Keep through failed newer intents/token rotations so automatic narrowing cannot erase its protection.
    var cropSourceAcceptanceAnchor:(session:String,path:String,opening:UInt64,rect:CGRect)?
    var cropNarrowingPolicyAnchor:CGRect? {
        guard usesCropCommandReceipts else{return cropRect}
        if let anchor=cropSourceAcceptanceAnchor,anchor.session==cropBoundLaunchSession,
           anchor.path==currentFilePath,anchor.opening==cropSourceOpening {
            return anchor.rect == Self.fullSourceCrop ? nil:anchor.rect
        }
        return cropCommandInFlight ? cropRect:nil
    }
    func cropMayAutomaticallyReplaceTarget(_ rect:CGRect)->Bool {
        guard let anchor=cropNarrowingPolicyAnchor else{return true}
        return rect.minX <= anchor.minX && rect.minY <= anchor.minY && rect.maxX >= anchor.maxX && rect.maxY >= anchor.maxY
    }
    var usesCropCommandReceipts:Bool {!embeddedBackend && !vrModeEnabled && !surfaceToolsEnabled && Self.gorFitScriptActive}
    /// Receiver command acceptance, never displayed-frame evidence. A new target invalidates the old identity.
    var commandAcceptedCropRect:CGRect? {
        guard let identity=cropConfirmedIdentity,identity.session==cropBoundLaunchSession,
              identity.path==currentFilePath,identity.opening==cropSourceOpening,
              identity.intent==cropPacketIntentGen,identity.token==cropPacketToken else{return nil}
        return cropConfirmedRect
    }
    var cropCommandInFlight:Bool {
        guard let intent=cropPacketIntent,intent.path==currentFilePath,intent.opening==cropSourceOpening,
              (!intent.measured || intent.epoch==cropMeasurementEpoch) else{return false}
        return cropMotionActive || cropPacketPending != nil || (cropPacketFinal != nil && cropPacketAcceptance=="awaiting")
    }
    /// Planning may coalesce active work; only accepted non-full crop may suppress a settled search.
    var cropSearchOwnsSelection:Bool {
        if !usesCropCommandReceipts {return cropRect != nil}
        if cropReceiptOwnsAutoSearch {return true}
        if cropCommandInFlight {return true}
        return commandAcceptedCropRect.map{$0 != Self.fullSourceCrop} ?? false
    }
    /// Pending final acceptance: a final crop command was sent and its receipt has not been seen, or the bounded recovery gave up for this player/load/intent. The automatic search is
    /// silent in both states. This is neither accepted nor a success, and says nothing about full versus non-full (`commandAcceptedCropRect` stays the only accepted source).
    var cropReceiptKey:CropReceiptKey {CropReceiptKey(session:cropBoundLaunchSession,path:currentFilePath,opening:cropSourceOpening,intent:cropPacketIntentGen)}
    var cropReceiptGate=CropReceiptGate()
    var cropReceiptOwnsAutoSearch:Bool {
        usesCropCommandReceipts && cropReceiptGate.ownsAutoSearch(cropReceiptKey,now:ProcessInfo.processInfo.systemUptime)
    }
    /// A receipt deadline passed or the receiver answered partial/failed. Typed status once the existing idempotent recovery has no attempt left; true = recovery may still run.
    @discardableResult
    func noteCropReceiptMissed(resendLimit:Int=CropReceiptGate.recoveryDelays.count) -> Bool {
        let exhausted=CropReceiptRecovery.exhausted(recoveryGen:cropCommandRecoveryGen,intentGen:cropPacketIntentGen,attempts:cropCommandRecoveryAttempts,resendLimit:resendLimit)
        let status=cropReceiptGate.missed(cropReceiptKey,recoveryExhausted:exhausted,now:ProcessInfo.processInfo.systemUptime)
        if status == .unresolved {
            cropDetector.resetLastFile()
            print("[crop-receipt] unresolved: recovery bound reached; automatic search silent for this load until an explicit detect")
            return false
        }
        return true
    }
    var cropMayRedriveIdenticalTarget:Bool {
        usesCropCommandReceipts && !cropCommandInFlight && commandAcceptedCropRect != cropRect
    }
    var cropReassertableRect:CGRect? {
        if !usesCropCommandReceipts {return cropRect}
        guard !cropCommandInFlight,let rect=commandAcceptedCropRect,rect != Self.fullSourceCrop else{return nil}
        return rect
    }
    var cropConfirmedRect:CGRect? // receiver command/readback acceptance, NOT a displayed-frame receipt
    var cropPacketAcceptance="unresolved"
    // Launch-session high water is not reset by same-path reopen or socket reconnect.
    // A receiver restart needs the launch nonce contract, never a lower counter override.
    var cropReceiverCount:Int64=0
    var cropReceiverSeekGeneration:Int64=0
    func validatedCropReceiverCount(_ data:Any?,_ arrivalStamp:UInt64)->Int64? {
        guard cropBoundLaunchSession==Self.cropPacketSession,arrivalStamp==cropPacketLocalStamp,!mediaTransitionPending,
              let state=PlayerCropEpoch.decode(data),state.session==Self.cropPacketSession,
              state.path==currentFilePath,
              state.count>=cropReceiverCount,
              state.seekGeneration>=cropReceiverSeekGeneration,state.seekGeneration<=state.count,
              (state.count>cropReceiverCount || state.seekGeneration==cropReceiverSeekGeneration) else{return nil}
        return state.count
    }
    func noteReceiverCropSeek(_ data:Any?,_ count:Int64) {
        guard count>cropReceiverCount else{return}
        cropReceiverCount=count
        guard let state=PlayerCropEpoch.decode(data),state.seekGeneration>cropReceiverSeekGeneration else{return}
        let seek=state.seekGeneration
        cropReceiverSeekGeneration=seek
        cropReceiverSeekToken=Self.cropPacketSession+":"+String(count)
        // Only a validated forward receiver boundary may cancel a current measurement.
        cropSeekFenceActive=false
        fenceCropMeasurementForSeek()
        scheduleCropFreshFollowthrough()
    }
    func noteCropPacketReceipt(_ data:Any?) {
        guard let expected=cropPacketFinal,let r=PlayerCropReceipt.decode(data),
              r.token==expected.token,r.path==expected.path,
              r.intent==String(expected.intent),r.motion==String(expected.motion),
              r.sequence==String(expected.sequence),r.crop==expected.crop,
              expected.path==currentFilePath,expected.token==cropPacketToken,
              expected.intent==cropPacketIntentGen,expected.motion==cropMotionGeneration else{return}
        let source:String?=r.source,geometry:String?=r.geometry
        let policySatisfied=r.policySatisfied
        if source=="accepted" && policySatisfied {
            guard cropReceiptGate.accept(cropReceiptKey,now:ProcessInfo.processInfo.systemUptime) else {
                print("[crop-receipt] stale receipt ignored: no pending final for this player/load/intent");return
            }
        }
        if source=="accepted" {
            let tag="\(expected.token)|\(expected.intent)|\(expected.motion)|\(expected.sequence)"
            if cropLayoutReadback?.tag != tag {
                cropLayoutReadback=(tag,expected.intent,expected.crop)
                pollEngine.requestCropLayoutReadback(tag)
            }
            cropSourceAcceptanceAnchor=(cropBoundLaunchSession,currentFilePath,cropSourceOpening,expected.rect)
            // Source acceptance arrives only after Lua's source-layout event or
            //500ms fallback. Use the same explicit window-fit caller as stereo;
            // a missing tagged polling batch must not suppress the native fit.
            // Fullscreen keeps its existing deferred window ownership.
            if geometry == "accepted",let aspect=cropWindowAspect(expected.rect) {
                refitWindowForCrop(aspect:aspect)
            }
        }
        if source=="accepted" && policySatisfied {
            cropConfirmedRect=expected.rect
            cropConfirmedIdentity=(cropBoundLaunchSession,currentFilePath,cropSourceOpening,expected.intent,expected.token)
        }
        cropPacketAcceptance=source=="accepted" && policySatisfied ? "accepted":"partial-or-failed"
        if cropPacketAcceptance=="accepted" {
            cropPacketIntent=nil;cropPacketFinal=nil
            showCropDetectOSD("crop command accepted")
        } else {
            cropDetector.resetLastFile() // a later natural trigger may re-measure; no new scan loop
            if noteCropReceiptMissed() {scheduleCropCommandRecovery()}
            showCropDetectOSD("crop not confirmed: source \(source ?? "missing"), window \(geometry ?? "missing")")
            print("[crop-receipt] unresolved source=\(source ?? "missing") geometry=\(geometry ?? "missing")")
        }
    }
    /// A final command whose receipt never arrived (no accepted/partial verdict at all) is re-sent at most
    /// once per intent: every re-send replays the window refit for the same target, and the owner log showed
    /// four identical refits per crop. A real receipt verdict still uses the full recovery schedule.
    static let receiptMissingResendLimit=1
    func scheduleReceiptMissingRecovery() {
        if cropCommandRecoveryGen==cropPacketIntentGen,cropCommandRecoveryAttempts>=Self.receiptMissingResendLimit {
            print("[crop-receipt] receipt still missing after \(cropCommandRecoveryAttempts) re-send; not re-sending the same crop again");return
        }
        scheduleCropCommandRecovery()
    }
    var cropCommandRecoveryGen:UInt64=0
    var cropCommandRecoveryAttempts=0
    var cropCommandRecoveryPending:UInt64?
    func scheduleCropCommandRecovery() {
        guard usesCropCommandReceipts,!presentationIsQuitting,!cropDetectionStopped,
              let intent=cropPacketIntent,intent.path==currentFilePath,intent.opening==cropSourceOpening,
              (!intent.measured || intent.epoch==cropMeasurementEpoch),!mediaTransitionPending,
              (!menuCropOwnsSelection || intent.rect==Self.fullSourceCrop) else{return}
        let gen=cropPacketIntentGen
        if cropCommandRecoveryGen != gen {cropCommandRecoveryGen=gen;cropCommandRecoveryAttempts=0;cropCommandRecoveryPending=nil}
        guard cropCommandRecoveryAttempts<CropReceiptGate.recoveryDelays.count,cropCommandRecoveryPending==nil else{return}
        cropCommandRecoveryAttempts+=1;cropCommandRecoveryPending=gen
        let attempt=cropCommandRecoveryAttempts,path=currentFilePath,opening=cropSourceOpening
        let delay=CropReceiptGate.recoveryDelays[attempt-1]
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard let self,self.cropCommandRecoveryPending==gen,self.cropCommandRecoveryGen==gen else{return}
            self.cropCommandRecoveryPending=nil
            guard !self.presentationIsQuitting,!self.cropDetectionStopped,self.cropPacketIntentGen==gen,
                  self.currentFilePath==path,self.cropSourceOpening==opening,
                  let current=self.cropPacketIntent,current.path==path,current.opening==opening,
                  (!current.measured || current.epoch==self.cropMeasurementEpoch),!self.mediaTransitionPending,
                  (!self.menuCropOwnsSelection || current.rect==Self.fullSourceCrop),
                  !self.cropCommandInFlight else{return}
            self.requestRealCrop(current.rect,resuming:gen)
        }
    }
    var cropPacketTokenAttempts=0   // per opening; bounds timeout and epoch-refresh retries
    static let cropPacketMaxTokenAttempts=8
    func invalidateCropPacketToken(_ stamp:UInt64) {
        cropPacketLocalStamp=stamp
        fenceCropPacketTransport()
    }
    /// A transport fence (reconnect, start-file, epoch rotation) kills the
    /// token, the in-flight query and any running motion, but never the desire:
    /// an unchanged intent re-acquires a token so the crop still lands. A new
    /// opening/user action drops the intent separately (dropCropPacketIntent).
    func fenceCropPacketTransport() {
        cropPacketToken=nil;cropPacketPending=nil;cropPacketFinal=nil;cropPacketAcceptance="unresolved"
        cancelCropMotion()
        if let intent=cropPacketIntent,intent.path==currentFilePath,intent.opening==cropSourceOpening,
              (!intent.measured || intent.epoch==cropMeasurementEpoch),!mediaTransitionPending,
           (!menuCropOwnsSelection || intent.rect==Self.fullSourceCrop) {
            requestCropPacketToken(intent.rect)
        }
    }
    func requestCropPacketToken(_ rect:CGRect) {
        guard cropBoundLaunchSession==Self.cropPacketSession,cropPacketPending==nil,!currentFilePath.isEmpty else{return}
        guard cropPacketQueryId<9_196_999_999 else {print("[crop-receipt] token request identity exhausted; unresolved");return}
        cropPacketQueryId+=1 // launch-monotonic; never reuse a wire identity after wrap
        let id=cropPacketQueryId,stamp=cropPacketLocalStamp,path=currentFilePath,gen=cropPacketIntentGen
        cropPacketPending=(id,stamp,path,rect,cropPacketIntentGen)
        if let bytes=try? JSONSerialization.data(withJSONObject:["command":["get_property","user-data/gor/crop-epoch-state"],"request_id":id]),let text=String(data:bytes,encoding:.utf8) {persistentConnection.write(text)}
        DispatchQueue.main.asyncAfter(deadline:.now()+CropReceiptGate.tokenDeadline) { [weak self] in
            guard let self,let pending=self.cropPacketPending,pending.id==id,pending.gen==gen,
                  pending.stamp==stamp,pending.path==path,self.cropPacketIntentGen==gen,
                  self.cropPacketLocalStamp==stamp,self.currentFilePath==path else{return}
            self.cropPacketPending=nil // Fail closed, no packet from an unbound token.
            self.retryCropPacketIntent() // The crop request survives a lost/slow token reply.
        }
    }
    func acceptCropPacketToken(_ id:Int,_ ok:Bool,_ data:Any?,_ arrivalStamp:UInt64) {
        // Request authority comes BEFORE data can affect any scan, intent, or high water.
        guard let pending=cropPacketPending,pending.id==id,pending.gen==cropPacketIntentGen,
              pending.stamp==cropPacketLocalStamp,pending.stamp==arrivalStamp,
              pending.path==currentFilePath,!mediaTransitionPending else{return}
        guard ok,let count=validatedCropReceiverCount(data,arrivalStamp) else {
            cropPacketPending=nil;retryCropPacketIntent();return
        }
        noteReceiverCropSeek(data,count)
        // Processing a fresh seek may have invalidated this measured request.
        guard cropPacketPending?.id==id,cropPacketIntentGen==pending.gen else{return}
        cropPacketPending=nil
        cropPacketToken=Self.cropPacketSession+":"+String(count)
        requestRealCrop(pending.rect,resuming:pending.gen)
    }
    /// Bounded retry for an unfulfilled crop intent: token reply timeout,
    /// refused token validation, or an observed epoch rotation (script reload).
    func retryCropPacketIntent() {
        // fullSource (reset/uncrop) comes from the user/menu itself; menu ownership suppresses only automatic crops
        guard let intent=cropPacketIntent,intent.path==currentFilePath,intent.opening==cropSourceOpening,
              (!intent.measured || intent.epoch==cropMeasurementEpoch),!mediaTransitionPending,
              (!menuCropOwnsSelection || intent.rect==Self.fullSourceCrop) else{cropPacketIntent=nil;return}
        guard cropPacketToken==nil,cropPacketPending==nil else{return}
        guard cropPacketTokenAttempts<Self.cropPacketMaxTokenAttempts else{
            print("[croptoken] token retries exhausted for this opening; crop intent kept for the next explicit request")
            return
        }
        cropPacketTokenAttempts+=1
        let gen=cropPacketIntentGen
        DispatchQueue.main.asyncAfter(deadline:.now()+Double(cropPacketTokenAttempts)) { [weak self] in
            guard let self,self.cropPacketToken==nil,self.cropPacketPending==nil,
                  self.cropPacketIntentGen==gen,
                  let current=self.cropPacketIntent,current.path==self.currentFilePath,current.opening==self.cropSourceOpening,
                  (!current.measured || current.epoch==self.cropMeasurementEpoch),!self.mediaTransitionPending else{return}
            self.requestCropPacketToken(current.rect)
        }
    }
    /// An epoch rotation observed over IPC (script reload/on_load) is a
    /// transport fence: the intent survives and re-acquires, so a reload during
    /// the first query or mid-motion cannot silently lose the crop (the
    /// transitionCrop sameCrop early-return would never re-drive it).
    func noteCropEpochRotation(_ data:Any?,_ arrivalStamp:UInt64) {
        // Observation route shares the exact same stamp/session/path/count validation.
        guard let count=validatedCropReceiverCount(data,arrivalStamp) else{return}
        let forward=count>cropReceiverCount
        noteReceiverCropSeek(data,count)
        let identity=Self.cropPacketSession+":"+String(count)
        if !forward || cropPacketToken==identity {return}
        fenceCropPacketTransport()
    }
    var mediaTransitionPending=false
    var mediaTransitionLoaded=false
    var mediaTransitionNeedsFit=false
    func beginMediaTransition(suspendRender:Bool=true) {
        cropPacketToken=nil;dropCropPacketIntent()
        cancelCropMotion() // Fence pending samples before ordered load/stop/quit commands.
        mediaTransitionPending=true;mediaTransitionLoaded=false;mediaTransitionNeedsFit=false
        if suspendRender {
            vr180Controller?.invalidateAutoFitEntry()
            (ThreeDRuntime.coordinator as? ThreeDRenderCoordinator)?.setMediaTransitionPending(true)
            ThreeDPrepareRuntime.launcher?.cancelForMediaTransition()
        }
        ipcCommand(#"{"command":["set_property","user-data/gor/media-transition",true]}"#)
        ipcCommand(#"{"command":["script-message-to","gor_fit","cancel"]}"#)
        ipcCommand(#"{"command":["script-message-to","vr180_look","vr180-look-cancel-fit"]}"#)
        cropDetector.cancel();deferredWindowRefitAspect=nil
    }
    func finishMediaTransition() {
        mediaTransitionPending=false;mediaTransitionNeedsFit=true
        (ThreeDRuntime.coordinator as? ThreeDRenderCoordinator)?.setMediaTransitionPending(false)
        ipcCommand(#"{"command":["set_property","user-data/gor/media-transition",false]}"#)
        // Both geometry writers park while the media transition is pending. Replay only the final mode's fit.
        if vrModeEnabled {
            stereoGeometryKey="";refreshStereoMenuGeometry(force:true)
            appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)
        } else if let a=deferredWindowRefitAspect {deferredWindowRefitAspect=nil;refitWindowForCrop(aspect:a)}
    }
    func refreshStereoMenuGeometry(force: Bool = false) {
        guard !mediaTransitionPending else { return }
        guard vrModeEnabled else {
            if stereoWindowOwned { ipcCommand(#"{"command":["set_property","user-data/gor/stereo-window-owned",false]}"#) }
            stereoWindowOwned = false; stereoGeometryKey = ""
            return
        }
        // Never feed the output window's aspect back as SOURCE metadata.
        guard let source = d3CroppedEyeAspect(vr180Controller?.flatUIEyeAspect ?? stereoProjectionBaseAspect ?? nativeVideoAspect.map({ $0 * 0.5 })),source>0 else { return }
        guard let p = StereoMenuGeometry.plan(sourceAspect:source,aspectOverride:stereoManualAspect,
            cropAspect:stereoMenuCropAspect,gap:effectiveVrGap?.value ?? 0) else { return }
        // Both flat and projected stereo use this target. Leaving projection to the generic
        // packed-video follower retains a stale aspect after SBS -> VR or reset.
        let owns = vrModeEnabled
        if owns != stereoWindowOwned { ipcCommand("{\"command\":[\"set_property\",\"user-data/gor/stereo-window-owned\",\(owns)]}") }
        stereoWindowOwned = owns
        let viewport=StereoMenuGeometry.viewport(p,detected:visualCropRect,menuOwns:cropMenuOwnsPresentation)
        let key = "\(viewport.key):\(p.eyeAspect):\(owns):\(openingFitPending):\(videoLayoutRotation)"
        guard force || key != stereoGeometryKey else { return }
        stereoGeometryKey = key
        guard publishSurfaceWindowCrop(x:viewport.scaleX,y:viewport.scaleY,cx:viewport.centerX,cy:viewport.centerY) else { return }
        if owns && !stereoRestorePending {
            let pairAspect = Int(videoLayoutRotation) % 180 == 0 ? viewport.windowAspect : 1/viewport.windowAspect
            // Music mode: the pair (two covers side by side plus the gap) is what the music window shows; reconcileMusicWindow sizes it.
            if isMusicMode { musicStereoPairAspect = pairAspect; reconcileMusicWindow() } else { refitWindowForCrop(aspect: pairAspect) }
        }
        appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds:bounds)
    }
    func noteAspectMenuSelection(_ ratio: Double?) {
        if vrModeEnabled, stereoMenuOriginalFrame == nil { stereoMenuOriginalFrame = window?.frame }
        if vrModeEnabled, stereoProjectionBaseAspect == nil { stereoProjectionBaseAspect = nativeVideoAspect.map { $0 * 0.5 } }
        // Reset returns to the measured current film, never a saved window from an older ratio.
        // A previous restore must not block subsequent automatic or manual stereo geometry.
        stereoRestorePending = false
        stereoManualAspect = ratio
        stereoGeometryKey = ""
        refreshStereoMenuGeometry(force:true)
        if !vrModeEnabled { refitWindowForCrop(aspect:ratio ?? manualMenuCropAspect ?? nativeVideoAspect) }
        appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds:bounds)
    }
    @discardableResult
    func publishSurfaceWindowCrop(x:Double,y:Double,cx:Double=0.5,cy:Double=0.5) -> Bool {
        guard let (w,h)=surfaceDrawableReceipt() else { surfaceCropAwaitingDrawable=true;print("[surface-anchor] drawable receipt unavailable; crop refit held");return false }
        let a=nativeVideoAspect ?? 1, crop=manualMenuCropAspect
        let sx=crop.map { min(1,$0/a) } ?? x, sy=crop.map { min(1,a/$0) } ?? y
        let p=(scaleX:"\(sx)|\(cx)|\(w)",scaleY:"\(sy)|\(cy)|\(h)")
        // One message, one shader push (set surface-crop-atomic, owner 2026-12-04 01:16). As two messages (menu-crop, then bar-crop)
        // mpv could draw the state between them: the film domain reset to the whole frame, the film smaller than its window. That
        // flicker ran on every crop-motion step and every head-tracking / blink toggle. "-" = no bar crop (the menu owns it).
        let bar = cropMenuOwnsPresentation ? nil : visualCropRect
        let b = bar.map { ["\($0.minX)", "\($0.minY)", "\($0.width)", "\($0.height)"] } ?? ["-", "-", "-", "-"]
        let args: [String] = ["script-message-to", "vr180_look", "vr180-look-surface-crop", p.scaleX, p.scaleY] + b
        ipcCommand(MPVCommand.make(args))
        return true
    }
    func flatEyeContentBounds(_ band: CGRect) -> CGRect {
        guard vr180Controller?.isFlatStereo == true,
              let aspect = StereoMenuGeometry.plan(sourceAspect:vr180Controller?.flatUIEyeAspect ?? 1,aspectOverride:stereoManualAspect,cropAspect:stereoMenuCropAspect,gap:effectiveVrGap?.value ?? 0)?.eyeAspect, aspect > 0 else {return band}
        let domain = cropMenuOwnsPresentation ? nil:visualCropRect
        let ar=CGFloat(aspect)*(domain.map {$0.width/$0.height} ?? 1)
        if ar > band.width/band.height {
            let h=band.width/ar
            return CGRect(x:band.minX,y:band.midY-h/2,width:band.width,height:h)
        }
        let w=band.height*ar
        return CGRect(x:band.midX-w/2,y:band.minY,width:w,height:band.height)
    }
    var stereoPanelBounds: CGRect {
        visiblePictureBounds == .zero ? bounds:visiblePictureBounds
    }

    func reflowVideoFramePanel(_ view: NSView, padL: CGFloat, padR: CGFloat, padT: CGFloat, base: CGRect) {
        // padL/padT are design-space inputs; padR is a legacy caller hint.
        // One source owns panel clearances: the left/right gaps to
        // spine/sidebar stay equal at every layout scale.
        _ = padR
        let leftPad = PhotonFont.chromeValue(padL)
        let rightPad = IconBarFit.panelPadR(padL: padL)
        let topPad = PhotonFont.chromeValue(padT)
        view.frame = CGRect(x: base.minX + leftPad, y: base.minY + topPad,
                            width: base.width - leftPad - rightPad, height: base.height - topPad * 2)
    }

    var musicModeController: MusicModeController?
    var musicPanel: MusicPanel? { musicModeController?.musicPanel }
    var musicController: MusicController? { musicModeController?.musicController }
    var isMusicMode: Bool { musicModeController?.isMusicMode ?? false }
    func toggleMusicMode() { musicModeController?.toggleMusicMode() }
    /// Music-mode exit (owner 2026-12-02 15:02: "spotless, as when it first opened"): the player comes back as at launch. The poll
    /// writes time-pos/duration only while mpv reports them, so the last song's time stayed in the sidebar once mpv went idle,
    /// and the spine kept the song title. Same reset as stopStream's readout part.
    /// Owner 2026-12-03 03:08: the title and the time still came back (a poll reply gathered before mpv took the "stop").
    /// Owner 2026-12-03 08:21: the title stayed empty, the time came back. The hold of set window-geometry-truth ended on the
    /// first reply without a path (idle) or after 3 s, and the time/duration the poll still carried for the song were written
    /// again. readoutHold now ends only when mpv reports another, non-empty path (the next open); until then the poll writes
    /// no title, time or duration. Log: [readout] hold ... / released.
    func clearPlaybackReadout() {
        currentTime = 0; duration = 0
        spineUI.setTitle("")
        sidebarUI.update(currentTime: 0, duration: 0, progress: 0, volume: volume)
        readoutHold = currentFilePath
        print("[readout] hold after music mode (path \(currentFilePath.isEmpty ? "none" : "kept"))")
    }
    var readoutHold: String?

    /// Mode change between film and music (owner 2026-12-03 08:21: film -> music mode showed a square window with a 16:9 UI
    /// until the first song loaded). The UI frame (applyVideoFrame) takes the first aspect it has from
    /// stereoManualAspect / manualMenuCropAspect / nativePresentedCropAspect / the displayed crop / videoLayoutAspect, and only
    /// then the display size music mode sets (820x820). The film's aspect and crop survived the "stop", because idle mpv
    /// reports no new path and only a new path ran the file-change reset. Entering and leaving music mode now run the picture
    /// part of that reset, so the UI frame comes from the music window (820x820) at entry and from the idle window at exit.
    func resetPictureAspectForModeChange(enteringMusic: Bool) {
        resetCropForOpening()
        cropDetector.cancel(); cropDetector.resetLastFile()
        nativeVideoAspect = nil; videoLayoutAspect = nil; videoLayoutRotation = 0
        musicStereoPairAspect = nil; musicCoverAspect = nil; musicCoverReturnPending = false
        musicWindowIssue = (0, 0, 0); musicWindowLastFrame = .zero
        if enteringMusic { musicWindowExitInProgress = false }
        // The UI frame's real source (owner 2026-12-03 19:15, the fifth report of a square player with a 16:9 UI): while vr180-look
        // draws the 2D film (head tracking / blink camera on, log "shader variant ... extended (blink_active=true)"), applyVideoFrame
        // takes the UI rectangle from vr180-look's film-frame receipt (committedFilmFrame: frameW/frameH as fractions of the window),
        // not from the aspect state the earlier sets reset. After "stop" idle mpv publishes no new receipt, so the film's 16:9 fraction
        // stayed and was laid over the square window until the first cover's receipt replaced it. A mode change is a media change:
        // the same film identity reset a file change runs (clear the receipt, hold receipts until mpv reports the next path).
        beginFilmIdentity()
        print("[music-mode] picture aspect reset (\(enteringMusic ? "enter" : "exit"))")
    }

    // ---- Music-mode window (docs/architecture/WINDOW-GEOMETRY.md) ----
    // Scope (owner 2026-12-03 08:21, "we are not changing behaviour"): gor-fit's new-file geometry sizes the music window to each
    // cover, as designed. This reconcile acts only where 3D owns the music window: the pair while 3D is on, and the way back
    // to the cover's own aspect after 3D off (musicCoverReturnPending). It no longer writes on a plain cover open (log 08:21:
    // a second writer, 904x820 next to gor-fit's 819x743). Derived on every poll, so a closed gate only delays the write. One
    // writer (AppDelegate.issueFencedGeometry); height kept, width = height x aspect, scaled down to stay inside the usable
    // screen. A retry waits until the window has stopped moving (log 08:21: three writes of 1819x820 while gor-fit's spring was
    // still on its way), at most 3 per aspect.
    var musicCoverAspect: Double?
    var musicStereoPairAspect: Double?
    var musicCoverReturnPending = false
    var musicWindowExitInProgress = false
    var musicWindowIssue: (key: Int, count: Int, at: TimeInterval) = (0, 0, 0)
    var musicWindowLastFrame: NSRect = .zero
    /// Music mode in fullscreen (owner 2026-12-03 16:20, "the cover image must keep its original aspect ratio"): keepaspect no is the
    /// music window's rule (the window has the cover's aspect); in fullscreen the screen does not, so mpv keeps the cover's aspect
    /// while fullscreen and goes back to the window rule on exit. Leaving music mode sets keepaspect yes itself.
    func musicFullscreenAspectLock(_ fullscreen: Bool) {
        guard isMusicMode, !embeddedBackend else { return }
        // Through vr180-look (set music-fs-3d, owner 2026-12-04 16:22): with 3D on a cover the shader owns the fit and needs
        // keepaspect no; a direct "yes" here boxed the pair small in the screen centre until Shift+R. vr180-look writes it at once
        // when it does not own the fit, or keeps it for when 3D goes off.
        ipcCommand(MPVCommand.make(["script-message-to", "vr180_look", "vr180-look-keepaspect", fullscreen ? "yes" : "no"]))
        print("[music-mode] fullscreen=\(fullscreen): keepaspect \(fullscreen ? "yes" : "no")")
        appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
        _ = applyVideoFrame(bounds: bounds)
    }
    func reconcileMusicWindow() {
        guard isMusicMode, !musicWindowExitInProgress, !mediaTransitionPending else { return }
        let wanted = vrModeEnabled ? musicStereoPairAspect : (musicCoverReturnPending ? musicCoverAspect : nil)
        guard let aspect = wanted, aspect.isFinite, aspect > 0.1, aspect < 10,
              let delegate = NSApp.delegate as? AppDelegate, !delegate.windowGeometryTransitionActive,
              !delegate.pictureInPictureActive, delegate.playerFullscreenState != true,
              NSEvent.pressedMouseButtons & 1 == 0,
              let win = window, let screen = win.screen ?? NSScreen.main else { return }
        let f = win.frame
        guard f.width > 1, f.height > 1 else { return }
        let moving = !f.equalTo(musicWindowLastFrame); musicWindowLastFrame = f
        if abs(Double(f.width / f.height) - aspect) / aspect <= 0.01 {
            musicWindowIssue.count = 0
            if !vrModeEnabled { musicCoverReturnPending = false }
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let key = Int((aspect * 10000).rounded())
        // Owner 2026-12-03 16:20: music mode -> 3D adapted very slowly (height first, then width) with a beachball. Log: three pair
        // aspects in 0.4 s (2.0718, 2.0430, 2.0278, the 2D->3D margin still changing), each written at once while the previous ease
        // was moving, so the window stopped at 854x743 and took two fenced retries. Now a write waits until the window is still,
        // for a new aspect too; the margin itself is constant since set music-frame-fs (vr180-look gor_d3_update_margin).
        guard !moving else { return }
        if key == musicWindowIssue.key {
            guard now - musicWindowIssue.at > GorClampFence.ackTimeout + GorClampFence.landingTimeout + 0.1, musicWindowIssue.count < 3 else { return }
        } else {
            musicWindowIssue = (key, 0, 0)
        }
        let vf = screen.visibleFrame
        var h = f.height, w = h * CGFloat(aspect)
        let scale = min(1, vf.width / w, vf.height / h)
        w = (w * scale).rounded(); h = (h * scale).rounded()
        let target = NSRect(x: max(vf.minX, min(f.midX - w / 2, vf.maxX - w)), y: max(vf.minY, min(f.midY - h / 2, vf.maxY - h)), width: w, height: h)
        guard let geom = GorOpeningFit.clampGeometry(frame: target, screen: screen) else { return }
        musicWindowIssue.count += 1; musicWindowIssue.at = now
        print(String(format: "[music-window] %.0fx%.0f -> %.0fx%.0f aspect=%.4f source=%@ try=%ld", f.width, f.height, w, h, aspect,
                     vrModeEnabled ? "pair" : "cover", musicWindowIssue.count))
        delegate.issueFencedGeometry(geom, before: f, target: target, completion: nil)
    }
    /// Music-mode exit with 3D on (owner 2026-12-03 03:08, "SOLVE THIS RISK"): 3D goes off first, through the store like the menu's
    /// Off, while music mode still owns the window. MusicModeController waits until 3D reports off and only then leaves music
    /// mode (log 08:21: the 3D-off work ran after the exit's "stop" and the exit ease was cancelled at 1819x820 -> 1779x806).
    /// From here to the next entry the music window is not written.
    func leaveStereoForMusicExit() {
        musicWindowExitInProgress = true
        musicStereoPairAspect = nil; musicCoverAspect = nil; musicCoverReturnPending = false
        guard vrModeEnabled else { return }
        print("[music-exit] 3D on at exit: output off first")
        ThreeDStore.shared.dispatch(.setOutput(.off))
    }
    /// Music-mode entry check (owner 2026-12-03 17:21: square player, 16:9 UI after Cmd+minimize during a film). At 0.3, 0.9 and
    /// 1.6 s after entry the UI reads the mpv window again (AX sample, the path every UI follow uses) and logs its frame against
    /// the music window; at the second check, not landed -> the entry ease once more with the UI's frame as its start frame.
    func settleMusicEntryWindow(target: NSRect, step: Int = 0, start: NSRect? = nil) {
        let delays: [Double] = [0.3, 0.6, 0.7]
        guard step < delays.count else { return }
        let start = start ?? window?.frame ?? .zero
        DispatchQueue.main.asyncAfter(deadline: .now() + delays[step]) { [weak self] in
            guard let self, self.isMusicMode, let delegate = NSApp.delegate as? AppDelegate, let win = self.window else { return }
            delegate.boostOverlaySync(); delegate.syncOverlay()
            let f = win.frame
            let landed = abs(f.width - target.width) <= 2 && abs(f.height - target.height) <= 2
            print(String(format: "[music-entry] check %ld: UI window %.0fx%.0f, music window %.0fx%.0f%@", step + 1, f.width, f.height,
                         target.width, target.height, landed ? " landed" : ""))
            if landed { return }
            // Log 19:15: the first entry ease never moved the window (check 1 still the film frame); the re-send at check 2 settled
            // in 0.85 s with 21 ms steps. Re-send at check 1 when the window has not moved from where the entry started, and at check 2
            // as before; gor-fit now names what stopped a motion ("motion stopped by ..."), so the next log shows the first ease's end.
            let unmoved = abs(f.width - start.width) <= 2 && abs(f.height - start.height) <= 2
            if (step == 1 || (step == 0 && unmoved)), Self.gorFitScriptActive, !self.embeddedBackend, delegate.playerFullscreenState != true,
               let screen = win.screen ?? NSScreen.main,
               let to = GorOpeningFit.clampGeometry(frame: target, screen: screen),
               let from = GorOpeningFit.clampGeometry(frame: f, screen: screen) {
                print("[music-entry] ease re-sent with start frame")
                self.ipcCommand(MPVCommand.make(["script-message-to", "gor_fit", "animate", to, from]))
            }
            self.settleMusicEntryWindow(target: target, step: step + 1, start: start)
        }
    }
    /// Music-mode exit window check (owner 2026-12-02 15:02 and 2026-12-03: the window stayed square, or wide after 3D). The
    /// exit ease is gor-fit's (MusicModeCommands.leaveMusicMode). 1.6 s later this reads the window: landed -> one log line;
    /// not landed, and no other file has opened since -> the same ease again, with the window's frame now as its start frame.
    /// Log 08:21: the check's plain fenced write was refused ("animate refused during media-transition"), because idle mpv
    /// keeps the media-transition fence of the exit's "stop"; an ease with a start frame is an opening motion in gor-fit and
    /// runs through that fence, exactly like the exit ease itself. One more check after that, then a log line either way.
    func settleMusicExitWindow(target: NSRect, attempt: Int = 1) {
        let exitPath = currentFilePath
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            guard let self, !self.isMusicMode, self.currentFilePath == exitPath || self.currentFilePath.isEmpty,
                  let delegate = NSApp.delegate as? AppDelegate, !delegate.windowGeometryTransitionActive,
                  !delegate.pictureInPictureActive, delegate.playerFullscreenState != true,
                  NSEvent.pressedMouseButtons & 1 == 0,
                  let win = self.window, let screen = win.screen ?? NSScreen.main else { return }
            let f = win.frame
            if abs(f.width - target.width) <= 2, abs(f.height - target.height) <= 2 {
                print(String(format: "[music-exit] window %.0fx%.0f landed (check %ld)", f.width, f.height, attempt)); return
            }
            guard attempt < 3 else {
                print(String(format: "[music-exit] window %.0fx%.0f still not at %.0fx%.0f after %ld checks", f.width, f.height, target.width, target.height, attempt)); return
            }
            guard let to = GorOpeningFit.clampGeometry(frame: target, screen: screen),
                  let from = GorOpeningFit.clampGeometry(frame: f, screen: screen) else { return }
            print(String(format: "[music-exit] ease did not land: window %.0fx%.0f, target %.0fx%.0f; ease re-sent with start frame", f.width, f.height, target.width, target.height))
            if Self.gorFitScriptActive, !self.embeddedBackend {
                self.ipcCommand(MPVCommand.make(["script-message-to", "gor_fit", "animate", to, from]))
            } else {
                delegate.issueFencedGeometry(to, before: f, target: target, completion: nil)
            }
            self.settleMusicExitWindow(target: target, attempt: attempt + 1)
        }
    }

    var iptvModeController: IPTVModeController?
    var iptvPanel: IPTVPanel? { iptvModeController?.iptvPanel }
    var isIptvMode: Bool { iptvModeController?.isIptvMode ?? false }
    var iptvChannelTitle: String {
        get { iptvModeController?.iptvChannelTitle ?? "" }
        set { iptvModeController?.iptvChannelTitle = newValue }
    }
    func toggleIptvMode() {
        iptvModeController?.toggleIptvMode()
        if isIptvMode { wakeUI() } // reopening a chrome-faded panel must reveal it immediately
    }
    typealias HLSVariant = IPTVModeController.HLSVariant

    var isLive = false

    var originalBrightness: Float { brightness.originalBrightness }

    var autoPlayTried  = false
    var lastBufferGrowthNote = ""      // log dedupe only: the restart decision is unchanged
    var lastBufferGrowthSkipNote = ""
    var wtCropRetry: [String: (n: Int, t: TimeInterval, scannedEnd: Double)] = [:]   // retries per remembered wt file; 64 most recent, oldest evicted
    var bufferGrowthFolded = 0   // bounded count of growth events folded into an armed retry window (log lines 1,64,128,...)
    // At most one vetoed final-result recovery per opening. A scan may finish
    // after its safety window; dropping it must not permanently lock the file.
    var rejectedCropRetryAvailable = true
    func recoverRejectedAutomaticCrop(early:Bool,manual:Bool) {
        guard !early,!manual,!cropSearchOwnsSelection,CropDetector.isWTPlayback(currentFilePath) else {return}
        wtCropRetry[currentFilePath]=nil
        guard rejectedCropRetryAvailable else {
            print("[cropdetect] safety-veto recovery exhausted; full picture kept until a new explicit search")
            return
        }
        rejectedCropRetryAvailable=false
        cropDetector.resetLastFile()
        let path=currentFilePath,token=cropDetector.retryToken
        wtCropRetry[path]=(1,ProcessInfo.processInfo.systemUptime,lastSeekableEnd)
        let delay=Self.wtCropRetryDelay(attempt:1)
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard let self,self.currentFilePath==path,self.cropDetector.retryToken==token else {return}
            self.fireWTCropRetry(path,token:token)
        }
    }
    var lastSeekableEnd: Double = 0   // newest downloaded second the poll has published for the current wt file
    var lastVideoTrackID = 0   // last observed current-tracks/video/id; 0 = none observed for this file yet
    /// 199az: a crop is searched until found, and no give-up count. The first three attempts are the widening
    /// rounds: each one ends only when the scanner has decoded its samples, so a delay in front of it adds
    /// waiting and no evidence (owner session 20261213-173120: 2.2 + 5.1 + 10.1 s of the 38.8 s, while the four
    /// rounds themselves took 21.7 s). They come back at once; a stream that keeps refusing still backs off to 30 s.
    static func wtCropRetryDelay(attempt n: Int) -> Double { n <= 3 ? 0.5 : 30 }

    weak var appDelegate: AppDelegate?
    var subtitleModeScale=SubtitleModeScale(normal:SubtitleSizePreference.restored() ?? 1,pip:SubtitleSizePreference.restoredPiP())
    var pendingSubtitleModeScale:Double?
    var pendingSubtitleModePosition:Double?
    func synchronizeSubtitlePresentation(pictureInPicture:Bool) {
        ipcCommand(MPVCommand.make(["script-message-to", "gor_fit", "pip-mode", pictureInPicture ? "yes" : "no"]))
        guard let scale=subtitleModeScale.transition(to:pictureInPicture) else{
            subtitleView.setPictureInPictureTypography(pictureInPicture);return
        }
        pendingSubtitleModeScale=scale
        ipcCommand(MPVCommand.make(["set_property","sub-scale",scale]))
        subtitleView.setSubtitleFontScale(scale)
        subtitleView.setPictureInPictureTypography(pictureInPicture)
        let position=subtitleView.subtitlePositionProperty
        pendingSubtitleModePosition=position
        ipcCommand(MPVCommand.make(["set_property","sub-pos",position]))
        Diag.log("[subtitle-mode] pip=\(pictureInPicture) normal=\(subtitleModeScale.normal) pipScale=\(subtitleModeScale.pip) actual=\(subtitleView.typographyProbe)")
    }
    func acceptSubtitleScale(_ value:Double) {
        if let expected=pendingSubtitleModeScale {
            guard abs(expected-value)<0.000001 else{return} // late old-mode poll
            pendingSubtitleModeScale=nil
        }
        subtitleModeScale.accept(value)
        subtitleView.setSubtitleFontScale(value)
        SubtitleSizePreference.save(value,pictureInPicture:subtitleModeScale.pictureInPicture)
    }

    // MARK: - Init

    var usesEmbeddedThreeDIntent: Bool { embeddedBackend }
    var embeddedThreeDState: ((ThreeDState, [ThreeDEffect], UInt64) -> String?)?
    var embeddedThreeDAction: ((ThreeDAction) -> String?)?

    /// Renderer-time failures use the same native-entry OSD, after the
    /// host has checked current session/source/receipt/acceptance custody.
    func showNativeStereoProjectionRefusal(_ reason: String) {
        guard embeddedBackend else { return }
        nativeStereoRefusal(reason)
    }

    func nativeStereoRefusal(_ reason: String) {
        spineUI.showMPVOSD(reason, force: true)
        print("[engine] backend=gorav native-entry-refusal=\(reason)")
    }

    func dispatchNativeStereoIntent(_ action: ThreeDAction) {
        guard let apply=embeddedThreeDAction else {
            nativeStereoRefusal("native entry: opened-source adapter unavailable"); return
        }
        if let reason=apply(action) { nativeStereoRefusal(reason) }
    }

    let embeddedBackend:Bool
    var embeddedCommand:((String)->Void)?
    /// Typed host setter for session delays. Returns nil only when the session accepted the value, else a refusal reason.
    var embeddedDelay:((_ property:String,_ seconds:Double)->String?)?
    var embeddedSubtitleScale:((_ scale:Double)->String?)?
    var embeddedSubtitlePosition:((_ percent:Double)->String?)?
    /// Installed only with a real native session adapter. nil is an unavailable operation.
    var embeddedSourceCrop:((_ source:String,_ crop:CGRect)->String?)?
    /// Embedded track list rows for "sub" or "audio" from the current session's published surface; nil = unavailable.
    var embeddedTrackList:((_ type:String)->[(id:Int,title:String)]?)?
    var embeddedCropWindow:((_ frame:NSRect,_ aspect:Double,_ finished:Bool)->Bool)?
    init(frame: NSRect, ipcPath: String, embeddedBackend:Bool=false) {
        self.embeddedBackend=embeddedBackend
        self.ipcPath      = ipcPath
        self.ipcClient    = IPCClient(path: ipcPath)
        let pipeline = PPController.makePersistentEventPipeline(path: ipcPath)
        self.persistentConnection = pipeline.channel
        self.pollEngine   = pipeline.poll
        let exportBox = ExportRunLeaseBox(); self.exportLease = exportBox
        self.exportWire   = ExportWireObserver(box: exportBox)
        self.brightness   = BrightnessController()
        // vendorPath: resolved vendored path, or the conventional sibling
        // path on a miss (logged); launchHiddenMpv's do/catch degrades crop.
        let scanGuard = CropScanGuard()
        self.cropScanGuard = scanGuard
        let detector = PPController.makeCropDetector(mpvPath: GORResources.vendorPath("mpv/bin/mpv"))
        detector.sampleRecorder = { scanGuard.recordSample($0) }
        self.cropDetector = detector
        self.cropDetector.mainIPCPath = ipcPath

        super.init(frame: frame)

        let previousCropConnect=persistentConnection.onConnected
        persistentConnection.onConnected = { [weak self] in
            previousCropConnect?()
            guard let self else{return}
            self.cropPacketOpeningStamp &+= 1
            let stamp=self.cropPacketOpeningStamp
            DispatchQueue.main.async { [weak self] in self?.invalidateCropPacketToken(stamp) }
            // Reload/on_load rotations surface here; the registration dies with the socket.
            self.persistentConnection.write(#"{"command":["observe_property",9196900,"user-data/gor/crop-epoch-state"]}"#)
            self.persistentConnection.write(#"{"command":["observe_property",9196901,"user-data/gor/crop-packet-receipt"]}"#)
            self.persistentConnection.write(#"{"command":["observe_property",9196902,"user-data/gor/crop-window-motion"]}"#)
            self.persistentConnection.write(#"{"command":["observe_property",9196903,"user-data/gor/fit-natural"]}"#)
            self.persistentConnection.write(#"{"command":["observe_property",9196904,"user-data/gor/fit-frame"]}"#)   // set overlay-follow-pip-gaze
            self.persistentConnection.write(#"{"command":["observe_property",9196905,"user-data/vr180-look/fov"]}"#)
        }
        persistentConnection.onLine = { [weak self] obj in
            if obj["event"] as? String == "start-file" {
                self?.cropPacketOpeningStamp &+= 1
                let stamp=self?.cropPacketOpeningStamp ?? 0
                DispatchQueue.main.async { [weak self] in self?.invalidateCropPacketToken(stamp) }
            }
            if let id=obj["request_id"] as? Int,(9_196_000_001..<9_197_000_000).contains(id) {
                let ok=obj["error"] as? String == "success",data=obj["data"]
                let stamp=self?.cropPacketOpeningStamp ?? 0
                DispatchQueue.main.async { [weak self] in self?.acceptCropPacketToken(id,ok,data,stamp) }
                return
            }

            if obj["request_id"] as? Int == 9_195_001 {
                let frame=obj["data"]
                DispatchQueue.main.async { [weak self] in self?.noteFilmFrame(frame) }
            } else if let rid=obj["request_id"] as? Int,(9_194_001..<9_195_000).contains(rid) {
                let data=obj["data"]
                DispatchQueue.main.async { [weak self] in self?.acceptFilmIdentityReply(rid,data) }
            } else if let rid = obj["request_id"] as? Int, GorClampFence.ownsRequestId(rid) {
                let ok = (obj["error"] as? String) == "success"
                DispatchQueue.main.async {
                    (NSApp.delegate as? AppDelegate)?.noteClampGeometryReply(id: rid, ok: ok)
                }
            } else if let rid = obj["request_id"] as? Int, GorCropMPV.owns(id: rid) {
                let ok = (obj["error"] as? String) == "success"
                let data = obj["data"]
                let arrival = self?.pollEngine.noteArrival() ?? 0   // P4: connection-queue barrier stamp
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.noteGorCropReply(id: rid, ok: ok, data: data, arrival: arrival)
                }
            } else if let rid=obj["request_id"] as? Int,PollEngine.ownsQueryReply(rid) {
                self?.pollEngine.handleLine(obj)
            } else if let rid=obj["request_id"] as? Int,PollEngine.ownsObservationAck(rid) {
                return // subscription ACK, not a property snapshot
            } else if let rid = obj["request_id"] as? Int, rid >= 3_000_001 {
                // P4: reconnect chain readback reply (own launch-monotonic range)
                let ok = (obj["error"] as? String) == "success"
                let data = obj["data"]
                let arrival = self?.pollEngine.noteArrival() ?? 0
                DispatchQueue.main.async { [weak self] in
                    self?.noteOsdChainReply(id: rid, ok: ok, data: data, arrival: arrival)
                }
            } else if let rid = obj["request_id"] as? Int, rid == 1122 {
                // P4: osd-dimensions subscribe ack (122+1000); an error marks the
                // property unavailable on this mpv build - landed bound always.
                let ok = (obj["error"] as? String) == "success"
                DispatchQueue.main.async { [weak self] in
                    if !ok { self?.osdDimsAvailable = false }
                }
            } else if obj["request_id"] != nil {
                self?.pollEngine.handleLine(obj)
            } else if let event = obj["event"] as? String {
                if event == "property-change" {
                    if obj["name"] as? String == "fullscreen", let fullscreen = obj["data"] as? Bool {
                        DispatchQueue.main.async { [weak self] in
                            guard let self else { return }
                            (NSApp.delegate as? AppDelegate)?.noteMPVFullscreen(fullscreen, from: self)
                            self.musicFullscreenAspectLock(fullscreen)
                        }
                    }
                    if obj["name"] as? String == "seeking", obj["data"] as? Bool == true {
                        DispatchQueue.main.async { [weak self] in self?.fenceCropMeasurementForSeek();self?.cropDetector.setMainPlaybackReady(false) }
                    }
                    if obj["name"] as? String == "pause", obj["data"] as? Bool == false {
                        // A source that never delivers playback-restart after a paused seek leaves the ready gate
                        // cleared forever: the WT path refuses silently and the fresh path stops after its OSD.
                        // Unpause IS that source's restart; arm only a gate still waiting, never re-arm a ready one.
                        DispatchQueue.main.async { [weak self] in
                            guard let self, !self.cropDetector.isMainPlaybackReady() else { return }
                            self.cropDetector.setMainPlaybackReady(true)
                            self.startAutomaticCropDetection(needsRedetect: self.cropFreshMeasurementRequired)
                        }
                    }
                    if obj["name"] as? String == "user-data/gor/crop-packet-receipt" {
                        let receipt=obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteCropPacketReceipt(receipt) }
                    }
                    if obj["name"] as? String == "user-data/gor/crop-window-motion" {
                        let motionData=obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteCropWindowMotion(motionData) }
                    }
                    if obj["name"] as? String == "user-data/gor/fit-frame" {
                        // Set overlay-follow-pip-gaze: every frame gor-fit applies to the mpv window; the overlay follows it at once.
                        let fitFrame=obj["data"]
                        DispatchQueue.main.async { [weak self] in
                            guard let self else { return }
                            (NSApp.delegate as? AppDelegate)?.notePredictedFitFrame(fitFrame, from: self)
                        }
                    }
                    if obj["name"] as? String == "user-data/gor/fit-natural" {
                        let naturalData=obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.onFitNatural?(naturalData) }
                    }
                    if obj["name"] as? String == "user-data/gor/crop-epoch-state" {
                        let epochData=obj["data"],stamp=self?.cropPacketOpeningStamp ?? 0
                        DispatchQueue.main.async { [weak self] in self?.noteCropEpochRotation(epochData,stamp) }
                    }
                    if obj["name"] as? String == "user-data/vr180-look/film-frame" {
                        let frameData=obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteFilmFrame(frameData) }
                    }
                    if obj["name"] as? String == "user-data/vr180-look/physical-gap-frac" {
                        let gapData = obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteVrGapPublication(gapData) }
                    }
                    if obj["name"] as? String == "user-data/vr180-look/d3-margin" {
                        let marginData = obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteD3MarginPublication(marginData) }
                    }
                    if obj["name"] as? String == "user-data/vr180-look/fov" {
                        let fovData = obj["data"]
                        DispatchQueue.main.async { [weak self] in self?.noteManualFov(fovData) }
                    }
                    self?.pollEngine.handlePropertyChange(obj)
                } else {
                    if event == "start-file" { self?.pollEngine.purgeFileStateOnQueue() }   // the purge hook (onExportPurgeOnQueue) invalidates the export run, here and on reconnect
                    if event == "file-loaded" {
                        self?.pollEngine.noteFileLoadedOnQueue(); self?.exportWire.noteLoaded(); self?.noteCropFitLoad()
                        self?.exportFrameChannelWiring?.invalidate(.loadChanged)
                        // the trusted load scope advances ONLY from this real owner load-change path
                        if let self { let owner = self.exportWire.currentOwner(); self.persistentConnection.noteExportLoad(session: owner?.session ?? "", opening: owner?.opening ?? 0) }
                    }
                    // Block 2502g: the direct channel. vr180-look.lua broadcasts "gor-vr-fov" with the same number it
                    // publishes as user-data/vr180-look/fov; the property observe alone never fired (owner 2026-12-20
                    // 02:38: fov moved in mpv, 0 [3D-ZOOM-RAIL] lines here). Same writer, so a double delivery is harmless.
                    if event == "client-message", let args = obj["args"] as? [Any], args.count > 1,
                       (args[0] as? String) == "gor-vr-fov" {
                        let fovData = args[1]
                        DispatchQueue.main.async { [weak self] in self?.noteManualFov(fovData) }
                    }
                    if event == "client-message" { ScriptMessageHub.deliver(obj) }
                    self?.handleMPVEvent(event, obj)
                }
            }
        }
        if !embeddedBackend {persistentConnection.start()}

        setupAutoHide()
        registerForDraggedTypes([.fileURL, .string])
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        build()
        VariationBroadcaster.shared.startUpdates()

        cropDetector.onResult = { [weak self] rect, decisive, confidence in
            guard let self = self, !self.menuCropOwnsSelection else {return}
            var usableQueuedResult=false
            defer {self.finishQueuedManualCrop(terminal:confidence>=0,decisive:decisive,usable:usableQueuedResult)}
            guard CropAcceptPolicy.accepts(rect: rect, stereo: self.cropDetector.stereoSBS || self.cropDetector.perEyeAspect != nil, startPlayhead: self.cropScanGuard.startPlayhead, nowPlayhead: self.currentTime, stream: CropDetector.isWTPlayback(self.currentFilePath), manual: self.manualRedetectInFlight, samples: self.cropScanGuard.samples) else {
                self.recoverRejectedAutomaticCrop(early:confidence<0,manual:self.manualRedetectInFlight)
                if confidence>=0 {self.manualRedetectInFlight=false}
                return
            }
            usableQueuedResult=decisive
            // Detector aspect is UI-only; original per-eye picture aspect is unchanged.
            let early = confidence < 0; let manual = self.manualRedetectInFlight; if decisive && !early { self.wtCropRetry[self.currentFilePath] = nil }; print("[cropdetect] result decisive=\(decisive) early=\(early) manual=\(manual) rect=\(String(describing: rect)) tok=\(cropDetector.retryToken) up=\(ppCropUptime())")
            if !early { self.manualRedetectInFlight = false }   // an early apply must not end the manual/retry state before the final result
            // Weak measurements never move the picture; the file stays
            // unlocked and a later trigger re-measures.
            guard decisive else {
                print("[cropdetect] indecisive result — crop state unchanged up=\(ppCropUptime())"); var willRetry = false; if CropDetector.isWTPlayback(self.currentFilePath), self.isPlaying, (!manual || !self.cropSearchOwnsSelection) { let n = self.wtCropRetry[self.currentFilePath]?.n ?? 0; if self.wtCropRetry.index(forKey: self.currentFilePath) == nil, self.wtCropRetry.count >= 64, let old = self.wtCropRetry.min(by: { $0.value.t < $1.value.t })?.key { self.wtCropRetry.removeValue(forKey: old) }; self.wtCropRetry[self.currentFilePath] = (n + 1, ProcessInfo.processInfo.systemUptime, self.lastSeekableEnd); willRetry = true; let scheduled = self.currentFilePath; let token=self.cropDetector.retryToken; let delay = Self.wtCropRetryDelay(attempt: n + 1); print("[cropdetect] search continues in \(Int(delay))s (attempt \(n + 1), scanned to \(Int(self.lastSeekableEnd))s) up=\(ppCropUptime())"); DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in guard let self, self.currentFilePath == scheduled else { return }; self.fireWTCropRetry(scheduled,token:token) } }
                if manual { self.showCropDetectOSD(CropDetector.isWTPlayback(self.currentFilePath) ? (willRetry ? "crop detect: not enough of the stream downloaded yet, retrying by itself" : "crop detect: not enough of the stream downloaded yet, try again") : "crop detect: no decision yet, file left unlocked") }
                return
            }
            // Set ui-transition-hold (owner 2026-12-05 00:00: "once a crop is done, no measuring again and again in such state
            // changes, if the right crop fit was done once at the start"). Once a decisive crop is applied to this file with
            // this source packing, it is the file's settled crop. A later automatic result (the scan continuing after its early
            // result, a re-measure after 3D, head tracking or a dimension receipt) that lands within 1% of it on every edge IS the
            // settled crop: the exact same rect goes on, so the window fit and the UI do not move by a pixel (log 23:54: 234/1454,
            // then 232/1456, the window refitted 745 -> 743 and later back). A result further away is a real correction (an early
            // result taken on a dark intro) and applies as before; an automatic "no bars" never undoes a settled crop. Manual
            // detection and the crop menu are the user's choice and always apply. A new file or packing starts unsettled.
            let settledKey = self.settledCropKey
            let settled = self.settledCrop.flatMap { $0.path == self.currentFilePath && $0.key == settledKey ? $0.rect : nil }
            if var rect = rect {
                if !manual, let s = settled {
                    if Self.withinSettledCrop(s, rect) {
                        if rect != s { print("[CROP-SETTLED] kept settled=\(s.debugDescription) measured=\(rect.debugDescription) early=\(early)") }
                        rect = s
                    } else {
                        print("[CROP-SETTLED] replaced settled=\(s.debugDescription) by measured=\(rect.debugDescription): differs by more than 1%")
                    }
                }
                if manual { self.showCropDetectOSD("crop detect: bars found, applying crop") }
                if self.cropRect == nil {
                    self.transitionCrop(.apply(rect), confidence: abs(confidence), manual: manual)
                } else {
                    self.transitionCrop(.reRect(rect), confidence: abs(confidence), manual: manual)
                }
                if let applied = self.cropRect {
                    if settled != applied { print("[CROP-SETTLED] settled=\(applied.debugDescription) key=\(settledKey) manual=\(manual)") }
                    self.settledCrop = (self.currentFilePath, settledKey, applied)
                    self.settledNoBars = nil; self.noBarsRun = nil   // set transition-findings: bars found, the no-bars state ends
                }
            } else if !manual, let s = settled {
                print("[CROP-SETTLED] kept settled=\(s.debugDescription): automatic no-bars result ignored")
            } else {
                if manual { self.showCropDetectOSD("crop detect: no bars") }
                self.transitionCrop(.revert, confidence: confidence, manual: manual)
                if manual { self.settledCrop = nil }
                // Set transition-findings: count automatic full no-bars results for this file and packing; the third settles it.
                if !manual && !early {
                    let prior: Int = self.noBarsRun.map { $0.path == self.currentFilePath && $0.key == settledKey ? $0.n : 0 } ?? 0
                    let run: Int = prior + 1
                    self.noBarsRun = (self.currentFilePath, settledKey, run)
                    if run >= 3 && self.settledNoBars == nil {
                        self.settledNoBars = (self.currentFilePath, settledKey)
                        print("[CROP-SETTLED] no bars settled after \(run) automatic full results key=\(settledKey)")
                    }
                }
            }
            print("[cropdetect] apply receipt rect=\(rect == nil ? "nil" : "set") decisive=\(decisive) early=\(early) manual=\(manual) tok=\(cropDetector.retryToken) up=\(ppCropUptime())")
        }

        cropDetector.onStatus = { [weak self] status in
            guard let self = self else { return }
            (NSApp.delegate as? AppDelegate)?.setCropDetectMenuStatus(status)
            // On-screen text only for a manual redetect: automatic detection
            // works silently, but a clicked button must never look dead.
            if let status = status, self.manualRedetectInFlight {
                self.showCropDetectOSD("crop detect: \(status)")
            }
        }

        DispatchQueue.main.async {
            self.brightness.captureLaunchBrightnessIfUnsaved()
            print("💡 App launched, original brightness: \(Int(self.brightness.getCurrentBrightness() * 100))%")
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Window attachment

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        if musicModeController == nil {
            let mmc = MusicModeController(
                hostView: self,
                sidebarUI: sidebarUI,
                spineUI: spineUI,
                ipcPath: ipcPath,
                commands: MusicModeCommands(
                    ipcCommand: { [weak self] cmd in self?.ipcCommand(cmd) },
                    gorFitScriptActive: { PPController.gorFitScriptActive }
                ),
                getAppliedVideoFrame: { [weak self] in self?.appliedVideoFrame ?? .zero },
                setAppliedVideoFrame: { [weak self] f in self?.appliedVideoFrame = f },
                setAppliedVideoFrameWindowSize: { [weak self] s in self?.appliedVideoFrameWindowSize = s },
                setVideoDisplaySize: { [weak self] w, h in
                    self?.videoDisplayW = w
                    self?.videoDisplayH = h
                },
                markOpeningFitPending: { [weak self] fraction in
                    self?.mintOpeningFitOpen(fraction: fraction)
                }
            )
            mmc.setup()
            musicModeController = mmc
        }
        if vr180Controller == nil {
            vr180Controller = makeVR180Controller()
            vr180Controller?.applyThreeDState(MainActor.assumeIsolated {ThreeDStore.shared.snapshot},[.present])
            vr180Controller?.onUITilt = { [weak self] roll in
                guard self?.vr180Controller?.usesLegacyPreviewChrome == true else{return}
                self?.setTrackedUITilt(roll)
            } // Normal2D/SBS consumes only the committed film-frame receipt.
            vr180Controller?.onSubtitleTilt = { [weak self] roll,pair in self?.subtitleView.setTrackedTilt(roll:roll,pairRoll:pair) }
            // Set hand-gestures: the camera's gestures act through the keyboard's own paths (InputController).
            vr180Controller?.onHandGesture = { [weak self] event in
                if let input = self?.inputController { input.applyHandGesture(event) } else { print("[HAND] main drop event=\(event) reason=no-input-controller") }
            }
            // The controller replays pending 3D routes itself (identity/geometry arrives late) and flips vrModeEnabled
            // without this class knowing; relayout the frame/HUD here. Skipped inside applyThreeDState, which does it.
            vr180Controller?.onVRModeApplied = { [weak self] enabled in
                guard let self, !self.applyingThreeDWrapper else {return}
                if !enabled {
                    let before3D: NSRect? = self.transitionBaselines["3d"]?.window
                    let open3D: Bool = self.activeTransitions.contains("3d")
                    self.offReset();self.redetectCropAfter3DOff();self.noteTransition("3d",entering:false)
                    if open3D && (self.currentFilePath.isEmpty || self.ambientPlaybackFileEnded) {self.restoreWindowAfterIdle3D(before3D)}   // set shot-3d
                    return
                }
                self.menuCropOwnsSelection=false;self.stereoRestorePending=false;self.cropDetector.resetLastFile()
                self.startAutomaticCropDetection(needsRedetect:true)
                self.stereoGeometryKey="";self.refreshStereoMenuGeometry(force:true)
                self.appliedVideoFrame = .zero;self.appliedVideoFrameWindowSize = .zero;self.applyVideoFrame(bounds:self.bounds)
            }
            vr180Controller?.onExplorableSurface = { [weak self] in
                guard let self else {return}
                self.requestRealCrop(self.cropRect ?? CGRect(x:0,y:0,width:1,height:1))
            }
            setCameraPlaybackActive(cameraLoadedVideoActive,
                                    vrActive: cameraLoadedVideoActive && isPlaying && !cameraPauseIntentPending)
        }
        if iptvModeController == nil {
            let imc = IPTVModeController(
                hostView: self,
                spineUI: spineUI,
                batchIPC: { [weak self] batch in self?.batchIPC(batch) },
                closeMusicModeIfActive: { [weak self] in
                    if self?.musicModeController?.isMusicMode == true {
                        self?.musicModeController?.toggleMusicMode()
                    }
                },
                getAppliedVideoFrame: { [weak self] in self?.appliedVideoFrame ?? .zero },
                applyVideoFrame: { [weak self] bounds in self?.applyVideoFrame(bounds: bounds) },
                photonEnabled: { (NSApp.delegate as? AppDelegate)?.photonEnabled ?? false },
                applyIPTVProfile: { (NSApp.delegate as? AppDelegate)?.applyIPTVProfile() }
            )
            imc.setup()
            iptvModeController = imc
        }

        // Block185a: video-only rendering is owned by vr180-look, no overlay layer.

        if inputController == nil {
            inputController = InputController(
                view: self,
                commands: InputKeyCommands(
                    ipcCommand: { [weak self] cmd in self?.ipcCommand(cmd) },
                    projectionActive: { [weak self] in self?.vrModeEnabled == true }
                ),
                wakeUI: { [weak self] in self?.wakeUI() },
                hideUI: { [weak self] in self?.hideUI() },
                musicModeActive: { [weak self] in self?.musicModeController?.isMusicMode == true },
                iptvModeActive: { [weak self] in self?.iptvModeController?.isIptvMode == true },
                musicHitTest: { [weak self] pt in self?.musicModeController?.hitTest(pt) ?? false },
                iptvHitTest: { [weak self] pt in self?.iptvModeController?.hitTest(pt) ?? false },
                isShowingInputPanel: { (NSApp.delegate as? AppDelegate)?.isShowingInputPanel == true },
                spineAlpha: { [weak self] in self?.spineUI.alphaValue ?? 0 },
                updateVariationBroadcaster: { [weak self] locationInWindow in
                    guard let self = self,
                          let winPt = self.window?.contentView?.convert(locationInWindow, from: nil)
                    else { return }
                    VariationBroadcaster.shared.update(windowPt: winPt)
                },
                notifyBrightnessKeyChanged: { [weak self] in self?.brightness.notifyExternalBrightnessChange() },
                volume: { [weak self] in self?.volume ?? PPController.defaultVolume },
                setVolume: { [weak self] v in self?.setVolume(v) },
                seekRelative: { [weak self] s in self?.seekRelative(s) },
                simulateVolumeHover: { [weak self] in self?.spineUI.btnV.simulateHoverForKeyboard() },
                toggleRandomSubtitlePosition: { [weak self] in self?.subtitleView.toggleRandomMode() },
                moveSubtitleToDefaultPosition: { [weak self] n in self?.subtitleView.moveToDefaultPosition(n) },
                hitTest: { [weak self] pt in
                    guard let self = self else { return nil }
                    return self.hitTest(self.convert(pt, from: nil))
                },
                dismissActiveDropdown: { [weak self] in self?.spineUI.activeDropdown?.removeFromSuperview() },
                toggleFullScreenIfNotInPanel: { [weak self] in self?.playerViewStub.toggleFullScreen() },
                inSpineOrSidebar: { [weak self] pt in
                    guard let self = self else { return false }
                    return self.spineUI.frame.contains(pt) || self.sidebarUI.frame.contains(pt)
                },
                moveMpv: { dx, dy in (NSApp.delegate as? AppDelegate)?.moveMpv(dx: dx, dy: dy) },
                resetMpvPositionCache: { (NSApp.delegate as? AppDelegate)?.resetMpvPositionCache() }
            )
        }

        if !embeddedBackend,ContentAdaptiveDimming.featureFlagEnabled, contentAdaptiveDimming == nil {
            let cad = ContentAdaptiveDimming(
                hostView: self,
                setSceneTargetOverride: { [weak self] newOverride in self?.brightness.sceneTargetOverride = newOverride },
                setBrightness: { [weak self] value in
                    guard let self, self.brightness.permitsSceneBrightnessWrites else { return }
                    self.brightness.setBrightness(value)
                },
                getCurrentBrightness: { [weak self] in self?.brightness.getCurrentBrightness() ?? 1.0 },
                isBrightnessFading: { [weak self] in !(self?.brightness.permitsSceneBrightnessWrites ?? false) },
                writeSceneStateToMPV: { [weak self] backlight, inertiaMode, isCut, ambientLevel, ambientSource, ambientRegions, ambientLux in
                    guard let self else { return }
                    let ambientJSON = ambientLevel.map { String($0) } ?? "null"
                    let ambientFaceJSON = ambientRegions.map { String($0.face) } ?? "null"
                    let ambientRoomJSON = ambientRegions.map { String($0.room) } ?? "null"
                    let ambientLuxJSON = ambientLux.map { String($0) } ?? "null"
                    self.batchIPC("""
                        {"command":["set_property","user-data/adaptive-brightness-backlight",\(backlight)]}
                        {"command":["set_property","user-data/adaptive-brightness-inertia-mode","\(inertiaMode)"]}
                        {"command":["set_property","user-data/adaptive-brightness-is-cut",\(isCut)]}
                        {"command":["set_property","user-data/adaptive-brightness-ambient-level",\(ambientJSON)]}
                        {"command":["set_property","user-data/adaptive-brightness-ambient-source","\(ambientSource)"]}
                        {"command":["set_property","user-data/adaptive-brightness-ambient-face",\(ambientFaceJSON)]}
                        {"command":["set_property","user-data/adaptive-brightness-ambient-room",\(ambientRoomJSON)]}
                        {"command":["set_property","user-data/adaptive-brightness-ambient-lux",\(ambientLuxJSON)]}
                        """)
                },
                setAmbientWindowOpen: { [weak self] isOpen in
                    self?.ipcCommand("""
                        {"command":["set_property","user-data/adaptive-brightness-ambient-window-open",\(isOpen)]}
                        """)
                }
            )
            cad.setup()
            contentAdaptiveDimming = cad
            setCameraPlaybackActive(cameraLoadedVideoActive,
                                    vrActive: cameraLoadedVideoActive && isPlaying && !cameraPauseIntentPending)
            if !ambientPlaybackFileEnded { synchronizeLoadedVideoCamera() }
            onVideoFrameApplied = { [weak cad] bounds, displayRect, target in
                cad?.handleVideoFrame(bounds, displayRect, target)
            }
        }

        FilmPrepareOSD.shared.start { [weak self] t in self?.showCropDetectOSD(t) }; cursorTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainThreadDiag.count("wake.cursor")
            MainThreadDiag.time("cursorTimer.hide") { self?.checkCursorHide() }
            MainThreadDiag.time("cursorTimer.vrMirror") { self?.refreshVRControlMirrorsFromTimer() }
        }

        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidBecomeKey),
            name: NSWindow.didBecomeKeyNotification, object: window
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidResignKey),
            name: NSWindow.didResignKeyNotification, object: window
        )
        NotificationCenter.default.addObserver(
            self, selector: #selector(windowDidExitFullScreen),
            name: NSWindow.didExitFullScreenNotification, object: window
        )
        // Set menus-soft-gaze: the outside of a 2D film is on screen in fullscreen. Soft's shader starts once the window is
        // fullscreen and leaves before the exit animation, so it never runs during a window resize.
        for name in [NSWindow.didEnterFullScreenNotification, NSWindow.willExitFullScreenNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(surroundOutsideChanged(_:)), name: name, object: window)
        }

        dragDropHandler = DragDropHandler(
            window: window,
            stopTorrent: { (NSApp.delegate as? AppDelegate)?.stopTorrent() },
            streamTorrent: { (NSApp.delegate as? AppDelegate)?.streamTorrent($0) },
            openMediaFile: { [weak self] path in self?.openMediaFile(path) },
            photonEnabled: { (NSApp.delegate as? AppDelegate)?.photonEnabled ?? false },
            commands: InputKeyCommands(
                ipcCommand: { [weak self] cmd in self?.ipcCommand(cmd) },
                projectionActive: { [weak self] in self?.vrModeEnabled == true }
            ),
            batchIPC: { [weak self] batch in self?.batchIPC(batch) }
        )
        dragDropHandler?.start()
    }

    @objc private func windowDidBecomeKey(_ notification: Notification) {
        checkCursorHide()
    }

    @objc private func windowDidResignKey(_ notification: Notification) {
        if cursorHidden {
            CGDisplayShowCursor(CGMainDisplayID())
            cursorHidden = false
        }
    }

    @objc private func windowDidExitFullScreen(_ notification: Notification) {
        iptvModeController?.handleFullScreenExit()
    }
    @objc private func surroundOutsideChanged(_ notification: Notification) {
        let entering = notification.name == NSWindow.didEnterFullScreenNotification
        let music = musicModeController?.isMusicMode == true   // the cover keeps its own fit in music mode
        print("[SURROUND] outside fullscreen=\(entering) music=\(music)")
        vr180Controller?.surroundOutsideVisible = entering && !music
    }
    /// Set eye-soft-crop (owner 2026-12-04 23:15: "surround soft works on a 2D film only while the head tracker or so is on.
    /// it should work when it is selected"). The notifications above watch the gor window, which never goes fullscreen (mpv's own window does), so
    /// Soft's outside never registered; AppDelegate now reports the MPV window's fullscreen here.
    /// Set behaviour-restore (owner 2026-12-05 00:00: "in window and fullscreen transformations ... never acceptable"; "you go to PiP,
    /// you move it to the middle of the screen, there are all kinds of cases"). A round trip (fullscreen, PiP, 3D) must come back to exactly the window
    /// size, crop and UI rectangle it left. The way in records them; 1.5 s after the way out they are compared. A crop that came
    /// back different is put back to the settled crop; a UI rectangle that differs while the window size is right is laid out
    /// again from the live window. One [TRANSITION] line per check says what held and what was repaired.
    /// Set shot-3d (owner 2026-12-06 02:02: "in 3D mode with surround invert and soft, when I closed the camera it stayed like that,
    /// an empty wide aspect ratio; it did not go back to the default player mode"). Log 01:57:41: the camera's stop ended the file,
    /// vr180_look closed 3D by itself (3D-CLOSE reason=stop), so the store's output=off arrived with 3D already off: no offReset, no
    /// "3d out", and with no file nothing refits the window, which kept the stereo pair's 819x253 (it was 819x460 before 3D). With
    /// no file playing, the window now goes back to the size it had before 3D (the "3d" baseline), centred where it is, through
    /// gor-fit's ease with a start frame (it runs through the idle media-transition fence like the music-mode exit ease). One check
    /// 1.6 s later re-sends the ease once if it did not land; every step prints a [3D-IDLE] line.
    func restoreWindowAfterIdle3D(_ base: NSRect?, attempt: Int = 1) {
        guard let base, base.width > 0, base.height > 0 else { print("[3D-IDLE] no window size from before 3D; nothing to restore"); return }
        let delay: Double = attempt == 1 ? 0.4 : 1.6
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            let idle: Bool = self.currentFilePath.isEmpty || self.ambientPlaybackFileEnded
            guard idle, !self.vrModeEnabled, !self.isMusicMode, !self.embeddedBackend else {
                print("[3D-IDLE] window restore skipped: idle=\(idle) 3d=\(self.vrModeEnabled) music=\(self.isMusicMode)")
                return
            }
            guard let delegate = NSApp.delegate as? AppDelegate, delegate.playerFullscreenState != true,
                  !delegate.pictureInPictureActive, !delegate.windowGeometryTransitionActive,
                  let win = self.window, let screen = win.screen ?? NSScreen.main else {
                print("[3D-IDLE] window restore skipped: fullscreen, pip or another window motion")
                return
            }
            let f: NSRect = win.frame
            if abs(f.width - base.width) <= 2 && abs(f.height - base.height) <= 2 {
                print("[3D-IDLE] window \(Int(f.width))x\(Int(f.height)) is at its size before 3D (check \(attempt))")
                return
            }
            guard attempt <= 2 else {
                print("[3D-IDLE] window \(Int(f.width))x\(Int(f.height)) still not at \(Int(base.width))x\(Int(base.height)) after \(attempt - 1) eases")
                return
            }
            let target: NSRect = NSRect(x: f.midX - base.width / 2, y: f.midY - base.height / 2, width: base.width, height: base.height)
            guard let to = GorOpeningFit.clampGeometry(frame: target, screen: screen),
                  let from = GorOpeningFit.clampGeometry(frame: f, screen: screen) else {
                print("[3D-IDLE] window restore skipped: no geometry for \(Int(base.width))x\(Int(base.height))")
                return
            }
            print("[3D-IDLE] no file after 3D: window \(Int(f.width))x\(Int(f.height)) -> \(Int(base.width))x\(Int(base.height)), its size before 3D (ease \(attempt))")
            if Self.gorFitScriptActive {
                self.ipcCommand(MPVCommand.make(["script-message-to", "gor_fit", "animate", to, from]))
            } else {
                delegate.issueFencedGeometry(to, before: f, target: target, completion: nil)
            }
            self.restoreWindowAfterIdle3D(base, attempt: attempt + 1)
        }
    }
    struct TransitionBaseline {
        let kind: String
        let window: NSRect
        let crop: CGRect?
        let ui: CGRect
        let view: CGSize
        let during: [String]   // set transition-findings: the transitions already active when this one went in
        let path: String       // set jsonl-crop-fence: the file the baseline belongs to
        let late: Bool         // set jsonl-crop-fence: window from the committed windowed frame, ui not known
    }
    // Set transition-findings (log 16:36). One baseline slot was not enough for nested round trips: 3D in, fullscreen in (it
    // overwrote 3D's baseline), 3D out ("no baseline (fullscreen holds it)"), fullscreen out compared the fullscreen-in window of
    // the 3D state (1003x366) with the 2D window it came back to (1003x745) and reported DIFF. Now each kind keeps its own
    // baseline together with the state it was taken in; a way out compares against the baseline whose state is the one we are
    // back in, and a baseline whose state can no longer return is dropped (logged). A second "in" of an active kind keeps the
    // first baseline.
    var transitionBaselines: [String: TransitionBaseline] = [:]
    var activeTransitions: [String] = []
    var transitionGeneration: Int = 0
    func noteTransition(_ kind: String, entering: Bool, windowed: NSRect? = nil) {
        let live: NSRect = window?.frame ?? .zero
        // Set jsonl-crop-fence (log 17:27: "fullscreen in: window=2048x1280" twice: the baseline was read after the overlay had
        // already followed mpv to the screen, so the way out compared the windowed state with the fullscreen one). When the caller
        // passes the committed windowed frame and the live window no longer has its size, that frame is the baseline window; the
        // UI rectangle of that moment is gone, so it is not compared (logged at the check).
        var late: Bool = false
        var win: NSRect = live
        if entering, let w = windowed, w.width > 0, w.height > 0 {
            let moved: Bool = abs(w.width - live.width) > 2 || abs(w.height - live.height) > 2
            if moved { late = true; win = w }
        }
        transitionGeneration &+= 1
        if entering {
            guard !activeTransitions.contains(kind) else {
                print("[TRANSITION] \(kind) in again: the first baseline is kept")
                return
            }
            let during: [String] = activeTransitions.sorted()
            transitionBaselines[kind] = TransitionBaseline(kind: kind, window: win, crop: cropRect, ui: appliedVideoFrame, view: bounds.size, during: during, path: currentFilePath, late: late)
            if late { print("[TRANSITION] \(kind) in: live window was already \(Int(live.width))x\(Int(live.height)); baseline window = committed windowed frame \(Int(win.width))x\(Int(win.height))") }
            activeTransitions.append(kind)
            let duringText: String = during.isEmpty ? "none" : during.joined(separator: "+")
            print("[TRANSITION] \(kind) in: window=\(Int(win.width))x\(Int(win.height)) crop=\(cropRect?.debugDescription ?? "none") ui=\(appliedVideoFrame.debugDescription) view=\(Int(bounds.width))x\(Int(bounds.height)) during=\(duringText)")
            return
        }
        guard activeTransitions.contains(kind) else {
            print("[TRANSITION] \(kind) out: it was not in")
            return
        }
        activeTransitions.removeAll { $0 == kind }
        let now: [String] = activeTransitions.sorted()
        let nowText: String = now.isEmpty ? "none" : now.joined(separator: "+")
        var due: [TransitionBaseline] = []
        var dropped: [TransitionBaseline] = []
        for (k, b) in transitionBaselines where !activeTransitions.contains(k) {
            if b.during == now { due.append(b) }
            else if b.during.contains(where: { !activeTransitions.contains($0) }) { dropped.append(b) }
        }
        for b in due { transitionBaselines[b.kind] = nil }
        for b in dropped {
            transitionBaselines[b.kind] = nil
            print("[TRANSITION] \(b.kind) baseline dropped: the state it was taken in (\(b.during.joined(separator: "+"))) has ended")
        }
        if due.isEmpty {
            print("[TRANSITION] \(kind) out: back in a different state (now \(nowText)); the comparison waits for a recorded state")
        }
        let gen: Int = transitionGeneration
        for b in due {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.checkTransition(b, generation: gen) }
        }
    }
    func checkTransition(_ base: TransitionBaseline, generation: Int) {
        guard generation == transitionGeneration else {
            print("[TRANSITION] \(base.kind) check skipped: another transition started within 1.5 s")
            return
        }
        // Set jsonl-crop-fence (log 17:27: PiP went in on Himiko, the WT stream opened inside PiP, "pip out: crop=DIFF settled -> none"
        // compared two different films). A baseline belongs to its file.
        guard base.path == currentFilePath else {
            print("[TRANSITION] \(base.kind) check skipped: another file is open now (the baseline was taken on \((base.path as NSString).lastPathComponent))")
            return
        }
        let win: NSRect = window?.frame ?? .zero
        // Set jsonl-crop-fence (log 17:27: 3D in at the file's start before its crop settled; "3d out: window=DIFF 1003x564 -> 1003x747
        // crop=DIFF none -> settled"): a crop that settled during the transition is the file's crop, not a drift. Window, crop and
        // UI follow it and are not compared with the uncropped baseline.
        let settledRect: CGRect? = settledCrop.flatMap { $0.path == currentFilePath ? $0.rect : nil }
        let settledMeanwhile: Bool = base.crop == nil && cropRect != nil && settledRect == cropRect
        let sizeOK: Bool = abs(win.width - base.window.width) <= 2 && abs(win.height - base.window.height) <= 2
        let windowOK: Bool = settledMeanwhile || sizeOK
        var cropOK: Bool = settledMeanwhile || (cropRect == nil && base.crop == nil)
        if !settledMeanwhile, let now = cropRect, let was = base.crop { cropOK = Self.withinSettledCrop(now, was) }
        let ui: CGRect = appliedVideoFrame
        let uiSame: Bool = Self.sameRelativeRect(base.ui, in: base.view, ui, in: bounds.size)
        let uiOK: Bool = base.late || settledMeanwhile || uiSame
        if settledMeanwhile { print("[TRANSITION] \(base.kind) note: the file's crop settled during the transition; window, crop and ui follow it, not compared") }
        if base.late { print("[TRANSITION] \(base.kind) note: baseline window is the committed windowed frame; ui not compared") }
        print("[TRANSITION] \(base.kind) out: window=\(windowOK ? "ok" : "DIFF \(Int(base.window.width))x\(Int(base.window.height)) -> \(Int(win.width))x\(Int(win.height))") crop=\(cropOK ? "ok" : "DIFF \(base.crop?.debugDescription ?? "none") -> \(cropRect?.debugDescription ?? "none")") ui=\(uiOK ? "ok" : "DIFF \(base.ui.debugDescription) -> \(ui.debugDescription)")")
        if !cropOK, !vrModeEnabled, let s = settledCrop, s.path == currentFilePath, s.key == settledCropKey, cropRect != s.rect {
            lastCropTransitionAt = .distantPast
            if cropRect == nil { transitionCrop(.apply(s.rect), confidence: 1, manual: false) }
            else { transitionCrop(.reRect(s.rect), confidence: 1, manual: false) }
            print("[TRANSITION] \(base.kind) repaired: settled crop put back \(s.rect.debugDescription)")
        }
        // Set fit-hold: gor's crop being right is not enough; mpv must show it and the window must have its shape (log 19:24: gor
        // kept the crop, mpv's video-crop was empty, the window was 16:9). Checked on every way out, 2D only.
        verifyPhysicalCrop(reason: "\(base.kind) out", attempt: 1)
        if windowOK, !uiOK, !vrModeEnabled {
            appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
            applyVideoFrame(bounds: bounds)
            let again: Bool = Self.sameRelativeRect(base.ui, in: base.view, appliedVideoFrame, in: bounds.size)
            print("[TRANSITION] \(base.kind) repaired: ui laid out again from the live window -> \(appliedVideoFrame.debugDescription) \(again ? "matches" : "STILL DIFF")")
        }
    }
    /// Set fit-hold: with the file's settled crop on in 2D, mpv's video-crop must be set and the window must have the crop's
    /// aspect. Either one off = the crop goes back on through the normal apply (source crop and window refit together). Two
    /// attempts, 1.2 s apart; each check logs one [CROP-VERIFY] line.
    func verifyPhysicalCrop(reason: String, attempt: Int, waits: Int = 0, resend: Bool = true) {
        guard !vrModeEnabled, !menuCropOwnsSelection, stereoManualAspect == nil, manualMenuCropAspect == nil,
              let s = settledCrop, s.path == currentFilePath, cropRect == s.rect, !cropMotionActive,
              let want = cropWindowAspect(s.rect), want > 0, let win = window, win.frame.height > 0 else { return }
        let delegate = NSApp.delegate as? AppDelegate
        // Fullscreen has the screen's shape by design; its way out runs this check again.
        if delegate?.playerFullscreenState == true { print("[CROP-VERIFY] \(reason): skipped in fullscreen (checked on the way out)"); return }
        if delegate?.windowGeometryTransitionActive == true {
            guard waits < 5 else { print("[CROP-VERIFY] \(reason): window still in a geometry transition after 3 s, not checked"); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.verifyPhysicalCrop(reason: reason, attempt: attempt, waits: waits + 1, resend: resend) }
            return
        }
        // Witness order (session 20261208-051424, VERDICTS CROP-VERIFY 0->2 FAIL): gor's physical
        // crop is the labelled vf @gorcrop, whose .active phase is reached only after a vf-list
        // readback matched the requested params (GorCropPlan.verify), so it is the authoritative
        // "mpv shows the crop" witness. The video-crop property is the legacy source-crop channel
        // and stays empty on the vf path; reading it alone reported MISSING on every healthy vf
        // crop and re-sent a crop that was already physically on (2 spurious re-sends that run).
        var mpvOK: Bool
        var witness: String
        if case .active(let f) = cropMPV.phase {
            mpvOK = true
            witness = "vf @gorcrop=\(f.arg)"
        } else {
            var mpvCrop: String = "?"
            for line in ipcClient.queryBatch(#"{"command":["get_property","video-crop"]}"#, timeout: 0.3) {
                guard let data = line.data(using: .utf8),
                      let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      reply["error"] as? String == "success", let v = reply["data"] as? String else { continue }
                mpvCrop = v
            }
            mpvOK = mpvCrop != "" && mpvCrop != "0x0" && mpvCrop != "0x0+0+0"
            witness = "video-crop=\(mpvCrop.isEmpty ? "none" : mpvCrop)"
        }
        let have: Double = Double(win.frame.width / win.frame.height)
        // Set pip-reshape (log 20:25: "3d out attempt=2 ... window=1003x739 aspect=1.3572 want=1.3463 ok": 0.8% off is a 6 px band at
        // 745 px). Whole-pixel rounding of a fitted window is at most 1 px on a side, about 0.15% here; 0.4% is the limit.
        let windowOK: Bool = abs(have - want) / want <= 0.004
        // The verifier has to see the content edge: mpv answering and the window aspect matching say nothing
        // about whether the rect is the picture. edges= is the scanner's own last measurement (source pixels when
        // the scanner reports its size, normalised with an n: prefix otherwise); source=content only when a
        // measurement exists, window-aspect when the rect has none behind it.
        let srcW = cropDetector.sourcePixelWidth, srcH = cropDetector.sourcePixelHeight
        func cropField(_ r: CGRect?) -> String {
            guard let r else { return "none" }
            guard srcW > 0, srcH > 0 else {
                return "n:\(String(format: "%.4f", r.minX)),\(String(format: "%.4f", r.minY)),\(String(format: "%.4f", r.width))x\(String(format: "%.4f", r.height))"
            }
            return "\(Int(r.minX * CGFloat(srcW))),\(Int(r.minY * CGFloat(srcH))),\(Int(r.width * CGFloat(srcW)))x\(Int(r.height * CGFloat(srcH)))"
        }
        let measuredEdges = cropDetector.lastMeasuredEdges
        let rectField = cropField(cropRect)
        let edgesField = cropField(measuredEdges)
        let sourceField = measuredEdges != nil ? "content" : "window-aspect"
        // Set settle-read (card 2026-12-19): the reading after the last re-send is the settle verdict. Same
        // fields, its own verification key, so the ledger counts it once and never as a third attempt.
        let phase = resend ? "attempt=\(attempt)" : "settled"
        let settleVerdict = resend ? "" : " verdict=\(mpvOK && windowOK ? "PASS" : "FAIL") verification=crop_settle"
        print("[CROP-VERIFY] \(reason) \(phase): mpv \(witness) \(mpvOK ? "ok" : "MISSING") window=\(Int(win.frame.width))x\(Int(win.frame.height)) aspect=\(String(format: "%.4f", have)) want=\(String(format: "%.4f", want)) \(windowOK ? "ok" : "DIFF") rect=\(rectField) edges=\(edgesField) source=\(sourceField)\(settleVerdict)")
        if mpvOK && windowOK {
            // Set ui-sync: after a re-send the UI is laid again on what mpv now shows.
            if attempt > 1 || !resend {
                appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
                _ = applyVideoFrame(bounds: bounds)
                print("[CROP-VERIFY] \(reason): ui laid out again on the verified crop \(appliedVideoFrame.debugDescription)")
            }
            return
        }
        // A reading never re-sends: the last attempt used to re-send and stop, so "the window stays at the
        // wrong aspect" had no measurement behind it (card 2026-12-19, owner session 20261219-013828-3589).
        guard resend else { return }
        cropRect = nil; lastCropTransitionAt = .distantPast
        transitionCrop(.apply(s.rect), confidence: 1, manual: false)
        print("[CROP-VERIFY] \(reason): settled crop sent again \(s.rect.debugDescription)")
        guard attempt < 2 else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.verifyPhysicalCrop(reason: reason, attempt: attempt, waits: 0, resend: false) }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.verifyPhysicalCrop(reason: reason, attempt: attempt + 1) }
    }
    static func sameRelativeRect(_ a: CGRect, in sa: CGSize, _ b: CGRect, in sb: CGSize) -> Bool {
        guard sa.width > 0, sa.height > 0, sb.width > 0, sb.height > 0 else { return a == b }
        let ax: CGFloat = a.minX / sa.width, ay: CGFloat = a.minY / sa.height
        let aw: CGFloat = a.width / sa.width, ah: CGFloat = a.height / sa.height
        let bx: CGFloat = b.minX / sb.width, by: CGFloat = b.minY / sb.height
        let bw: CGFloat = b.width / sb.width, bh: CGFloat = b.height / sb.height
        return abs(ax - bx) <= 0.01 && abs(ay - by) <= 0.01 && abs(aw - bw) <= 0.01 && abs(ah - bh) <= 0.01
    }
    func noteMPVFullscreenForSurround(_ fullscreen: Bool, why: String) {
        mpvFullscreen = fullscreen
        let music = musicModeController?.isMusicMode == true   // the cover keeps its own fit in music mode
        print("[SURROUND] outside mpv-fullscreen=\(fullscreen) why=\(why) music=\(music)")
        vr180Controller?.surroundOutsideVisible = fullscreen && !music
    }

    // MARK: - Build

    func build() {
        spineUI.playerView   = playerViewStub
        sidebarUI.playerView = playerViewStub

        spineUI.onIPC = { [weak self] json in
            self?.ipcCommand(json)
        }

        spineUI.getTrackList = { [weak self] type, completion in
            self?.fetchTrackList(type: type, completion: completion)
        }

        spineUI.onSubVisibilityChanged = { [weak self] visible in
            self?.subtitleView.isHidden = !visible
        }

        LiveCaptionController.shared.onCaption = { [weak self] text, duration, _ in
            guard let self = self else { return }
            self.subtitleView.show(text: text, duration: duration, at: self.currentTime)
            self.spineUI.pulseLiveCaptionBullet()
        }

        LiveCaptionController.shared.onFailure = { [weak self] message in
            print("[LiveCaption] ❌ \(message)")
            DispatchQueue.main.async {
                guard let self = self else { return }
                SubtitleView.Config.liveCaptionActive = false
                self.spineUI.forceLiveCaptionOff()
                self.spineUI.showMPVOSD("live caption: " + message)
            }
        }

        spineUI.onSearchOpenSubtitles = { [weak self] langCode in
            guard let self = self, !self.currentFilePath.isEmpty else { return }
            // Invalidate an older src click before the FPS query so a slow
            // query cannot let its earlier search win a same-file race.
            self.subtitleView.invalidateSubtitleLookup()
            let path = self.currentFilePath
            let title = self.lastMediaTitle.isEmpty ? nil : self.lastMediaTitle
            let client = self.ipcClient
            DispatchQueue.global(qos: .utility).async { [weak self] in
                let response = IPCClient.parseFirst(client.queryBatch(
                    #"{"command":["get_property","container-fps"]}"#))
                let rawFPS = (response["data"] as? NSNumber)?.doubleValue
                let fps = rawFPS.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.currentFilePath == path else { return }
                    self.subtitleView.loadSubtitleFromOpenSubtitles(
                        filePath: path, language: langCode, silent: false,
                        mediaTitle: title, videoFPS: fps)
                }
            }
        }

        spineUI.onFoldToggle = { [weak self] section in
            guard let self = self, !section.isEmpty else { return }

            let toggleTarget: [String: (script: String, msg: String)] = [
                "photon":  ("photon",         "photon-toggle"),
                "bright":  ("photon",         "photon-bright-toggle"),
                "sharp":   ("photon_sharp",   "photon-sharp-toggle"),
                "grain":   ("photon_grain",   "photon-grain-toggle"),
                "chrome":  ("photon_chrome",  "photon-chrome-toggle"),
                "negativ": ("photon_negativ", "photon-negativ-toggle")
            ]
            var batch = "{\"command\":[\"script-message-to\",\"photon_hud\",\"photon-hud-toggle-fold\",\"\(section)\"]}"
            if let t = toggleTarget[section] {
                batch += "\n{\"command\":[\"script-message-to\",\"\(t.script)\",\"\(t.msg)\"]}"
            }
            self.batchIPC(batch)
        }

        spineUI.onToggleLiveCaption = { [weak self] languageCode in
            self?.toggleLiveCaption(languageCode: languageCode) ?? false
        }

        spineUI.currentLiveCaptionModel = LiveCaptionController.shared.modelName
        spineUI.onSelectLiveCaptionModel = { modelName in
            // selectModel keeps the name and starts the one download when the model is only offered by the
            // manifest; setting modelName alone left a menu row that did nothing until the next toggle.
            LiveCaptionController.shared.selectModel(modelName)
        }

        subtitleView.onSubtitleSearchStatus = { [weak self] status in
            self?.spineUI.showSubtitleSearchStatus(status)
        }
        spineUI.currentSubtitleSearchStatus = { [weak self] in
            self?.subtitleView.subtitleSearchStatus
        }
        spineUI.canExportSrcSubtitle = { [weak self] in
            self?.subtitleView.canExportSrcSubtitle ?? false
        }
        spineUI.onExportSrcSubtitle = { [weak self] in
            self?.subtitleView.exportSrcSubtitle()
        }

        // 180d: stereo chrome replicator for superview-coordinate chrome
        // (photon HUD / mpv OSD / scroll indicator). zPosition keeps it above
        // the mpv video layer, which is added to this layer later.
        vrChromeContainer.anchorPoint = .zero // Origin-based shared subtitle transform.
        vrChromeReplicator.instanceCount = 1
        vrChromeReplicator.zPosition = 10_000
        vrChromeReplicator.addSublayer(vrChromeContainer)
        layer?.addSublayer(vrChromeReplicator)
        spineUI.vrParentChromeContainer = vrChromeContainer

        [subtitleView, spineUI, sidebarUI].forEach {
            $0.frame = bounds
            $0.autoresizingMask = [.width, .height]
            addSubview($0)
            $0.layer?.zPosition=2
        }
        // Set camera-overlays: the wireframe layers sit above the chrome and never take a click; applyVideoFrame frames the view
        // to the picture rectangle.
        cameraWireView.frame = bounds
        cameraWireView.autoresizingMask = [.width, .height]
        addSubview(cameraWireView)
        cameraWireView.layer?.zPosition = 3
        CameraWireframe.shared.attach(cameraWireView)
        // Set camera-feedback: the recording indicator and the photo flash cover the whole player, above everything else.
        cameraFeedbackView.frame = bounds
        cameraFeedbackView.autoresizingMask = [.width, .height]
        addSubview(cameraFeedbackView)
        cameraFeedbackView.layer?.zPosition = 20_000
        CameraFeedback.shared.attach(cameraFeedbackView)

        LayoutEngine.shared.addObserver { [weak self] in
            guard let self = self else { return }
            self.appliedVideoFrame = .zero
            self.applyVideoFrame(bounds: self.bounds)
        }

        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited],
            owner: self, userInfo: nil
        ))

        setupAdaptiveColor()
    }

    @discardableResult
    func refuseEmbedded(_ control:String)->Bool {
        guard embeddedBackend else {return false}
        spineUI.showMPVOSD("gorav unavailable: "+control,force:true)
        print("[engine] backend=gorav refusal=unsupported-control control=\(control)")
        return true
    }
    /// Cross-file menu dispatch without exposing backend ownership. nil means
    /// native mpv owns the command; false is an embedded refusal, not fallback.
    func applyEmbeddedSubtitlePositionPreset(_ pos:Int)->Bool? {
        guard embeddedBackend else{return nil}
        return applyEmbeddedSubtitlePosition(Double(pos))
    }
    /// Actual embedded observations update the existing chrome. No mpv-shaped
    /// synthetic property dictionary or stale mpv poll can overwrite this state.
    func acceptEmbeddedVolume(_ accepted: Float) {
        guard embeddedBackend, accepted.isFinite, accepted >= 0, accepted <= 1 else { return }
        volume = accepted
        sidebarUI.update(currentTime:currentTime,duration:duration,progress:currentProgress(),volume:volume)
    }
    func acceptEmbedded(_ state:EngineObservedState,source:URL?) {
        guard embeddedBackend else {return}
        if let source,source.path != currentFilePath {
            dropCropPacketIntent();cropDetector.cancel();cropDetector.resetLastFile();cancelCropMotion();deferredWindowRefitAspect=nil
            currentFilePath=source.path
            lastSeekableEnd=0;lastVideoTrackID=0
            cropRect=nil;cropPresentationRect=Self.fullSourceCrop;menuCropOwnsSelection=false
            manualMenuCropAspect=nil;manualRedetectInFlight=false;windowRefitAnchorFrame=nil
            sourceCropPropertyRequested=false;sourceCropPropertyActive=false
            videoDisplayW=0;videoDisplayH=0
            _=embeddedSourceCrop?(source.path,Self.fullSourceCrop)
            spineUI.setTitle(source.lastPathComponent)
            subtitleView.setFilePath(source.path)
        }
        if let time=state.timePos,time.isFinite {currentTime=time}
        if let seconds=state.duration,seconds.isFinite {duration=seconds}
        if let paused=state.paused {isPlaying = !paused;subtitleView.playbackPaused=paused;spineUI.updatePlayPauseState(isPlaying:!paused)}
        if let w=state.displayWidth,let h=state.displayHeight,w>0,h>0 {
            videoDisplayW=w;videoDisplayH=h;nativeVideoAspect=w/h;videoLayoutAspect=w/h
        }
        if videoDisplayW>0,videoDisplayH>0 {startAutomaticCropDetection()}
        sidebarUI.update(currentTime:currentTime,duration:duration,progress:currentProgress(),volume:volume)
    }
    func showEngineRoute(_ line:String) {spineUI.showMPVOSD(line,force:true)}

    // MARK: - IPC polling
    
    func startPolling() {
        inputController?.startKeyboardMonitor()
        inputController?.startBrightnessKeyMonitor()
        window?.makeFirstResponder(self)

        guard !embeddedBackend else {return}
        // Export run observation: the owner snapshot is read INLINE on the connection queue (reentrancy-safe accessor), the hub observer is token-scoped (the capture listener slot is untouched).
        exportWire.bindOwner { [pollEngine] in pollEngine.exportOwnerSnapshot() }
        pollEngine.onExportPurgeOnQueue = { [weak self] in   // owner purge (start-file/unload): kill the prepared run's still-queued lines typed FIRST (drop before invalidate), THEN unload the observer
            let runId = self?.exportLease.preparedRun()?.run.runId   // captured BEFORE noteUnloaded: after the unload the prepared run reads nil
            if let runId { self?.persistentConnection.dropExportRun(runId) }
            self?.exportWire.noteUnloaded()
            self?.exportFrameChannelWiring?.invalidate(.unload)
        }
        pollEngine.onExportReceiptOnQueue = { [weak self] in self?.exportWire.noteReceipt() }
        // Frame-request composition: purge/reconnect/unload abandons the pending frame request; ACK/fail reach the tracker from the same labelled observer path.
        exportWire.onPurge = { [exportSettlement] in exportSettlement.abandon() }
        exportWire.onAck = { [exportSettlement] e, o, s in exportSettlement.noteAck(epoch: e, ordinal: o, script: s) }
        exportWire.onFail = { [exportSettlement] e, o, s in exportSettlement.noteFail(epoch: e, ordinal: o, script: s) }
        persistentConnection.onDisconnected = { [exportSettlement, weak self] in   // a dropped connection notifies the pending attempt; the seam demands a fresh prepare
            exportSettlement.abandon()
            self?.exportFrameChannelWiring?.invalidate(.reconnect)
        }
        persistentConnection.onExportEntryDropped = { [exportSettlement] tag, _ in   // every unwritten queued entry ends its exact attempt (typed terminal)
            if let raw = tag.attempt { exportSettlement.abandonAttempt(ExportFrameAttempt(raw: raw)) }
        }
        if exportHubToken == nil { exportHubToken = ScriptMessageHub.addObserver { [weak self] args in self?.exportWire.handle(args: args) } }
        pollEngine.onLayoutInvalidated = { [weak self] in self?.invalidateOpeningLayout() }
        pollEngine.onResults = { [weak self] results, meta in
            MainThreadDiag.time("pollResults") { self?.handlePollResults(results, meta: meta) }
        }
        // G4: publish every flush to the engine-neutral observation surface
        // (G5 control bus / G6 presentation receipt consume it there).
        pollEngine.onObservation = { state, _ in
            EngineObservationCenter.shared.ingest(state)
        }
        pollEngine.start()
        startTestScrollHarness()
    }

    // MARK: - Geometry test harness (GOR_TRACE_GEOM=1 only)

    var testScrollHarnessGeneration: UInt64 = 0

    /// Test-only geometry drives (GOR_TRACE_GEOM=1 only): while the trace is
    /// on, poll user-data properties and apply each new value through the
    /// real code paths. Lets the self-test exercise these without
    /// synthesizing AppKit events; inert in normal runs.
    ///   gor-test-hud-scroll: whole-row HUD scroll delta (the wheel path's
    ///     clamp/layout), each new nonzero value consumed once.
    ///   gor-test-vr-mode: 0/1 VR toggle through setVRModeEnabled (180d).
    ///   gor-test-vr-sub-dial: absolute subtitle depth in points through
    ///     VR180Controller.setSubtitleDepth (>=0) or pref removal (-1), for
    ///     magnitude and snapshot/restore (180d/181.2).
    ///   gor-test-vr-key: a key spec like "shift-alt-]" driven as a REAL
    ///     NSEvent through the app's own key monitor, so the ipd-vs-dial
    ///     isolation leg exercises the actual modifier-mask routing (181.2).
    func startTestScrollHarness() {
        guard GeomTrace.on, ProcessInfo.processInfo.environment["GOR_TEST_VR_CONTROL"] == "1" else { return }
        testScrollHarnessGeneration &+= 1
        let generation = testScrollHarnessGeneration
        let client = ipcClient
        // Rest snapshot: the selftest restores the user's actual pref state
        // (including its absence) after exercising the dial.
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let dial = ThreeDSubtitleDepth.dial(self.vr180Controller?.subtitleDepthPoints ?? VR180Controller.subtitleDepthDefault)
            let signed = dial * (self.swapEyes ? -1 : 1)
            let had = self.vr180Controller?.hasSubtitleDepthPref ?? false
            GeomTrace.log("vrSubDepth", String(format: #"{"k":"vrSubDepth","dial":%.1f,"offset":%.1f,"swap":%d,"had":%d}"#,
                dial, signed, self.swapEyes ? 1 : 0, had ? 1 : 0))
            self.vr180Controller?.snapshotIPDForTest()   // exact saved-preference snapshot (presence + value)
            GeomTrace.log("vrIPD", String(format: #"{"k":"vrIPD","v":%.17g}"#, (self.vr180Controller?.testCurrentBaseIPD ?? 0)))
            GeomTrace.log("vrMode", String(format: #"{"k":"vrMode","on":%d}"#, self.vrModeEnabled ? 1 : 0))
        }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            // Test-owned only: one bounded socket roundtrip for all requests, rather than seven
            // serial receive timeouts. Missing/error replies remain unknown, never a successful zero.
            let requests: [(String, Int)] = [("vr180-look/distance-trace",9310),("gor-test-hud-scroll",9301),
                ("gor-test-vr-mode",9302),("gor-test-vr-sub-dial",9303),("gor-test-vr-ipd-restore",9306),("gor-test-vr-key",9305)]
            var replies: [Int: [String:Any]] = [:]
            var lastPollStatus = ""
            func refreshTestReplies() {
                let payload = requests.map { prop, rid in
                    String(format: #"{"command":["get_property","user-data/%@"],"request_id":%d}"#, prop,rid)
                }.joined(separator:"\n") + "\n"
                replies = [:]
                for line in client.queryBatch(payload,timeout:0.6) {
                    guard let data=line.data(using:.utf8),
                          let reply=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
                          let rid=reply["request_id"] as? Int, requests.contains(where:{$0.1==rid}) else {continue}
                    replies[rid]=reply
                }
                let states=requests.map { prop,rid in "\(rid):\(replies[rid]?["error"] as? String ?? "timeout/noReply")" }.joined(separator:",")
                if states != lastPollStatus {
                    lastPollStatus = states
                    GeomTrace.log("testPoll", "{\"k\":\"testPoll\",\"status\":\"\(states)\"}")
                }
            }
            func poll(_ prop: String, _ rid: Int) -> Double? {
                guard replies[rid]?["error"] as? String == "success" else {return nil}
                return replies[rid]?["data"] as? Double
            }
            func pollString(_ prop: String, _ rid: Int) -> String? {
                guard replies[rid]?["error"] as? String == "success" else {return nil}
                return replies[rid]?["data"] as? String
            }
            var lastRows: Double = 0
            var haveLast = false
            var lastVRMode: Double = 0
            var lastDial: Double = -2   // -1 is meaningful (clear pref)
            var lastKey: String = ""
            var lastRestoreIPD: Double?
            var lastDistanceTrace = ""
            while true {
                Thread.sleep(forTimeInterval: 0.4)
                guard let self, self.testScrollHarnessGeneration == generation else { return }
                refreshTestReplies()
                // Distance geometry (block 182 2): the values come from vr180-look.lua's own computation
                // (d, s_today/s_cap/s_total, offset, capped, infeasible, reason) read back as is; Swift does
                // not repeat the clamp math.
                if let tr = pollString("vr180-look/distance-trace", 9310), tr != lastDistanceTrace, tr.hasPrefix("{") {
                    lastDistanceTrace = tr
                    GeomTrace.log("vrDistance", tr)
                }
                // Keep this test-owned VR session's actual controls visible for pixel evidence. Normal runs
                // never enter this GeomTrace-gated harness; no camera or persistent UI preference is changed.
                if lastVRMode == 1 {
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        self.wakeUI()
                    }
                }
                if let neutral = poll("gor-test-hud-scroll", 9301), neutral == 0, haveLast {
                    haveLast = false
                    GeomTrace.log("hudScrollDrive", "{\"k\":\"hudScrollDrive\",\"v\":0}")
                }
                if let rows = poll("gor-test-hud-scroll", 9301),
                   rows != 0, rows == rows.rounded(), abs(rows) < 1000,
                   !(haveLast && rows == lastRows) {
                    haveLast = true; lastRows = rows
                    let rowDelta = Int(rows)
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        GeomTrace.log("hudScrollDrive", "{\"k\":\"hudScrollDrive\",\"v\":\(rowDelta)}")
                        self.spineUI.drivePhotonHUDScrollForTest(rows: rowDelta)
                    }
                }
                if let mode = poll("gor-test-vr-mode", 9302), mode != lastVRMode {
                    lastVRMode = mode
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        ThreeDStore.shared.dispatch(.setOutput(mode == 1 ? .vr180 : .off))   // 191b-T: test hook folded into the store; the direct setVRModeEnabled bypass is deleted
                        if mode == 1 { self.wakeUI() }
                    }
                }
                if let dial = poll("gor-test-vr-sub-dial", 9303), dial >= -1, dial != lastDial {
                    lastDial = dial
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        if dial < 0 {
                            self.vr180Controller?.clearSubtitleDepth()
                        } else {
                            self.vr180Controller?.setSubtitleDepth(dial)
                        }
                        self.applySubtitleDepthOffset()
                    }
                }
                // Absolute cleanup only; key routing is tested independently.
                if let value = poll("gor-test-vr-ipd-restore", 9306), value.isFinite,
                   abs(value) <= VR180Controller.baseIPDLimit, value != lastRestoreIPD {
                    lastRestoreIPD = value
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        self.vr180Controller?.restoreBaseIPDForTest(value)
                    }
                }
                if let key = pollString("gor-test-vr-key", 9305), !key.isEmpty, key != lastKey {
                    lastKey = key
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.testScrollHarnessGeneration == generation else { return }
                        self.sendTestKey(key)
                    }
                }
            }
        }
    }

    /// 181.2 review: drive a REAL NSEvent through the app's own local key
    /// monitor (the actual modifier-mask routing), not the setter functions.
    /// Spec form: "shift-alt-]" - dash-separated modifiers then [ or ].
    /// Test-only (harness callers are GOR_TRACE_GEOM-gated).
    func sendTestKey(_ spec: String) {
        guard GeomTrace.on else { return }
        var flags: NSEvent.ModifierFlags = []
        var rest = spec
        while true {
            if rest.hasPrefix("shift-") { flags.insert(.shift); rest.removeFirst(6) }
            else if rest.hasPrefix("alt-") { flags.insert(.option); rest.removeFirst(4) }
            else { break }
        }
        let keyCode: UInt16 = rest == "[" ? 33 : rest == "]" ? 30 : 0xFFFF
        // The real key window's number + a point inside this view, so window
        // routing and the monitor's focus checks behave natively; the event
        // then goes through NSApp.sendEvent into the app's own local monitor.
        let winNum = window?.windowNumber ?? 0
        let loc = window.map { $0.convertPoint(toScreen: convert(NSPoint(x: bounds.midX, y: bounds.midY), to: nil)) } ?? .zero
        guard keyCode != 0xFFFF,
              let event = NSEvent.keyEvent(with: .keyDown, location: loc, modifierFlags: flags,
                                           timestamp: 0, windowNumber: winNum, context: nil,
                                           characters: rest, charactersIgnoringModifiers: rest,
                                           isARepeat: false, keyCode: keyCode) else { return }
        NSApp.sendEvent(event)
    }

    // MARK: - Poll result handling

    var cameraPlaybackShutDown = false
    var ambientPlaybackFileEnded = false
    /// The film has ended (the file-ended flag the ambient gate uses); CameraLive.filmInPlayer reads it.
    var playbackEnded: Bool { ambientPlaybackFileEnded }
    /// The engine's video view inside this overlay (gorav); mpv draws in its own window under the overlay. Q3: the gorav surface
    /// lives in its own host window (GorAVHostWindow), not here, so this is nil for both engines and the pip's zPosition 1 orders it.
    var videoSurfaceView: NSView? { nil }
    /// Owner 2026-12-06 17:06: File > close film. The film is stopped and the readout cleared exactly as when the camera leaves the player.
    func closeFilm() {
        print("[player] close film: path \(currentFilePath.isEmpty ? "none" : "set") -> idle, readout cleared")
        stopCameraStream()
    }
    // The camera pip keeps the mouse where only passive layers cover it (owner 17:06: buttons over it still work).
    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit: NSView? = super.hitTest(point)
        guard let pip = CameraPip.shared.view, pip.superview === self, !pip.isHidden,
              pip.frame.contains(convert(point, from: superview)) else { return hit }
        return CameraPipHit.pipTakes(hit, pip: pip, root: self) ? pip : hit
    }
    var cameraPauseIntentPending = false
    var cameraLoadedVideoActive = false
    var cameraFileGeneration: UInt64 = 0

    func setCameraPlaybackActive(_ active: Bool, vrActive: Bool = false) {
        cameraLoadedVideoActive = active && !cameraPlaybackShutDown
        contentAdaptiveDimming?.playbackActive = cameraLoadedVideoActive
        vr180Controller?.playbackActive = vrActive && !cameraPlaybackShutDown
        vr180Controller?.loadedVideoActive = cameraLoadedVideoActive
    }

    func shutDownPlaybackCamera() {
        cameraFileGeneration &+= 1
        cameraPlaybackShutDown = true
        setCameraPlaybackActive(false)
    }

    func suspendPlaybackCamera() {
        // Sleep retires this controller; the fresh wake controller has no quit latch.
        cameraFileGeneration &+= 1
        ambientPlaybackFileEnded = true
        setCameraPlaybackActive(false)
    }

    func updateAmbientPlaybackGate(_ results: [String: Any]) {
        let path = results["path"] as? String ?? ""
        if results["pause"] as? Bool == true { cameraPauseIntentPending = false }
        // A loaded audio-only file is not camera authority. Selected video identity
        // comes from mpv, not a cached display size or the pause flag.
        let selectedVideoID = results["current-tracks/video/id"] as? Int ?? 0
        let movingVideo = selectedVideoID > 0 &&
            results["current-tracks/video/albumart"] as? Bool == false &&
            results["current-tracks/video/image"] as? Bool == false
        let active = movingVideo && !path.isEmpty &&
            results["idle-active"] as? Bool == false && !ambientPlaybackFileEnded && !isTorrentStopped
        setCameraPlaybackActive(active, vrActive: active && results["pause"] as? Bool == false &&
                                !cameraPauseIntentPending)
    }

    func synchronizeLoadedVideoCamera() {
        let generation = cameraFileGeneration
        let client = ipcClient
        let payload = ["path", "idle-active", "current-tracks/video/id", "pause",
                       "user-data/adaptive-brightness-enabled", "current-tracks/video/albumart",
                       "current-tracks/video/image"].enumerated().map { index, key in
            "{\"command\":[\"get_property\",\"\(key)\"],\"request_id\":\(7100 + index)}"
        }.joined(separator: "\n")
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let lines = client.queryBatch(payload, timeout: 0.8)
            var snapshot: [String: Any] = [:]
            let keys = ["path", "idle-active", "current-tracks/video/id", "pause",
                        "user-data/adaptive-brightness-enabled", "current-tracks/video/albumart",
                        "current-tracks/video/image"]
            for line in lines {
                guard let data = line.data(using: .utf8),
                      let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      reply["error"] as? String == "success",
                      let id = reply["request_id"] as? Int, (7100..<7107).contains(id),
                      let value = reply["data"], !(value is NSNull) else { continue }
                snapshot[keys[id - 7100]] = value
            }
            let result = snapshot
            DispatchQueue.main.async { [weak self] in
                guard let self, generation == self.cameraFileGeneration,
                      !self.cameraPlaybackShutDown, !self.ambientPlaybackFileEnded else { return }
                self.updateAmbientPlaybackGate(result)
                if let enabled = result["user-data/adaptive-brightness-enabled"] as? Bool {
                    self.contentAdaptiveDimming?.runtimeEnabled = enabled
                }
            }
        }
    }

    var lastEOF = false
    var eofPath: String?

    /// Owner-log 260918: the process tap died and delivered digital zero for
    /// 330+s of confirmed advancing playback (subtitle/SpineUI fonts flat), and
    /// the post-seek rebuffer froze mpv on a black frame for 153s while the
    /// dimming read it as a dark scene and dragged brightness down. Both fixes
    /// key off one signal computed here from the 200ms poll: is the playhead
    /// actually advancing, and is playback audible.
    func updatePlaybackLiveness(timePos t: Double, results: [String: Any]) {
        let now = ProcessInfo.processInfo.systemUptime
        if livenessLastTimePos.map({ abs(t - $0) > 0.05 }) ?? true {
            livenessLastAdvanceAt = now
        }
        livenessLastTimePos = t
        let paused = results["pause"] as? Bool ?? true
        let secondsSinceAdvance = now - livenessLastAdvanceAt

        // Item 2: hold the dimming off frozen seek/rebuffer frames.
        let seeking = results["seeking"] as? Bool ?? false
        let ended = wtPlaybackEnded || (results["eof-reached"] as? Bool ?? false)
        let stalled = Self.computePlaybackStalled(paused: paused, seeking: seeking,
                                                  ended: ended, duration: duration,
                                                  secondsSinceAdvance: secondsSinceAdvance)
        if stalled != playbackStalled {
            playbackStalled = stalled
            if #available(macOS 12.0, *) {
                contentAdaptiveDimming?.playbackStalled = stalled
            }
        }

        // Item 1: independent proof that mpv is audibly advancing. The tap's
        // zero-content diagnostic could never distinguish a dead tap from a
        // quiet passage on sample content alone; this signal is the missing
        // liveness proof. ~1Hz is ample against SCE's 3s freshness window.
        let muted = results["mute"] as? Bool ?? false
        let vol = results["volume"] as? Double ?? 100
        let audibleAdvancing = !paused && !muted && vol > 0 && secondsSinceAdvance < 0.5
        if audibleAdvancing, now - livenessLastNoteAt >= 1.0 {
            livenessLastNoteAt = now
            ScreenCaptureEngine.shared.notePlaybackLiveness()
        }
    }

    /// Dimensions can precede file-loaded/playback-restart. Never bind a WT
    /// capture to that absent/old playback lifetime. Decoded restart also calls
    /// this helper, even when the dimensions have not changed since the poll.
    /// Heat: a hot machine keeps the booked WT retry but does not run its heavy
    /// scan pass while thermal pressure is serious+ (owner 95C report 2026-11-15:
    /// two utility threads pegged decoding a streamed DVD title, retry every 45 s).
    /// The same 45 s timer re-arms without charging the per-file budget again (it
    /// was charged once at scheduling) until the box cools, then the auto path runs.
    /// 199az: a pending no-crop search restarts immediately on seek, resolution/aspect change, track
    /// switch and cache growth past the scanned range, with a fresh +2/+5/+10/30s cadence. The reset
    /// covers a search armed for retry AND a scan in flight (entry still nil on the first scan): the
    /// cancel bumps the retry generation, so the old scan's delayed completion dies on its token
    /// guard. A settled crop and a locked manual crop are untouched.
    func restartPendingWTCropSearch(_ why: String) {
        guard !currentFilePath.isEmpty, CropDetector.isWTPlayback(currentFilePath),
              wtCropRetry[currentFilePath] != nil || cropDetector.isPending, !cropSearchOwnsSelection,
              !menuCropOwnsSelection else { return }
        // A buffer-growth restart skips a pending scan that still holds fresh evidence: its own
        // result re-fires the search with the grown range (startAutomaticCropDetection computes
        // positions from the current ranges at fire time), so progress continues without
        // cancel/restart churn. A scan whose evidence has gone stale is cancelled instead,
        // because its result would be dropped on arrival.
        if cropDetector.isPending {
            guard cropScanGuard.scanDoomed(nowPlayhead: currentTime) else {
                if lastBufferGrowthSkipNote != lastBufferGrowthNote {
                    lastBufferGrowthSkipNote = lastBufferGrowthNote
                    print("[cropdetect] buffer-growth restart skipped: scan already pending (\(why)) up=\(ppCropUptime())")
                }
                return
            }
            print("[cropdetect] pending scan's anchor and samples went stale (\(why)); rescanning the grown range")
        }
        lastBufferGrowthNote = "";lastBufferGrowthSkipNote = ""
        print("[cropdetect] restarting the crop search (\(why)) up=\(ppCropUptime())")
        // Owner 2m50s crop report: a buffer-growth restart must not reset the retry backoff to
        // attempt 1 (the 199az "restart at once on cache growth" intent is the immediate rescan,
        // not erasing the retry count). The entry is kept so the next indecisive result backs off
        // 2/5/10/30s as designed instead of rescanning every 2s.
        cropDetector.cancel(); cropDetector.resetLastFile()
        startAutomaticCropDetection(needsRedetect: true)
    }
    func fireWTCropRetry(_ scheduled: String,token:Int) {
        guard currentFilePath==scheduled,cropDetector.retryToken==token,!menuCropOwnsSelection,!cropDetector.isPending else{return}
        if !isPlaying { print("[cropdetect] retry re-armed: playback paused, no scan up=\(ppCropUptime())"); DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in guard let self, self.currentFilePath == scheduled else { return }; self.fireWTCropRetry(scheduled,token:token) }; return }
        if HeatTelemetry.thermalPressure { print("[cropdetect] retry deferred: thermal pressure up=\(ppCropUptime())"); DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in guard let self, self.currentFilePath == scheduled else { return }; self.fireWTCropRetry(scheduled,token:token) }; return }
        print("[cropdetect] retry fired attempt=\(self.wtCropRetry[scheduled]?.n ?? 0) file=\((scheduled as NSString).lastPathComponent) up=\(ppCropUptime())")
        self.startAutomaticCropDetection(needsRedetect:true)
    }
    var cropSearchWake:UInt64=0
    var cropSearchWakePending=false
    func maintainAutomaticCropSearch(_ attempt:Int=0) {
        guard !presentationIsQuitting,!cropDetectionStopped,!currentFilePath.isEmpty,
              CropDetector.isWTPlayback(currentFilePath),!menuCropOwnsSelection else{return}
        guard !cropSearchWakePending else{return}
        cropSearchWakePending=true
        let ticket=cropSearchWake,path=currentFilePath,opening=cropSourceOpening
        DispatchQueue.main.asyncAfter(deadline:.now()+Self.wtCropRetryDelay(attempt:attempt+1)) { [weak self] in
            guard let self,self.cropSearchWake==ticket,self.currentFilePath==path,self.cropSourceOpening==opening else{return}
            self.cropSearchWakePending=false
            guard !self.presentationIsQuitting,!self.cropDetectionStopped,!self.menuCropOwnsSelection else{return}
            if let accepted=self.commandAcceptedCropRect,accepted != Self.fullSourceCrop {return}
            if self.cropReceiptOwnsAutoSearch {return}   // pending final acceptance: recovery owns the intent, no rescan and no re-arm
            self.maintainAutomaticCropSearch(min(attempt+1,3))
            if self.isPlaying,!HeatTelemetry.thermalPressure,!self.cropDetector.isPending {
                self.cropDetector.resetLastFile()
                self.startAutomaticCropDetection(needsRedetect:true)
            }
        }
    }
    /// Magnet playback-start crop trigger (owner 10-12 00:28: automatic as
    /// playback starts, not before). A WT stream is admitted with
    /// cache-pause-initial=yes, so the decoder's first restart can arrive
    /// while the initial cache hold still pauses real playback; the true
    /// playback-start signal for a WT path is the poll-delivered
    /// paused-for-cache true -> false transition. Additive only: an accepted
    /// crop, a scan in flight, or a user-owned selection makes it a no-op.
    /// The retry ladder (2/5/10/30 s) and the auto search window are pinned
    /// and untouched. A user pause during the hold defers consumption to the
    /// unpause poll, matching the "as playback starts" requirement.
    var wtInitialCacheHoldSeen = false
    func noteWTCachePauseState(_ pausedForCache: Bool?) {
        guard let pausedForCache, CropDetector.isWTPlayback(currentFilePath) else { return }
        if pausedForCache { wtInitialCacheHoldSeen = true; return }
        guard wtInitialCacheHoldSeen, isPlaying else { return }
        wtInitialCacheHoldSeen = false
        if !cropDetector.isMainPlaybackReady() { cropDetector.setMainPlaybackReady(true) }
        if let accepted = commandAcceptedCropRect, accepted != Self.fullSourceCrop { return }
        guard !cropDetector.isPending else { return }
        print("[cropdetect] magnet cache hold lifted - playback start triggers the automatic search up=\(ppCropUptime())")
        startAutomaticCropDetection(needsRedetect: cropFreshMeasurementRequired)
    }
    func startAutomaticCropDetection(needsRedetect: Bool = false) {
        guard !presentationIsQuitting,!cropDetectionStopped else{return}
        if cropReceiptOwnsAutoSearch {return}   // every automatic caller, including needsRedetect, stays silent while the final crop is pending or unresolved
        maintainAutomaticCropSearch()
        if embeddedBackend && embeddedSourceCrop == nil {return}
        guard !mediaTransitionPending else {return}
        refreshCropSourcePacking()
        // Set behaviour-restore (owner 2026-12-05 00:00: "once a crop is done, no measuring again and again in such
        // state changes"). Every automatic path to a scan comes through here (after seek / playback-restart, cache hold lifted,
        // WT retries and wakes, fresh-measure follow-ups, buffer growth, 3D off, tools changes). In 2D, with the file's settled crop
        // for this packing, none of them scans: the settled crop is put back if it is not on, re-driven if a seek dropped its intent,
        // and otherwise left alone. A real source change (coded dimensions, packing, a new file) clears or misses the settled key;
        // manual Redetect and the crop menu keep their own paths.
        // Set transition-findings (owner 2026-12-05 16:54, log 16:36). Two holes the log showed: (a) in PiP with head tracking or the
        // hand on, the viewport flag (head tracking / 3D) changed, refreshCropSourcePacking raised cropPackingNeedsRedetect and that
        // condition let two full scans through (log lines 3798, 3876); the settled key already holds what changes the picture
        // (stereo, top-bottom), so the flag is consumed here instead. (b) 3D in on a 2D file scanned twice (1207, 1438) and applied
        // the same crop; in 3D the settled crop now goes back on the same way, without a scan.
        if !manualRedetectInFlight,
           let s = settledCrop, s.path == currentFilePath, s.key == settledCropKey {
            cropPackingNeedsRedetect = false
            settledSkipCount += 1
            let kind: String = needsRedetect ? "redetect" : (vrModeEnabled ? "3d" : "auto")
            if cropRect != s.rect {
                lastCropTransitionAt = .distantPast
                if cropRect == nil { transitionCrop(.apply(s.rect), confidence: 1, manual: false) }
                else { transitionCrop(.reRect(s.rect), confidence: 1, manual: false) }
                cropFreshMeasurementRequired = false
                print("[CROP-SETTLED] scan skipped (\(kind)): settled crop put back \(s.rect.debugDescription) now=\(String(describing: cropRect))")
            } else if cropFreshMeasurementRequired {
                cropFreshMeasurementRequired = false
                requestRealCrop(s.rect, automatic: true, measured: true, newIntent: true)
                print("[CROP-SETTLED] scan skipped (\(kind)): settled crop re-driven (its intent was dropped by a seek) \(s.rect.debugDescription)")
            } else if PPController.cropFitGateEmits(settledSkipCount) {
                print("[CROP-SETTLED] scan skipped (\(kind)): settled crop on, skips=\(settledSkipCount)")
            }
            return
        }
        // Set transition-findings (log 16:36, the WT 4K stream): six full scans, each "decisive=true early=false rect=nil" (no
        // bars), one every ~30 s for the whole session. Three such automatic results in a row settle the file as having no bars;
        // after that no automatic path scans it while no crop is on. Manual Redetect, a crop result, new coded dimensions or a
        // new file end it.
        if !manualRedetectInFlight, cropRect == nil, let nb = settledNoBars, nb.path == currentFilePath, nb.key == settledCropKey {
            cropPackingNeedsRedetect = false
            settledSkipCount += 1
            if PPController.cropFitGateEmits(settledSkipCount) {
                let kind: String = needsRedetect ? "redetect" : "auto"
                print("[CROP-SETTLED] scan skipped (\(kind)): file settled with no bars, skips=\(settledSkipCount)")
            }
            return
        }
        guard !menuCropOwnsSelection, !currentFilePath.isEmpty,
              (!currentFilePath.hasPrefix("http://localhost") || CropDetector.isWTPlayback(currentFilePath)),
              videoDisplayW > 0, videoDisplayH > 0,
              !cropDetector.isPending, !cropSearchOwnsSelection || needsRedetect || cropPackingNeedsRedetect else { return }
        if CropDetector.isWTPlayback(currentFilePath), !cropDetector.isMainPlaybackReady() { return }
        cropPackingNeedsRedetect=false
        cropFitScan &+= 1
        print("[cropdetect] dimensions ready \(Int(videoDisplayW))x\(Int(videoDisplayH)) — triggering up=\(ppCropUptime())"); cropScanGuard.begin(playhead: currentTime)
        cropDetector.detect(filePath: currentFilePath, videoW: videoDisplayW,
                            videoH: videoDisplayH, fallbackDuration: duration)
    }

    /// Pure stall decision, Linux-harness tested. Stall = not paused, not
    /// ended, finite-duration file (excludes live/IPTV, whose time-pos does
    /// not advance reliably), and mpv mid-seek or playhead frozen. Paused
    /// seeks and paused/EOF frames are deliberately NOT stalls: sampling the
    /// frame the user is looking at stays intentional there.
    static func computePlaybackStalled(paused: Bool, seeking: Bool, ended: Bool,
                                       duration: Double, secondsSinceAdvance: Double) -> Bool {
        guard !paused, !ended, duration.isFinite, duration > 0 else { return false }
        if seeking { return true }
        return secondsSinceAdvance >= 2.5
    }

    // TRAP-06: IPTV title comes from iptvChannelTitle, never media-title.
    func handlePollResults(_ results: [String: Any], meta: PollEngine.Meta) {
        // Music-mode exit fence (clearPlaybackReadout): no title, time or duration from the poll until mpv reports another path, or
        // the same path again after a new open has finished loading (the exit's "stop" keeps mediaTransitionPending until then).
        if let hold = readoutHold, let p = results["path"] as? String, !p.isEmpty, p != hold || !mediaTransitionPending { readoutHold = nil; print("[readout] hold released: next open") }
        let readoutHeld = readoutHold != nil
        // P4: a (re)connect invalidates every retained margin (ipc.rst: a closed
        // connection unregisters observations; values re-anchor via fresh
        // initial deliveries) and re-reads the filter chain once, read-only.
        // Subsection probes: fixed name set, bounded by TimedSectionAccumulator (maxNames 48, top 8
        // printed per window); the unwrapped video-crop block below holds the function's only early return.
        MainThreadDiag.time("poll.head") {
        if meta.connGen != lastSeenConnGen {
            lastSeenConnGen = meta.connGen
            filmFrameSequenceFloor.removeAll()
            osdFilterUncertain = true
            osdMutationGen &+= 1
            latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
            sendOsdChainQuery()
        }
        // Gate before checkpoints/runtimeEnabled can schedule any camera work.
        updateAmbientPlaybackGate(results)
        let path = results["path"] as? String
        if path != eofPath {
            eofPath = path; lastEOF = false
            if let app = NSApp.delegate as? AppDelegate {
                app.magnetEpisodeTracker.noteMediaStarted(path: path, startedSource: app.lastMagnetURL)
            }
        }
        if !readoutHeld, let d = results["duration"] as? Double {
            duration = d; ThreeDFilmInfo.shared.set(path: path, fps: (results["container-fps"] as? NSNumber)?.doubleValue, frames: (results["estimated-frame-count"] as? NSNumber)?.intValue)
        }

        if let path = results["path"] as? String, let token = Self.wtPlaybackToken(path) {
            if token != wtObservedToken {
                wtObservedToken = token
                wtPlaybackEnded = false
                wtUserPauseIntent = false
                wtLastPosition = nil
                wtLastDuration = nil
                wtLastPositionAt = nil
                lastSentPlayheadAt = .distantPast
                lastSentPlayhead = -999
            }
            if let t = results["time-pos"] as? Double, t.isFinite {
                wtLastPosition = t
                wtLastPositionAt = ProcessInfo.processInfo.systemUptime
            }
            if let d = results["duration"] as? Double, d.isFinite, d > 0 { wtLastDuration = d }
        }
        }
        MainThreadDiag.time("poll.timepos") {
        if !readoutHeld, let t = results["time-pos"] as? Double {
            currentTime = t
            sendPlayheadToWTServer(t, duration: duration, mediaPath: results["path"] as? String)
            if #available(macOS 12.0, *) {
                contentAdaptiveDimming?.checkAmbientCheckpoints(currentTime: t, duration: duration)
            }
            updatePlaybackLiveness(timePos: t, results: results)
        }
        }
        MainThreadDiag.time("poll.pause") {

        if results["eof-reached"] as? Bool == true, !lastEOF, !wtPlaybackEnded, wtObservedToken != nil {
            wtPlaybackEnded = true
            sendWTPlaybackEvent("eof")
        }
        if let p = results["pause"] as? Bool {
            // SubtitleView freezes fade/weight animation while paused. Set on
            // every observation (its didSet dedupes) so a missed edge or a
            // stale self-derived value can't wedge it.
            subtitleView.playbackPaused = p; SubtitleSampleGovernor.shared.paused = p
            let playing = !p
            if playing != isPlaying {
                isPlaying = playing
                brightness.updateForPlayback(isPlaying: playing)
                spineUI.updatePlayPauseState(isPlaying: playing)
                sendPauseStateToWTServer(isPlaying: playing)
                if !playing {
                    if #available(macOS 12.0, *) {
                        contentAdaptiveDimming?.handlePlaybackPaused()
                    }
                }
            }
        }
        
        let eof = results["eof-reached"] as? Bool ?? false
        if eof && !lastEOF {
            // A magnet pick that played to its end arms the next-episode prefill.
            if let app = NSApp.delegate as? AppDelegate {
                app.magnetEpisodeTracker.notePlaybackFinished(path: results["path"] as? String)
            }
            if currentTime < 5.0 {
                iptvModeController?.handlePollEOF(currentTime: currentTime)
            }
        }
        lastEOF = eof

        if let vol = results["volume"] as? Double {
            let newVol = Float(vol / 100)
            if newVol != volume {
                volume = newVol
                spineUI.updateVolume(newVol)
            }
        }
        }
        MainThreadDiag.time("poll.path") {

        if let p = results["path"] as? String, !p.isEmpty, p != currentFilePath {
            currentFilePath   = p
            setFilmFrameIdentity(p)
            // gor 514: mint this path's open identity; its dims arrivals
            // and its first file-loaded share it (at most one apply).
            mintOpeningFitOpen(fraction: GorVideoFit.openBaselineFraction)
            pushFitMetrics()   // screen for the NEXT open (this one was sized from the previous push)
            openingFitAwaitingFirstLoad = true
            openingFitSawEndFile = false
            openingFitNonBaselineApplied = false
            // New file: playhead identity resets; a stale stall must not hold
            // the dimming against the new file's first frames.
            livenessLastTimePos = nil
            livenessLastAdvanceAt = 0
            playbackStalled = false
            if #available(macOS 12.0, *) {
                contentAdaptiveDimming?.playbackStalled = false
            }
            resetCropForOpening()
            cropDetector.cancel()
            cropDetector.resetLastFile()
            nativeVideoAspect = nil
            videoLayoutAspect = nil
            videoLayoutRotation = 0
            videoDisplayW     = 0
            videoDisplayH     = 0
            trackListCache.removeAll()
            subtitleView.clearAll()
            if !ThreeDRecognitionBridge.internalMedia(p) && p != vr180Controller?.recognitionPath {vr180Controller?.resetForFileChange()}
            contentAdaptiveDimming?.resetAmbientCheckpoints()
            subtitleView.setFilePath(p)
            stereoManualAspect = nil
            spineUI.isPGSCodec = false
            autoPlayTried = false
            ipcCommand(#"{"command":["set_property","sid","auto"]}"#)
            if musicModeController?.isMusicMode != true {
                appliedVideoFrame           = .zero
                appliedVideoFrameWindowSize = .zero
            }
            let isTorrentActive = !((NSApp.delegate as? AppDelegate)?.currentTorrentURL ?? "").isEmpty
            let isYtdlLive = results["ytdl_is_live"] as? Bool ?? false
            let isLive = self.isIptvMode || isTorrentActive || isYtdlLive || CameraLive.isStreamPath(p)   // set camera-live
            if isLive != self.isLive {
                self.isLive = isLive
                let signal = isLive ? "true" : "false"
                ipcCommand("{\"command\":[\"script-message-to\",\"photon\",\"set-live\",\"\(signal)\"]}")
            }
            sidebarUI.isLiveStream = isLive
        }
        }
        MainThreadDiag.time("poll.cropnote") {

        if mediaTransitionPending && mediaTransitionLoaded,
           let p=results["path"] as? String,p==currentFilePath,!p.isEmpty,
           let w=results["video-params/dw"] as? Double,let h=results["video-params/dh"] as? Double,w>0,h>0 {
            finishMediaTransition()
        }
        }
        let cropPropertyAspectChanged=noteCropPropertyLayout(results,tag:meta.layoutReadbackTag)
        if !cropMotionActive,let crop = results["video-crop"] as? String {
            let changed = crop != lastSourceCropValue
            lastSourceCropValue=crop
            sourceCropPropertyActive = !crop.isEmpty
            if changed, crop.isEmpty, let kept = cropReassertableRect, sourceCropPropertyRequested {
                // mpv dropped our crop (vo reconfig etc.) while we still own an applied one: re-issue it.
                print(CropInvariant.keptLine("video-crop cleared externally"))
                requestRealCrop(kept)
                return
            }
            if changed, !vrModeEnabled, (!usesCropCommandReceipts || manualMenuCropAspect != nil) {
                if sourceCropPropertyActive, let c = SBSGeometry.parseCrop(crop) {
                    refitWindowForCrop(aspect:manualMenuCropAspect ?? (usesCropCommandReceipts ? currentOpeningPropertyAspect:nil) ?? c.0/c.1)
                } else if !sourceCropPropertyRequested { if surfaceToolsEnabled, !menuCropOwnsSelection, let rect=cropRect {requestRealCrop(rect)} else {refitWindowForCrop(aspect:stereoManualAspect ?? manualMenuCropAspect ?? nativeVideoAspect)} }
            }
        }
        // File-path handling above can reset this flag in the same poll.
        // Once playback has begun, cache readiness must never undo a pause.
        MainThreadDiag.time("poll.title") {
        if results["pause"] as? Bool == false {
            autoPlayTried = true
        }

        if !readoutHeld, let t = results["media-title"] as? String, musicModeController?.isMusicMode != true, !isTorrentStopped {
            let isUrlLike = t.hasPrefix("http://") || t.hasPrefix("https://")
                         || t.hasPrefix("rtsp://")  || t.hasPrefix("rtmp://")
            if !iptvChannelTitle.isEmpty {
                spineUI.setTitle(iptvChannelTitle)
            } else if !isUrlLike && !t.isEmpty {
                spineUI.setTitle(t)
            }
            if t != lastMediaTitle, !t.isEmpty { lastMediaTitle = t }
        }
        }
        MainThreadDiag.time("poll.dims") {

        // Music mode keeps its own window and layout, but its cover art is a picture the 3D menu can present (owner 2026-12-02
        // 02:09: Shift+S and the SBS menu did nothing on the cover). 3D recognition binds the film identity the 3D store needs;
        // without it every 3D action was dropped by the reducer (no currentFilm). The window, crop and layout code below stays out of music mode.
        if musicModeController?.isMusicMode == true && !mediaTransitionPending,
           let coverW = results["video-dec-params/w"] as? Double ?? results["video-dec-params/dw"] as? Double, coverW > 0,
           let coverH = results["video-dec-params/h"] as? Double ?? results["video-dec-params/dh"] as? Double, coverH > 0 {
            vr180Controller?.autoDetectFromVideoParams(
                stereoMode: results["video-params/stereo-in"] as? String,
                width: coverW, height: coverH, filename: currentFilePath,
                pixelAspect: results["video-dec-params/par"] as? Double ?? 1,
                sourceCrop: results["video-crop"] as? String,
                containerMetadata: results["metadata"] as? [String:String] ?? [:]
            )
            // The music window follows what is on screen (reconcileMusicWindow): the cover's own aspect, or the pair while 3D owns it.
            let coverPAR = results["video-dec-params/w"] is Double ? (results["video-dec-params/par"] as? Double ?? 1) : 1
            musicCoverAspect = coverW * coverPAR / coverH
            reconcileMusicWindow()
        }
        if musicModeController?.isMusicMode != true && !mediaTransitionPending {
            let newW = results["video-params/dw"] as? Double ?? 0
            let newH = results["video-params/dh"] as? Double ?? 0
            videoLayoutRotation = results["video-params/rotate"] as? Double ?? 0
            if let w = results["video-dec-params/dw"] as? Double,
               let h = results["video-dec-params/dh"] as? Double {
                nativeVideoAspect = Self.rotatedAspect(width:w,height:h,rotation:videoLayoutRotation)
            }
            videoLayoutAspect = Self.rotatedAspect(width: newW, height: newH, rotation: videoLayoutRotation)
            let flatGeometry=vr180Controller?.requestsFlatSBSGeometry(for:currentFilePath) == true ? Self.flatSourceGeometry(results):nil
            filmGeometryBasis=flatGeometry?.basis ?? "unchanged"
            vr180Controller?.autoDetectFromVideoParams(
                stereoMode: results["video-params/stereo-in"] as? String,
                width: flatGeometry?.w ?? (results["video-dec-params/w"] as? Double ?? results["video-dec-params/dw"] as? Double ?? newW),
                height: flatGeometry?.h ?? (results["video-dec-params/h"] as? Double ?? results["video-dec-params/dh"] as? Double ?? newH), filename: currentFilePath,
                pixelAspect:flatGeometry?.par ?? (results["video-dec-params/par"] as? Double ?? 1),
                sourceCrop:results["video-crop"] as? String,
                containerMetadata:results["metadata"] as? [String:String] ?? [:]
            )
            refreshCropSourcePacking()
            refreshStereoMenuGeometry()
            let dw   = results["dwidth"]           as? Double ?? 0
            let dh   = results["dheight"]          as? Double ?? 0
            let osdW = results["osd-width"]        as? Double ?? 0
            let osdH = results["osd-height"]       as? Double ?? 0

            var finalW: Double
            var finalH: Double
            if currentFilePath.isEmpty {
                finalW = osdW > 0 ? osdW : 0
                finalH = osdH > 0 ? osdH : 0
            } else {
                finalW = dw > 0 ? dw : newW
                finalH = dh > 0 ? dh : newH
            }

            // video-crop changes post-crop dwidth/dheight, not the source identity. Keep the last
            // full display dimensions for scan ownership; videoLayoutAspect above remains post-crop.
            // Our own crop never changes the source identity (set surface-crop-atomic, owner log 2026-12-04 01:16). The poll's own
            // video-crop is read here as well, because sourceCropPropertyActive is not updated while a crop motion runs: the film's
            // first crop landed during its motion, the cropped 1464x1080 was stored as the film's display size, and when head
            // tracking handed that crop to vr180-look (video-crop cleared, dwidth back to 1920) it looked like a new source. Crop
            // detect cancelled, measured again and moved the crop twice (0.1208 -> 0.1219 -> 0.1208), each a 0.42 s crop motion.
            if sourceCropPropertyActive || !((results["video-crop"] as? String) ?? "").isEmpty, videoDisplayW>0,videoDisplayH>0 {
                finalW=videoDisplayW;finalH=videoDisplayH
            }
            // gor 514 real crop: while our @gorcrop is live mpv's dwidth/dheight are the CROPPED size. The
            // detection / menu dimensions stay the FULL frame, so map it back (no false "dimensions changed").
            if videoDisplayW > 0, videoDisplayH > 0,
               cropMPV.knownCroppedSizes.contains(where: { abs(Double($0.w) - finalW) < 1 && abs(Double($0.h) - finalH) < 1 }) {
                finalW = videoDisplayW
                finalH = videoDisplayH
            }

            if finalW > 0, finalH > 0 {
                // gor 514: freshness tracking for the file-loaded
                // immediate attempt (dims can precede file-loaded).
                if dw > 0 && dh > 0 {
                    lastDisplayDimsValid = true
                    lastDisplayDimsPath = currentFilePath
                }
                // Set pip-3d (log 18:29, Himiko, 3D in during PiP: "dims changed disp=1454x1080", then "[CROP-SETTLED] cleared: coded
                // dimensions changed (a new source picture)" and two full scans). 1454 = 1920 x 0.7573: the settled crop's own
                // cropped size reported as display dimensions, then 1920 again when 3D took the crop off; knownCroppedSizes did not
                // hold it in that moment. A size that is the full picture times the settled crop (or the other way round) is the
                // same source with or without its crop: the full size is kept, nothing is cleared and nothing is re-measured.
                var cropEcho: Bool = false
                if let s = settledCrop, s.path == currentFilePath, videoDisplayW > 0, videoDisplayH > 0 {
                    let fw: Double = Double(s.rect.width), fh: Double = Double(s.rect.height)
                    let toCropW: Double = videoDisplayW * fw, toCropH: Double = videoDisplayH * fh
                    let fromCropW: Double = finalW * fw, fromCropH: Double = finalH * fh
                    let isCropped: Bool = abs(finalW - toCropW) < 2 && abs(finalH - toCropH) < 2
                    let isUncropped: Bool = abs(videoDisplayW - fromCropW) < 2 && abs(videoDisplayH - fromCropH) < 2
                    let real: Bool = fw < 0.999 || fh < 0.999
                    if real && isCropped && (finalW != videoDisplayW || finalH != videoDisplayH) {
                        print("[CROP-SETTLED] display \(Int(finalW))x\(Int(finalH)) is the settled crop of \(Int(videoDisplayW))x\(Int(videoDisplayH)): same source, kept")
                        finalW = videoDisplayW; finalH = videoDisplayH
                    } else if real && isUncropped {
                        cropEcho = true
                        print("[CROP-SETTLED] display \(Int(finalW))x\(Int(finalH)) is the uncropped picture of \(Int(videoDisplayW))x\(Int(videoDisplayH)): same source, settled crop kept")
                    }
                }
                let dimsChanged = (finalW != videoDisplayW || finalH != videoDisplayH)
                videoDisplayW = finalW
                videoDisplayH = finalH
                if dimsChanged {
                    if cropRect != nil { print(CropInvariant.transitionLine("dims changed", crop: cropRect, display: (finalW, finalH))) }
                    // I31 / TRAP-07: cancel only after fresh dimensions change, not on stale nonzero dimensions.
                    iptvModeController?.cancelBlackScreenWarning()
                    var needsRedetect = false
                    if !cropEcho, !currentFilePath.isEmpty,   // set pip-3d: the crop's own size is not a new source
                       (!currentFilePath.hasPrefix("http://localhost") || CropDetector.isWTPlayback(currentFilePath)),
                       cropRect != nil || wtCropRetry[currentFilePath] != nil {
                        // Coded dims changed under an applied crop (rendition
                        // hop, broadcast AR switch): keep the rect displayed
                        // while re-measuring — anti-flap. The decisive result
                        // drives any transition through the crop state machine.
                        print("[cropdetect] dimensions changed with crop applied or search pending — re-measuring")
                        if settledCrop != nil { print("[CROP-SETTLED] cleared: coded dimensions changed (a new source picture)"); settledCrop = nil }   // set behaviour-restore
                        if settledNoBars != nil { print("[CROP-SETTLED] no-bars cleared: coded dimensions changed"); settledNoBars = nil }   // set transition-findings
                        noBarsRun = nil
                        wtCropRetry[currentFilePath] = nil
                        cropDetector.cancel()
                        cropDetector.resetLastFile()
                        needsRedetect = true
                    }
                    appliedVideoFrame           = .zero
                    appliedVideoFrameWindowSize = .zero
                    // gor 514 (F-A): ONLY actual display dimensions
                    // (dwidth/dheight - post-rotation, SAR-corrected) may
                    // fire the fit; a coded-dims-only transient keeps the
                    // arm until display dims arrive.
                    if dw > 0 && dh > 0 {
                        applyOpeningFitIfArmed(videoW: finalW, videoH: finalH)
                    }
                    applyVideoFrame(bounds: bounds)
                    startAutomaticCropDetection(needsRedetect: needsRedetect)
                }
                if mediaTransitionNeedsFit, dw>0, dh>0,
                   let freshAspect=stereoManualAspect ?? manualMenuCropAspect ?? nativeVideoAspect ?? videoLayoutAspect {
                    mediaTransitionNeedsFit=false
                    applyOpeningFitIfArmed(videoW:finalW,videoH:finalH)
                    if vrModeEnabled {refreshStereoMenuGeometry(force:true)}
                    else {refitWindowForCrop(aspect:freshAspect)}
                    startAutomaticCropDetection()
                }
                if cropPackingNeedsRedetect {startAutomaticCropDetection(needsRedetect:true)}
            } else {
                // gor 514: nothing on screen - stored freshness is stale.
                lastDisplayDimsValid = false
                if videoDisplayW != 0 || videoDisplayH != 0 {
                    videoDisplayW               = 0
                    videoDisplayH               = 0
                    appliedVideoFrame           = .zero
                    appliedVideoFrameWindowSize = .zero
                }
            }
        }

        if cropPropertyAspectChanged,!cropMotionActive {
            appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero
            applyVideoFrame(bounds:bounds)
        }
        }
        MainThreadDiag.time("poll.osd") {
        reconcileCropPropertyWindow()
        // P4 (card 713): observed osd-dimensions acceptance. Runs AFTER every
        // landed commit above, so accept-time tags match just-committed state.
        acceptOsdDims(results: results, meta: meta)
        }
        MainThreadDiag.time("poll.subs") {

        // Stereo custom subtitles own the one visible source. Outside stereo preserve the
        // native renderer choice. Never show custom until both native visibility flags are OFF.
        AVSessionTrace.shared.sample(results,stereo:vrModeEnabled)
        if let value=results["sub-scale"] as? Double {
            acceptSubtitleScale(value)
        }
        if let value=results["sub-delay"] as? Double {subtitleView.setSubtitleDelay(value)}
        if let value=results["sub-pos"] as? Double {
            if pendingSubtitleModePosition == nil || abs(value-pendingSubtitleModePosition!)<0.000001 {
                pendingSubtitleModePosition=nil;subtitleView.setSubtitlePosition(value)
            }
        }
        let primaryNative=results["sub-visibility"] as? Bool ?? false
        let secondaryNative=results["secondary-sub-visibility"] as? Bool ?? false
        // Visibility OPTIONS do not prove a renderer has a track. mpv defaults
        // secondary-sub-visibility=true even with secondary-sid=false/no track.
        let nativeReported = SubtitleRendererOwnership.nativeVisible(primaryVisible: primaryNative,
            secondaryVisible: secondaryNative, primaryID: results["current-tracks/sub/id"], secondaryID: results["secondary-sid"])
        let stereoCustomOwnsSubtitles = vr180Controller?.vrModeEnabled == true || LiveCaptionController.shared.isActive
        if stereoCustomOwnsSubtitles && nativeReported {
            ipcCommand(#"{"command":["set_property","sub-visibility",false]}"#)
            ipcCommand(#"{"command":["set_property","secondary-sub-visibility",false]}"#)
        }
        let mpvNativeSubs = nativeReported && !stereoCustomOwnsSubtitles
        // Hide custom until the native OFF acknowledgement is observed, so no frame has two sources.
        subtitleView.setNativeSubtitleRendererActive(nativeReported)
        GeomTrace.logChanged("subtitleOwner", "{\"k\":\"subtitleOwner\",\"stereo\":\(stereoCustomOwnsSubtitles),\"nativeVisible\":\(nativeReported),\"customVisible\":\(!nativeReported),\"trackedTilt\":\(headTrackingEnabled)}")
        if !LiveCaptionController.shared.isActive && !mpvNativeSubs {
            let mpvSubText  = results["sub-text"] as? String
            let subStart    = results["sub-start"] as? Double ?? 0
            let subEnd      = results["sub-end"]   as? Double ?? 0
            let subDuration = subEnd - subStart

            if let subText = mpvSubText, !subText.isEmpty {
                let delay=results["sub-delay"] as? Double ?? 0
                let window=SubtitleMenuTiming.displayWindow(start:subStart,end:subEnd,delay:delay)
                subtitleView.show(text: subText,duration:subDuration,at:currentTime,
                    cueStart:window.start,cueEnd:window.end)
                if !SubtitleCueStore.shared.cues.isEmpty {
                    SubtitleCueStore.shared.cues = []
                }
            }
            subtitleView.checkExternalCue(at: currentTime)
        }

        recordSubtitleProbe(results: results, nativeReported: nativeReported)
        if let subCodec = results["current-tracks/sub/codec"] as? String {
            let isPGS = subCodec == "dvd_subtitle" || subCodec == "hdmv_pgs_subtitle"
            if isPGS {
                spineUI.isPGSCodec = true
                subtitleView.setPGSCodec(true, mediaTitle: lastMediaTitle.isEmpty ? nil : lastMediaTitle)
            }
        }

        if let msg = results["osd-msg1"] as? String {
            let clean = Self.cleanMPVOSD(msg)
            if !clean.isEmpty {
                if clean != lastShownMPVOSD {
                    spineUI.showMPVOSD(clean)
                    lastShownMPVOSD = clean
                }
            } else {
                lastShownMPVOSD = ""
            }
        } else {
            lastShownMPVOSD = ""
        }

        if spineUI.isOSDVisible() { spineUI.refreshOSD(string: osdString()) }
        }
        MainThreadDiag.time("poll.cache") {
        TransferProbeAdmission.update(path: currentFilePath, seconds: results["demuxer-cache-duration"] as? Double, pausedForCache: (results["seeking"] as? Bool == true) ? true : results["paused-for-cache"] as? Bool, stamp: "\(meta.connGen):\(meta.keySeq["demuxer-cache-duration"] ?? 0):\(meta.keySeq["paused-for-cache"] ?? 0)")
        noteWTCachePauseState((results["seeking"] as? Bool == true) ? nil : results["paused-for-cache"] as? Bool)   // mid-seek the cache flag is forced, not a hold signal
        if let cacheState  = results["demuxer-cache-state"] as? [String: Any],
           let cacheRanges = cacheState["seekable-ranges"]  as? [[String: Any]],
           let lastRange   = cacheRanges.last,
           let end         = lastRange["end"]               as? Double,
           duration > 0 {
            let bufferProgress = end / duration
            sidebarUI.seekBar.bufferProgress = bufferProgress
            if end > lastSeekableEnd { lastSeekableEnd = end }
            // 199az: cache growth past the range the pending search could see restarts it at once.
            if let pending = wtCropRetry[currentFilePath], !cropSearchOwnsSelection, end > pending.scannedEnd + 2 {
                // The armed retry already fires with the grown range (positions are computed at fire time), so a
                // rescan inside its window is the every-2s churn the 2/5/10/30s backoff exists to prevent (owner
                // 2m50s crop report). Fold it into the scheduled fire; only a DUE retry restarts at once (199az).
                if ProcessInfo.processInfo.systemUptime >= pending.t + Self.wtCropRetryDelay(attempt: pending.n) {
                    let growth = "\(Int(pending.scannedEnd))s -> \(Int(end))s"
                    if growth != lastBufferGrowthNote {
                        lastBufferGrowthNote = growth
                        print("[cropdetect] buffer grew past the scanned range (\(growth)) up=\(ppCropUptime())")
                    }
                    restartPendingWTCropSearch("buffer-growth")
                } else {
                    bufferGrowthFolded &+= 1
                    if bufferGrowthFolded == 1 || bufferGrowthFolded % 64 == 0 {
                        print("[cropdetect] buffer-growth folded into the scheduled retry (attempt \(pending.n)), total=\(bufferGrowthFolded)")
                    }
                }
            }

            if end >= 5.0, duration > 0, !isPlaying, !autoPlayTried {
                autoPlayTried = true
                ipcCommand(#"{"command":["set_property","pause",false]}"#)
            }
        }

        // 199az: a video track switch (same file, new current-tracks/video/id) restarts a
        // pending crop search at once. The first observation of a file (0 -> id) is not a switch.
        if let vid = results["current-tracks/video/id"] as? Int, vid != lastVideoTrackID {
            let switched = lastVideoTrackID > 0 && vid > 0
            lastVideoTrackID = vid
            if switched { restartPendingWTCropSearch("track-switch") }
        }

        if let enabled = results["user-data/adaptive-brightness-enabled"] as? Bool {
            contentAdaptiveDimming?.runtimeEnabled = enabled
        }
        }
        MainThreadDiag.time("poll.frame") {

        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }; applyVideoFrame(bounds: bounds)
        // H-0759 (in2 P3): one pure decision per poll. sidebar = the exact PollApplyGate rule (time, duration, progress) plus torrentStopped;
        // layout = bounds moved by 0.5 pt or more (counted only: applyVideoFrame above still runs every poll because it also reads osd size, crop,
        // tilt and the committed film frame, not only the bounds); volume = its own bucket (the sidebar update does not read it).
        let pollSnap = PollSnapshot(time: isTorrentStopped ? 0 : currentTime, duration: isTorrentStopped ? 0 : duration,
                                    progress: isTorrentStopped ? 0 : currentProgress(), volume: volume, torrentStopped: isTorrentStopped,
                                    boundsWidth: Double(bounds.width), boundsHeight: Double(bounds.height))
        if let change = pollDiff(old: lastPollSnapshot, new: pollSnap) {
            lastPollSnapshot = pollSnap
            if change.contains(.layout) { MainThreadDiag.count("poll.layout") }
            if change.contains(.volume) { MainThreadDiag.count("poll.volume") }
            if change.contains(.sidebar) {
                MainThreadDiag.count("sidebar.apply")
                sidebarUI.update(currentTime: pollSnap.time, duration: pollSnap.duration, progress: pollSnap.progress, volume: volume)
            } else {
                MainThreadDiag.count("sidebar.skip")
            }
        } else {
            MainThreadDiag.count("sidebar.skip")
        }
        }
    }


    // MARK: - Teardown

    deinit {
        print("[PPController] deinit ipcPath=\(ipcPath) self=\(ObjectIdentifier(self)) up=\(String(format: "%.3f", ProcessInfo.processInfo.systemUptime))")
        // Token removal: a callback already snapshotted by an in-flight deliver is a no-op after this (the hub checks an active flag at call time).
        if let t = exportHubToken { ScriptMessageHub.removeObserver(t) }
        stopCropFreshFollowthrough()
        pollEngine.stop()
        persistentConnection.stop()
        brightness.teardown()
        brightness.restore()
        cropMotionTimer?.invalidate()
        cropDetector.cancel()

        // cropDetector.cancel() closes only this detector's retained lifelines
        // and removes its own socket paths. Never name-kill another player's mpv.

    }

    // stored properties moved from extensions in PPController-Crop.swift (Swift forbids them in extensions)
    var lastCropTransitionAt: Date = .distantPast
    var manualRedetectInFlight = false
    var cropActionGeneration: UInt64 = 0
    var surfaceDrawableSnapshot:(Double,Double)?;var surfaceCropAwaitingDrawable=false
    var latestOsdDims: [String: Double]? = nil
    var latestOsdEpoch: (osdW: Double, osdH: Double, rotation: Double, path: String)? = nil
    var osdFilterUncertain = false
    var filterMayExist = false
    var osdLayoutSeq: UInt64 = 0
    var osdAcceptFloor: UInt64 = 0
    var lastAcceptedOsdSeq: UInt64 = 0
    var lastSeenConnGen: UInt64 = 0
    var osdMutationGen: UInt64 = 0
    var activeFlowGen: UInt64 = 0     // generation the current .probing-rooted flow started under
    var removingGen: UInt64 = 0       // generation at the latest entry into .removing
    var resetRemovalGen: UInt64 = 0   // generation at the latest uncertainty-setting resetForNewFile
    var chainQueryGen: UInt64 = 0     // generation at the latest chain readback send
    var osdDimsAvailable = true
    var nextOsdQueryId = 3_000_001
    var pendingOsdChainQueryId: Int? = nil
    var cropWindowRecoveryTicket:UInt64=0
    var cropWindowRecoveryKey:(tag:String,aspect:Double,attempts:Int)?
    var cropWindowIssuedLayout:(tag:String,aspect:Double)?
    var windowRefitAnchorFrame: NSRect?
    var deferredWindowRefitAspect: Double?
    var cropFitEvidence = CropFitEvidenceEncoder()
    var cropFitGateCounts: [String: Int] = [:]
    var cropFitLoad: UInt64 = 0
    var cropFitScan: UInt64 = 0
    var embeddedSubDelay=0.0
    var embeddedAudioDelay=0.0
    var embeddedSubScale=1.0
    var embeddedSubPosition=100.0
    let fitInputs=PlayerFitInputs()
    var isTorrentStopped = false
    var pendingStreamStartPos: Double?
    var lastSentPlayhead: Double = -999
    var lastSentPlayheadAt: Date = .distantPast
    var wtUserPauseIntent = false
    var wtPlaybackEnded = false
    var wtObservedToken: String?
    var wtLastPosition: Double?
    var wtLastDuration: Double?
    var wtLastPositionAt: TimeInterval?
    var wtEventSequence = 0
    var wtRecoveryInFlight = false
    var wtLastRecoveryAt = Date.distantPast
    var lastSubtitleProbeAt: TimeInterval = 0
    lazy var subtitleMenuCommands = SubtitleMenuCommands(transport: self)
}

