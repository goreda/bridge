// ThreeD/VR.swift
// VR control: VR180 controller, stereo control input, distance model, look-tools route, native look commands, native look input owner and intent adapter, capture consumer rules and blink command route.
// Uses: Foundation, AppKit, CoreGraphics, CoreImage, Darwin, IOKit, IOKit.ps, QuartzCore
// Engine: both
import AppKit
import CoreImage
import Foundation
import IOKit
import IOKit.ps
import CoreGraphics
import Darwin
import QuartzCore

// MARK: - VR180Controller.swift
final class VR180Controller {

    private(set) var vrModeEnabled = false { didSet { ThreadCpuDiag.vrMode = vrModeEnabled;if !vrModeEnabled {onSubtitleTilt?(0,0);onUITilt?(0)} } }

    var vrModeSetByAutoDetect = false
    private var flatStereoFile = false; var filmLooksStereo: Bool { detectedStereoKind != nil }; func showOSDLine(_ t: String) { showBlinkOSD(t) }
    private var flatAutoEyeAspect: Double = 0
    var flatUIEyeAspect: Double? {flatStereoFile && flatAutoEyeAspect > 0 ? flatAutoEyeAspect : nil}
    var isFlatStereo: Bool {flatStereoFile}
    var isFlat2D3D: Bool {projectionKind == "flat-2d3d"}
    func requestsFlatSBSGeometry(for path:String)->Bool {MainActor.assumeIsolated {
        let s=ThreeDStore.shared.snapshot;guard !path.isEmpty,s.currentFilm == ThreeDRecognitionBridge.filmID(path:path) else{return false}
        let p=ThreeDPresentationPlan.make(state:s);return p.luaKind=="flat-2d3d" && p.output == .sbs
    }}
    var expectsSBSFilmFrame:Bool {appliedPlan?.output == .sbs || appliedPlan?.output == .halfSBS}
    var presentsFlatSBSGeometry:Bool {appliedPlan?.luaKind=="flat-2d3d" && appliedPlan?.output == .sbs}
    var usesLegacyPreviewChrome:Bool {sourceIsFlatPreview && appliedPlan?.output == .vr180}
    private var sourceIsFlatPreview:Bool {projectionKind.hasPrefix("flat-")}
    var cropSourcePacking: (stereo: Bool, topBottom: Bool) {
        // The plan includes rendered-source replacements; output SBS alone is not source stereo.
        let kind=MainActor.assumeIsolated {ThreeDPresentationPlan.make(state:ThreeDStore.shared.snapshot).luaKind}
        return CropSourcePacking.flags(kind)
    }
    var isTopBottom: Bool { projectionKind == "flat-tb" }
    private var projectionKind = "mono"
    private var projectionKey = ""

    private(set) var headTrackingEnabled = false
    /// Set menus-soft-gaze (owner 2026-12-04 22:00: "surround, soft sadece 3d modunda çalışıyor. onun normal modda da çalıştığından
    /// emin olalım"). Soft draws the film's own blurred edge into the outside of the picture, which only vr180-look's shader can do;
    /// the player background is one flat colour. In 2D that shader runs on the plain path while head tracking or blink is on. Soft
    /// with an outside on screen (fullscreen; PPController sets surroundOutsideVisible) becomes a third user of that same path, with
    /// the same crop and fit ownership (PPController.surfaceToolsEnabled) and no camera. A window fitted to the film has no
    /// outside, so a windowed 2D film keeps playing without the shader, as before.
    private(set) var softSurroundSurface = false
    private var softSurroundWanted = false
    var surroundOutsideVisible = false { didSet { if surroundOutsideVisible != oldValue { refreshSoftSurroundSurface("outside") } } }
    func refreshSoftSurroundSurface(_ why: String) {
        // Set eye-soft-crop: surroundOutsideVisible now comes from the MPV window's fullscreen (PPController.noteMPVFullscreenForSurround).
        let want = softSurroundWanted && surroundOutsideVisible && loadedVideoActive && !vrModeEnabled
        guard want != softSurroundSurface else { return }
        softSurroundSurface = want
        print("[SURROUND] soft 2d surface=\(want) why=\(why) wanted=\(softSurroundWanted) outside=\(surroundOutsideVisible) loaded=\(loadedVideoActive) head=\(headTrackingEnabled) blink=\(blinkLogEnabled)")
        refreshToolsActive()
        if !headTrackingEnabled && !blinkLogEnabled { onExplorableSurface?() }
    }

    /// Cross-eye order (block 180 3a). false = default order, true = swapped halves.
    /// Persisted in UserDefaults; every VR disparity sign reads this flag.
    static let swapEyesDefaultsKey = "gor.vr.swapEyes"
    /// Head-tracking opt-in (block 180 3b). VR entry (auto-detect, menu, shift+v)
    /// enables the shader only; the camera starts ONLY from an explicit shift+h /
    /// menu head-tracking choice. The last explicit choice is remembered here
    /// (UserDefaults) but is never used to start the camera by itself.
    static let headTrackingDefaultsKey = "gor.vr.headTracking"
    /// VR entry restores prior auto tracking, except an explicit saved off or a test-owned camera opt-out.
    static var headTrackingAutoStartAllowed: Bool {
        guard ProcessInfo.processInfo.environment["GOR_VR_TEST_NO_CAMERA"] != "1" else { return false }
        return (UserDefaults.standard.object(forKey: headTrackingDefaultsKey) as? Bool) ?? true
    }
    private(set) var headTrackingPreferred=false
    /// Pause ownership for the both-eyes-closed >2 s gesture (see LongClosureOwnership).
    private var longClosureOwner = LongClosureOwnership()
    private(set) var swapEyes=false
    private var headTrackingCameraActive = false
    private var blinkCameraActive = false
    /// Hand gestures (set hand-gestures): the store's .hand value, and whether its camera leg (owner 4) is running.
    private(set) var handGesturesPreferred = false
    private var handCameraActive = false
    /// Set camera-wire-gestures: the wireframe holds the hand leg. While the claim stands the 3D effects replay leaves `.hand`
    /// alone, so a store pass can never overwrite the wireframe's request (the store itself is still never written from here).
    private var handClaimedByWireframe = false
    /// The hand leg's real state, read by the wireframe so it compares against reality instead of its own last request.
    var handGesturesOn: Bool { handGesturesPreferred }
    /// The wireframe's own entry point: claim the leg first, then apply through the ordinary path (remember=false as before).
    func setWireframeHandGestures(_ on: Bool) {
        handClaimedByWireframe = on
        setHandGesturesEnabled(on, remember: false)
    }
    /// Recognized hand gestures, main queue, only while a file is loaded. PPController routes them to InputController.
    var onHandGesture: ((HandGestureEvent) -> Void)?
    /// Every VR entry defaults ON, but an explicit saved OFF survives re-entry and relaunch.
    private var blinkControlPreferred=false
    /// Set only when the head-motion leg actually called HeadTracker.start(); GOR_VR_SIM_POSE=1
    /// acquires no camera consumer, so the matching stop must never release the blink leg's.
    private var headOwnsRealCameraConsumer = false
    /// File-loaded signal fed by PPController from cameraLoadedVideoActive (UI lane owns every
    /// PPController write). Unlike playbackActive this does NOT drop on pause: blink needs
    /// frames while paused, or the bilateral-double pause toggle could never resume.
    var loadedVideoActive = false {
        didSet {
            guard loadedVideoActive != oldValue else { return }
            longClosureOwner.retire()   // file boundary
            // A file boundary retires the recognizer epoch so a previous file's
            // first blink or held wink cannot act on the replacement file.
            if #available(macOS 12.0, *) {
                if loadedVideoActive { if blinkControlPreferred { _ = setBlinkControlEnabled(true, osd: false, remember: false) } }
                else {
                    HeadTracker.shared.blinkLogEnabled = false
                    HeadTracker.shared.flushBlinkSummary(osd: nil)
                    blinkControlDidStop(osd: nil)
                }
            }
            updateCaptureConsumers()
            refreshSoftSurroundSurface("loaded")   // set menus-soft-gaze
        }
    }
    var playbackActive = false {
        didSet {
            guard playbackActive != oldValue else { return }
            longClosureOwner.playbackChanged(active: playbackActive)
            updateCaptureConsumers()
        }
    }

    static let vrYawPitchDegPerPoint: Double = 0.15
    static let vrFovDegPerMagnifyUnit: Double = -60.0

    static let vrAutoFullscreen: Bool = false
    // VR output fills the whole drawable (screen in fullscreen, window when windowed): vr180-look.lua
    // sets keepaspect=no on enable and restores the user's prior value on disable, and derives each
    // eye's horizontal fov from its viewport aspect (fixed vertical fov). No aspect override is sent.

    static let headRotationGain: Double = 1.0
    static let headTranslateMetersPerUnit: Double = 0.20
    static let headLeanNudgeFovDegPerUnit: Double = -150.0
    static let headIpdNudgePerUnit: Double = 0.06 * 2

    static let headTrackingRestFovDeg: Double = 135.0
    // Block184 restores the exact pre181 mapping (6f5e28345 parent): -150 degrees per box unit.
    // Noise belongs to the one-euro filter, never to a reduced control gain.
    static let headFovGain: Double = 1.0
    static let headDeadZoneRad: Double = 0.004
    static func softDeadZone(_ x: Double) -> Double {
        let m = max(0.0, abs(x) - headDeadZoneRad)
        return x < 0 ? -m : m
    }
    private static let headZTranslateSign: Double = -1.0

    /// The ipd dial (block 182 2): canonical state is the OFFSET IN MILLIMETRES on the 63 mm default,
    /// persisted in UserDefaults (gor.vr.ipdOffsetMM), so a display change never changes the physical
    /// offset. vr180-look converts it with the current viewport and CGDisplayScreenSize mm/px.
    /// The NDC statics below (step 0.02, limit 0.3) are today's dial units; they convert to mm once,
    /// at the M1 full-screen eye half-width (2560 px / 2 eyes / 2 at 25.4/227 mm per px, Apple 111883).
    static let ipdOffsetMMDefaultsKey = "gor.vr.ipdOffsetMM"
    static let ndcToMM: Double = (2560.0 / 2.0 / 2.0) * (25.4 / 227.0)
    private var currentIPDOffsetMM: Double = 0
    /// NDC-equivalent at the M1 scale, kept for the existing test surface and the vrIPD "v" field.
    private var currentBaseIPD: Double { currentIPDOffsetMM / Self.ndcToMM }
    static let baseIPDStep:  Double = 0.02
    static let baseIPDLimit: Double = 0.3

    /// Block184 dial is a dimensionless depth factor. Default1 gives crossed0.4% eye width for
    /// subtitles and0.8% for UI. A new key avoids reinterpreting old point offsets as this scale.
    static let subtitleDepthDefaultsKey = "gor.vr.subtitleDepthScale.v184"
    static let subtitleDepthDefault: Double = 1.0
    static let subtitleDepthStep:    Double = 0.25
    static let subtitleDepthLimit:   Double = 8.0
    private(set) var subtitleDepthPoints: Double = {
        let stored = UserDefaults.standard.object(forKey: VR180Controller.subtitleDepthDefaultsKey) as? Double
        return stored ?? VR180Controller.subtitleDepthDefault
    }()

    func setSubtitleDepth(_ points: Double) {
        subtitleDepthPoints = max(0, min(Self.subtitleDepthLimit, points))
        UserDefaults.standard.set(subtitleDepthPoints, forKey: Self.subtitleDepthDefaultsKey)
    }

    func adjustSubtitleDepth(by delta: Double) {
        setSubtitleDepth(subtitleDepthPoints + delta)
    }

    /// Whether the user has a stored pref at all (snapshot/restore needs the
    /// difference between "8 stored" and "no pref, default 8").
    var hasSubtitleDepthPref: Bool {
        UserDefaults.standard.object(forKey: Self.subtitleDepthDefaultsKey) != nil
    }

    func clearSubtitleDepth() {
        UserDefaults.standard.removeObject(forKey: Self.subtitleDepthDefaultsKey)
        subtitleDepthPoints = Self.subtitleDepthDefault
    }
    private let lookOperations: VR180LookOperations
    private let storeCommands: VR180StoreCommandOperations

    init(lookOperations: VR180LookOperations, storeCommands: VR180StoreCommandOperations) {
        self.lookOperations = lookOperations
        self.storeCommands = storeCommands
        resetTestVRProperty()
    }

    func invalidateOpenReceipt() { openReceipt.reset(); lastAutoDetectKey = nil }
    func invalidateAutoFitEntry() {autoFitEntry=""}
    private var openReceipt=ThreeDOpenReceipt()
    /// Replay key for autoDetectFromVideoParams: the poll flush resends identical inputs every flush,
    /// and every branch in that function is a pure function of this key plus the open receipt.
    /// The eye fields are load-bearing: the probe callback can change ONLY probeEyeAspect/probeEyeCrop
    /// (pixel evidence with unchanged projection/SBS/TB), and publishProjection consumes probeEyeCrop -
    /// a key without them skips that re-entry and withholds the measured eye crop.
    private struct AutoDetectKey: Equatable {
        var stereoMode: String?; var width: Double; var height: Double; var filename: String
        var pixelAspect: Double; var sourceCrop: String?; var containerMetadata: [String:String]
        var probeProjection: String?; var probeStereoSBS: Bool; var probeStereoTB: Bool
        var probeEyeAspect: Double?; var probeEyeCrop: SBSEyeCrop.NormalizedCrop?
    }
    private var lastAutoDetectKey: AutoDetectKey?
    func resetForFileChange() {
        Diag.mediaRecord("3D-CLOSE file=\(URL(fileURLWithPath:recognitionPath).lastPathComponent) generation=\(recognitionGeneration) revision=\(routeRevision) output=\(appliedPlan?.output.rawValue ?? "none")")
        invalidateOpenReceipt()
        vrModeEnabled=false;ScreenCaptureEngine.shared.vrModeActive=false;autoFitEntry="";updateCaptureConsumers()
        resetTestVRProperty()
        appliedThreeD=nil;appliedPlan=nil;appliedEffects=nil;appliedInternal=nil
        vrModeSetByAutoDetect = false
        flatStereoFile = false
        projectionKey = ""
        manualProjection = nil; recognitionGeneration &+= 1; recognitionPath = ""; recognitionIdentity = ""
        probeStarted = false; probeFinished = false; probeProjection = nil; probeStereoSBS = false;probeEyeAspect=nil;probeEyeCrop=nil;sourceMeasuredEyeAspect=nil;probeStereoTB=false
        latestWidth = 0; latestHeight = 0; latestStereo = nil
        projectionKind="mono"
        openingProjection=nil
    }

    // State is owned by ThreeDStore. Recognition supplies evidence, never preferences.
    private var manualProjectionIsCurrentSession=false
    private var manualProjection: String?
    var recognitionPath = ""
    private var recognitionIdentity = ""
    private var recognitionGeneration: UInt64 = 0
    private var probeStarted = false
    var probeFinished = false
    private var probeProjection: String?
    private var openingProjection: String?
    private var probeStereoSBS = false
    private var probeEyeAspect:Double?
    private var probeEyeCrop:SBSEyeCrop.NormalizedCrop?
    private var sourceMeasuredEyeAspect:Double?
    func acceptSourceEyeAspect(_ aspect:Double?) {
        // Detector measurement is UI-only, including legacy/delayed callers.
        clearMeasuredEyeAspect()
    }
    func clearMeasuredEyeAspect() {
        latestSourceCrop=nil; projectionKey=""
        if isTopBottom { sourceMeasuredEyeAspect = latestHeight > 0 ? latestWidth*latestPixelAspect/latestHeight*2 : nil }
        else { sourceMeasuredEyeAspect = SBSGeometry.resolve(width:latestWidth,height:latestHeight,pixelAspect:latestPixelAspect,filename:recognitionPath,stereoProven:true)?.aspect }
    }
    private var probeStereoTB=false
    private var latestStereo: String?
    private var latestContainerMetadata:[String:String]=[:]
    private var recognitionLogKey=""
    private var latestProbeStatus="pending"
    var sourceSuggestion:String {if detectedStereoKind != nil {return detectedStereoKind!};return VRRecognition.suggestion(filename:recognitionPath,width:latestWidth,height:latestHeight)}
    var latestWidth: Double = 0
    var latestHeight: Double = 0
    private var latestPixelAspect:Double=1
    private var latestSourceCrop:(Double,Double)?

    func applyManualSource(_ value:String,enable:Bool) {
        MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setSource(SourceFormatChoice.source(value)))}
    }
    func applySourceOutput(_ output:String) {
        MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setOutput(ThreeDOutput(rawValue:output) ?? .off))}
    }
    func selectProjection(_ kind:String) {
        let map=["flat-2d3d":"flat","flat-sbs":"sbs","flat-tb":"ou","vr180":"vr180"]
        applyManualSource(map[kind] ?? "flat",enable:false)
    }
    func noteManualEnabled(_ enabled:Bool) {
        MainActor.assumeIsolated {let store=ThreeDStore.shared;store.dispatch(.setOutput(enabled ? ThreeDPresentationPlan.restoredOutput(for:store.snapshot):.off))}
    }
    private var appliedThreeD:FilmThreeD?
    private var appliedPlan:ThreeDPresentationPlan?
    private var appliedEffects:ThreeDGlobalEffects?
    private var applyingStore=false
    private var appliedInternal:Bool?
    private var routeRevision: UInt64 = 0
    private var pendingRouteRevision:UInt64?
    private var pendingRouteOutput:ThreeDOutput?
    private var droppedRouteKey=""
    private var autoFitEntry=""
    func applyThreeDState(_ state:ThreeDState,_ effects:[ThreeDEffect],revision:UInt64?=nil) {
        applyingStore=true;defer {applyingStore=false}
        routeRevision=revision ?? MainActor.assumeIsolated {ThreeDStore.shared.revision}
        let revision=routeRevision
        let requestedPlan=ThreeDPresentationPlan.make(state:state)
        let expectedLayout=requestedPlan.vrEnabled ? (["flat-2d3d":0,"flat-sbs":1,"flat-tb":2,"vr180":3,"vr180-tb":4,"vr360-mono":5,"vr360-tb":6][requestedPlan.luaKind] ?? 0):0
        let filename=URL(fileURLWithPath:recognitionPath).lastPathComponent
        let routeEnvelope=VR180LookSerializedWire.storeRevision(revision:revision,luaKind:requestedPlan.luaKind,vrEnabled:requestedPlan.vrEnabled,expectedLayout:expectedLayout,pack:requestedPlan.pack,output:requestedPlan.output.rawValue,engine:requestedPlan.engine.rawValue,generation:recognitionGeneration,filename:filename,pid:ProcessInfo.processInfo.processIdentifier).json
        Diag.mediaRecord("3D-TRANSITION file=\(filename) generation=\(recognitionGeneration) revision=\(revision) previous=\(appliedPlan?.output.rawValue ?? "none") output=\(requestedPlan.output.rawValue) engine=\(requestedPlan.engine.rawValue) phase=requested app_pid=\(ProcessInfo.processInfo.processIdentifier)")
        let recognitionFilm=recognitionPath.isEmpty ? nil:MainActor.assumeIsolated {ThreeDRecognitionBridge.filmID(path:recognitionPath)}
        let identityReady = !recognitionIdentity.isEmpty && state.currentFilm == recognitionFilm
        // Off is a safety exit even without binding. Bound effects keep their
        // existing independent-tools behavior; the normal path below owns Off.
        if requestedPlan.output == .off && !identityReady {
            if let routeEnvelope {sendRaw(routeEnvelope)}
            setVRModeEnabled(false)
        }
        guard identityReady else {
            pendingRouteRevision=revision
            if effects.contains(.reapply),state.currentFilm != nil {pendingRouteOutput=state.current.output}
            let reason=recognitionIdentity.isEmpty ? "identityEmpty":"filmMismatch"
            let key=reason+"|"+(state.currentFilm?.rawValue ?? "none")
            if key != droppedRouteKey {droppedRouteKey=key;Diag.mediaRecord("3D-DROPPED reason=\(reason) storeFilm=\(state.currentFilm?.rawValue ?? "none") recognitionFilm=\(recognitionFilm?.rawValue ?? "none") revision=\(revision)")}
            return
        }
        // Identity may bind before current-file geometry. Keep the requested output
        // pending rather than publishing a zero-aspect flat2D-to-SBS projection.
        if requestedPlan.output == .sbs,requestedPlan.luaKind=="flat-2d3d",requestedPlan.luaAspect<=0,
           knownEyeAspect(kind:"flat-2d3d",filename:recognitionPath,width:latestWidth,height:latestHeight)<=0 {
            pendingRouteRevision=revision
            Diag.mediaRecord("3D-GEOMETRY-PENDING path=\(recognitionPath) width=\(latestWidth) height=\(latestHeight) revision=\(revision)")
            return
        }
        pendingRouteRevision=nil;pendingRouteOutput=nil;droppedRouteKey=""
        let previousProjectionKey=projectionKey
        let forceReapply=effects.contains(.reapply)
        if forceReapply {projectionKey=""}
        if let routeEnvelope {sendRaw(routeEnvelope)}
        let plan=ThreeDPresentationPlan.make(state:state)
        var desired=state.current;desired.source=plan.filmSource;desired.output=plan.output
        let engine=plan.engine
        let internalMedia=state.renderedSource != nil && state.renderedOutput == plan.output
        if internalMedia && desired.output == .anaglyph {desired.output = .off}
        if internalMedia != appliedInternal {
            sendRaw(VR180LookWire.internalMedia(internalMedia).json)
            if let text=VR180LookSerializedWire.parentFilmID(state.currentFilm!.rawValue).json {sendRaw(text)}
            appliedInternal=internalMedia
        }
        // Generated source changes are now presented by this writer too, even
        // when the parent film and output have not changed.
        let planChanged=plan != appliedPlan
        let routeChanged=desired != appliedThreeD || planChanged
        let presentationChanged=forceReapply || routeChanged
        let effectOnlyChange = !routeChanged && state.effects != appliedEffects
        if presentationChanged {
            releaseProjectionLock()
            // Republish stale state without passing through Off: Off resets the
            // tracked pose and causes each independent effect click to jump.
            if routeChanged || (desired.output == .off && !effectOnlyChange) {setVRModeEnabled(false)}
            projectionKey=""
            let kind=plan.luaKind
            Diag.mediaRecord("3D-DECISION path=store_applier film=\(state.currentFilm!.rawValue) source=\(desired.source.format.rawValue) engine=\(engine.rawValue) output=\(desired.output.rawValue) pack=\(plan.pack) userTouched=\(desired.userTouched)")
            if desired.output == .off {if !effectOnlyChange {setVRModeEnabled(false)}} else {
                setSwapEyes(desired.source.swap)
                if engine == .nativeVR180 {
                    let aspect = plan.luaAspect > 0 ? plan.luaAspect : knownEyeAspect(kind:kind,filename:recognitionPath,width:latestWidth,height:latestHeight)
                    publishProjection(kind,aspect:aspect,reason:"nativeVR180")
                    let entering = !vrModeEnabled
                    if entering { setVRModeEnabled(true) }
                    vrModeSetByAutoDetect = true
                    if entering && !flatStereoFile { simulatePoseIfRequested() }
                } else {
                    publishProjection(kind,aspect:plan.luaAspect > 0 ? plan.luaAspect : knownEyeAspect(kind:kind,filename:recognitionPath,width:latestWidth,height:latestHeight),reason:"storeApplier")
                }
                let luaOutput = engine == .twoDVR180 ? "full_sbs" : desired.output.rawValue
                sendRaw(VR180LookWire.setOutput(luaOutput).json)
                setVRModeEnabled(true)
            }
            appliedThreeD=desired
        }
        // Refresh late geometry without route/media/pose reset; projectionKey dedupes.
        if !presentationChanged, desired.output != .off {publishProjection(plan.luaKind,aspect:plan.luaAspect > 0 ? plan.luaAspect : knownEyeAspect(kind:plan.luaKind,filename:recognitionPath,width:latestWidth,height:latestHeight),reason:"sourceGeometry")}
        appliedPlan=plan
        if state.effects != appliedEffects || presentationChanged {
            func n(_ key:ThreeDEffectKey,_ fallback:Double)->Double {if case let .number(v)?=state.effects[key] {return v};return fallback}
            let p=ThreeDAutoRoute.previewParams(mode:desired.output.rawValue,strength:n(.strength,1),screenDepthM:n(.screenDepth,1.5),screenDeg:n(.screenSize,75),surround:(state.effects[.surround] == .text("black") || WadaColors.rgb(state.effects[.surround]) != nil) ? "black":"soft")
            if desired.output != .off {
            sendRaw(VR180LookWire.setPack(pack: plan.pack, gain: p.gain, conv: p.conv, zoom: p.zoom, soft: p.soft).json)
            }
            if case let .bool(v)?=state.effects[.head] {setHeadTrackingEnabled(v,remember:false)}
            if case let .bool(v)?=state.effects[.blink] {_=setBlinkControlEnabled(v,osd:false,remember:false)}
            // Set camera-wire-gestures: while the wireframe holds the hand leg, the store's own value never overwrites it.
            if case let .bool(v)?=state.effects[.hand], !handClaimedByWireframe {setHandGesturesEnabled(v,remember:false)}
            if case let .bool(v)?=state.effects[.crossEye] {setSwapEyes(v != desired.source.swap);sendRaw(VR180LookWire.viewingCross(v).json)}
            if case let .number(v)?=state.effects[.ipd] {publishBaseIPD(v/Self.ndcToMM,persist:false)}
            sendRaw(VR180LookWire.surroundInvert(state.effects[.surroundInvert] == .bool(true)).json)
            // Set chrome-ink-surround (owner 2026-12-04 20:38: "surround ayarları bence 2d oynatmada da çalışmalı"): the colour
            // (Black = 0,0,0, a Wada Sanzo colour = its hex) and Soft go out on every effects pass, 2D (output Off) included;
            // vr180-look applies them to the outside of the picture on every route (3D preview, 2D drawn by vr180-look while
            // head tracking / blink / hand gestures run, and the player background when nothing else draws the 2D film).
            let surroundRGB=WadaColors.rgb(state.effects[.surround]) ?? (r:0,g:0,b:0)
            let surroundSoft=state.effects[.surround] == nil || state.effects[.surround] == .text("soft")
            sendRaw(VR180LookWire.surround(r:surroundRGB.r,g:surroundRGB.g,b:surroundRGB.b,soft:surroundSoft).json)
            softSurroundWanted = surroundSoft && desired.output == .off   // set menus-soft-gaze: Soft in 2D needs the plain shader path
            refreshSoftSurroundSurface("effects")
            if presentationChanged || appliedEffects?[.surround] != state.effects[.surround] || appliedEffects?[.surroundInvert] != state.effects[.surroundInvert] {
                print("[SURROUND] apply value=\(state.effects[.surround].map { "\($0)" } ?? "nil") rgb=\(String(format:"%.3f,%.3f,%.3f",surroundRGB.r,surroundRGB.g,surroundRGB.b)) soft=\(surroundSoft) invert=\(state.effects[.surroundInvert] == .bool(true)) output=\(desired.output.rawValue) head=\(state.effects[.head] == .bool(true)) blink=\(state.effects[.blink] == .bool(true)) hand=\(state.effects[.hand] == .bool(true))")
            }
            appliedEffects=state.effects
        }
        // Actual Off wins over callbacks emitted while reapplying persisted effects.
        // Independent tool changes while already2D remain usable and keep their pose.
        if desired.output == .off && !effectOnlyChange {setVRModeEnabled(false)}
        if internalMedia && desired.output != .off {sendRaw(VR180LookWire.planLockOn.json)}
        let fitEntry=(desired.output == .sbs || desired.output == .halfSBS) && plan.filmSource.format == .flat2D ? "\(recognitionGeneration)|\(recognitionIdentity)|\(desired.output.rawValue)":""
        if !fitEntry.isEmpty && fitEntry != autoFitEntry {resetFilmView(smooth:true)}
        autoFitEntry=fitEntry
        if effects.contains(.resetView) {resetFilmView();recenterHeadTracking()}
        if presentationChanged {Diag.mediaRecord("vrAppliedRoute file=\(URL(fileURLWithPath:recognitionPath).lastPathComponent) generation=\(recognitionGeneration) source=\(plan.filmSource.format.rawValue) output=\(plan.output.rawValue) engine=\(plan.engine.rawValue) probe=\(latestProbeStatus)")}
        publishThreeDAppliedState(plan: plan)
        sendRaw(VR180LookWire.routeComplete(revision: revision).json)
        // Notify once after the complete route; intermediate false->true switches are not committed geometry.
        if presentationChanged || projectionKey != previousProjectionKey {onVRModeApplied?(vrModeEnabled)}
    }
    /// Read-only receipt of the applied 3D route, stamped so a driver can tell this build/process
    /// from a stale capture. This publishes state only; it must never change behavior.
    private func publishThreeDAppliedState(plan: ThreeDPresentationPlan) {
        let explicit=MainActor.assumeIsolated {ThreeDStore.shared.appliedOutput=plan.output;return ThreeDStore.shared.snapshot.current.explicitOutput?.rawValue ?? "none"}
        Diag.mediaRecord("3D-APPLIED phase=submitted file=\(URL(fileURLWithPath:recognitionPath).lastPathComponent) generation=\(recognitionGeneration) revision=\(routeRevision) engine=\(plan.engine.rawValue) output=\(plan.output.rawValue) source=\(SourceFormatChoice.raw(plan.filmSource)) pack=\(plan.pack) explicit=\(explicit)")
        let payload: [String: Any] = [
            "pid": Int(ProcessInfo.processInfo.processIdentifier),
            "revision": routeRevision,
            "build": BuildID.value(),
            "timestamp": Int64((Date().timeIntervalSince1970 * 1000).rounded()),
            "stereoSource": SourceFormatChoice.raw(plan.filmSource),
            "engine": plan.engine.rawValue,
            "output": plan.output.rawValue,
            "vr_mode": vrModeEnabled
        ]
        sendRaw(MPVCommand.make(["set_property", "user-data/gor/3d-applied-state", payload]))
    }
    func knownEyeAspect(kind: String, filename: String, width: Double, height: Double, fullByContract:Bool=false) -> Double {
        guard width > 0, height > 0, width.isFinite, height.isFinite else { return 0 }
        if kind == "flat-2d3d" {let a=width*latestPixelAspect/height;return a.isFinite && a>0 ? a:0}
        let source=SourceFormatChoice.get(recognitionPath).split(separator:":").first.map(String.init) ?? "auto"
        if source=="sbs" {return width*latestPixelAspect/height/2}
        if source=="half_sbs" {return width*latestPixelAspect/height}
        if source=="ou" {return width*latestPixelAspect/height*2}
        if source=="half_ou" {return width*latestPixelAspect/height}
        if kind == "flat-tb" {return width*latestPixelAspect/height*2}
        if kind != "flat-sbs" { return width / height / 2 }
        return SBSGeometry.resolve(width:width,height:height,pixelAspect:latestPixelAspect,filename:filename,stereoProven:kind=="flat-sbs",fullByContract:fullByContract,cropWidth:latestSourceCrop?.0,cropHeight:latestSourceCrop?.1)?.aspect ?? 0
    }
    func publishProjection(_ kind: String, aspect: Double, reason: String) {
        projectionKind = kind
        if #available(macOS 12.0, *) {HeadTracker.shared.nativeMotionResponsive=kind.hasPrefix("vr")}
        flatStereoFile = kind == "flat-sbs" || kind == "flat-tb" || kind == "flat-2d3d"
        flatAutoEyeAspect = flatStereoFile ? aspect : 0
        // Measured eye crop (VRProjectionProbe) drives the source-eye window; full eye when absent or degenerate.
        let c=probeEyeCrop.flatMap { $0.width>0 && $0.height>0 && $0.x>=0 && $0.y>=0 && $0.x+$0.width<=1.0000001 && $0.y+$0.height<=1.0000001 ? $0:nil }
        let x=c?.x ?? 0.0,y=c?.y ?? 0.0,w=c?.width ?? 1.0,h=c?.height ?? 1.0
        let key = "\(kind):\(aspect):\(x):\(y):\(w):\(h)"
        guard projectionKey != key else { return }
        projectionKey = key
        sendRaw(VR180LookWire.sourceEyeCrop(x: x, y: y, w: w, h: h).json)
        Diag.log("sbsEyeCrop x=\(x) y=\(y) w=\(w) h=\(h) eyeAspect=\(aspect) basis=sampledUnionWithGuard")
        if flatStereoFile && aspect == 0 {
            GeomTrace.logChanged("vrAspectUnknown", "{\"k\":\"vrAspectUnknown\",\"reason\":\"halfFullPackingUnspecified\",\"preview\":\"storedHalfFrame\",\"manualOverrideAvailable\":true}")
        }
        sendRaw(VR180LookWire.setProjection(kind: kind, aspect: aspect).json)
        GeomTrace.log("vrProjection", "{\"k\":\"vrProjection\",\"flat\":\(flatStereoFile),\"eyeAspect\":\(aspect),\"reason\":\"\(reason)\"}")
    }
    func autoDetectFromVideoParams(stereoMode: String?, width: Double, height: Double, filename: String, pixelAspect:Double=1,sourceCrop:String?=nil,containerMetadata:[String:String]=[:]) {
        guard width > 0, height > 0 else { return }
        // Prepared render shots belong to the source film's OUTPUT plan, not a new SOURCE decision.
        if ThreeDRecognitionBridge.internalMedia(filename) {return}
        // An unchanged key with no pending route output replays the previous call exactly: the receipt
        // rejects identical evidence, and the probe callback re-enters with changed probe fields.
        let autoKey=AutoDetectKey(stereoMode:stereoMode,width:width,height:height,filename:filename,pixelAspect:pixelAspect,sourceCrop:sourceCrop,containerMetadata:containerMetadata,probeProjection:probeProjection,probeStereoSBS:probeStereoSBS,probeStereoTB:probeStereoTB,probeEyeAspect:probeEyeAspect,probeEyeCrop:probeEyeCrop)
        if pendingRouteOutput == nil, autoKey == lastAutoDetectKey { return }
        lastAutoDetectKey=autoKey
        let pendingChoice=pendingRouteOutput;pendingRouteOutput=nil
        let geometryChanged=latestWidth != width || latestHeight != height || latestPixelAspect != pixelAspect
        // Synchronous pending OUTPUT replay must see this film's geometry.
        latestWidth = width; latestHeight = height; latestStereo = stereoMode;latestPixelAspect=pixelAspect
        if recognitionPath != filename {
            recognitionPath = filename; recognitionGeneration &+= 1
            recognitionIdentity = VRRecognition.fileIdentity(filename)
            MainActor.assumeIsolated {ThreeDStore.shared.bindSource(path:filename,id:ThreeDRecognitionBridge.resolveAtOpen(path:filename))}
            if pendingRouteRevision != nil {MainActor.assumeIsolated {applyThreeDState(ThreeDStore.shared.snapshot,[.reapply])}}
            // Old per-projection caches are historical UI data, never SOURCE evidence.
            manualProjection=nil;manualProjectionIsCurrentSession=false
            projectionKey = ""; recognitionLogKey="";latestProbeStatus="pending"; vrModeSetByAutoDetect = false; detectedStereoKind = nil; singleSwitchActive = false; singleSwitchPending = false
            probeStarted = false; probeFinished = false; probeProjection = nil; openingProjection = nil; probeStereoSBS = false;probeEyeAspect=nil;probeEyeCrop=nil;sourceMeasuredEyeAspect=nil;probeStereoTB=false
        }
        latestContainerMetadata=containerMetadata
        latestSourceCrop=SBSGeometry.parseCrop(sourceCrop)
        if !probeStarted, !filename.isEmpty {
            probeStarted = true
            Diag.mediaRecord("vrProbeStart file=\(URL(fileURLWithPath:filename).lastPathComponent) generation=\(recognitionGeneration)")
            let generation = recognitionGeneration
            VRProjectionProbe.inspect(filename) { [weak self] result in
                guard let self, self.recognitionGeneration == generation, self.recognitionPath == filename else { return }
                self.probeFinished = true
                Diag.mediaRecord("vrProbeResult file=\(URL(fileURLWithPath:filename).lastPathComponent) generation=\(generation) status=\(result.status) projection=\(result.projection ?? "none") sbs=\(result.stereoSBS) tb=\(result.stereoTopBottom)")
                self.latestProbeStatus=result.status
                self.probeProjection = result.projection
                self.probeStereoSBS = result.stereoSBS
                self.probeStereoTB=result.stereoTopBottom
                self.probeEyeAspect=result.eyeAspect
                self.probeEyeCrop=result.eyeCrop
                GeomTrace.log("vrRecognition", "{\"k\":\"vrRecognition\",\"status\":\"\(result.status)\",\"projection\":\"\(result.projection ?? "unknown")\",\"stereoSBS\":\(result.stereoSBS)}")
                self.autoDetectFromVideoParams(stereoMode:self.latestStereo,width:self.latestWidth,height:self.latestHeight,filename:filename,pixelAspect:self.latestPixelAspect,sourceCrop:self.latestSourceCrop.map {"\($0.0)x\($0.1)"},containerMetadata:self.latestContainerMetadata)
            }
        }
        let evidence=VRRecognition.mpvEvidence(stereoMode:stereoMode,metadata:containerMetadata)
        openingProjection = ThreeDProjectionMemory.resolve(current: openingProjection, evidence: evidence.projection, probe: probeProjection)
        let projection = openingProjection
        let vrChoice=VRRecognition.choose(remembered:nil, projection:projection, stereoSBS:evidence.stereoSBS || probeStereoSBS, filename:filename, width:width, height:height, stereoTB:evidence.stereoTB || probeStereoTB);_ = vrChoice.kind
        let metadata=ThreeDRecognitionBridge.source(projection:projection,sbs:evidence.stereoSBS || probeStereoSBS,tb:evidence.stereoTB || probeStereoTB,filename:filename)
        let tags=ThreeDRecognitionBridge.filename(filename)
        let detected=metadata ?? tags ?? ThreeDSource(.flat2D)
        detectedStereoKind=detected.format == .flat2D ? nil:detected.projection
        let input=ThreeDEvidence(metadata:metadata,filenameTag:tags,suggestion:VRRecognition.suggestion(filename:filename,width:width,height:height))
        guard openReceipt.accept(input) else {if geometryChanged {MainActor.assumeIsolated {applyThreeDState(ThreeDStore.shared.snapshot,[.present])}};return}
        // 196w: record the decision only when the receipt accepted a real change.
        // The 200 ms poll flush replays identical inputs (~7/s observed) and the
        // verdict itself is already deduped by accept; per-flush logging was pure
        // main-thread cost. Real route decisions still log here.
        Diag.mediaRecord("vrOpenDecision {\"k\":\"vrOpenDecision\",\"decision\":\"\(vrChoice.kind)\",\"reason\":\"\(vrChoice.reason)\"}")
        Diag.mediaRecord("vrOpenRoute film=\(MainActor.assumeIsolated {ThreeDRecognitionBridge.filmID(path:recognitionPath).rawValue}) file=\(URL(fileURLWithPath:filename).lastPathComponent) generation=\(recognitionGeneration) probe=\(latestProbeStatus) metadata=\(metadata?.format.rawValue ?? "none") tag=\(tags?.format.rawValue ?? "none") detected=\(detected.format.rawValue)")
        MainActor.assumeIsolated {
            let store=ThreeDStore.shared
            store.dispatch(.open(ThreeDRecognitionBridge.filmID(path:recognitionPath),input))
            // A click during the unbound gap belongs to the file now binding,
            // never to the previous film's source format.
            if let output=pendingChoice {pendingRouteOutput=nil;store.dispatch(.setOutput(output))}
        }
    }
    /// GOR_VR_SIM_POSE=1 only (self-test): switch head tracking on without the camera (updateHeadTrackingCamera
    /// then drives the synthetic pose). remember:false keeps the owner's saved preference untouched.
    private func simulatePoseIfRequested() {
        guard ProcessInfo.processInfo.environment["GOR_VR_SIM_POSE"] == "1" else { return }
        setHeadTrackingEnabled(true, remember: false)
    }
    func sendVRLookNudge(deltaX: CGFloat, deltaY: CGFloat, deltaRollDegrees:Double=0) {
        let dyawDeg   = Double(deltaX) * Self.vrYawPitchDegPerPoint
        let dpitchDeg = Double(deltaY) * Self.vrYawPitchDegPerPoint
        let dyawRad   = dyawDeg   * Double.pi / 180.0
        let dpitchRad = dpitchDeg * Double.pi / 180.0
        lookOperations.nudge(yawRad: dyawRad, pitchRad: dpitchRad, rollRad: deltaRollDegrees * Double.pi / 180)
    }
    func sendVRFovNudge(deltaFovDegrees: Double) {
        lookOperations.nudgeFov(deltaFovDegrees)
    }

    // ── Core toggle ─────────────────────────────────────────────────────────

    func setVRModeEnabled(_ enabled: Bool) {
        guard applyingStore else {noteManualEnabled(enabled);return}
        vrModeEnabled = enabled
        ScreenCaptureEngine.shared.vrModeActive = enabled
        sendRaw(VR180LookWire.setEnabled(enabled).json)
        if enabled {
            if Self.vrAutoFullscreen { sendRaw(VR180LookWire.fullscreen(true).json) }
            sendSwapEyes(); sendPersistedBaseIPD()
            // Effects are explicit independent preferences; output changes never start head tracking.
            // Global effects are applied only from ThreeDStore, independent of output.
        } else {
            if Self.vrAutoFullscreen { sendRaw(VR180LookWire.fullscreen(false).json) }
        }
        traceCameraState("vrMode")
        updateCameraTraceHeartbeat()
    }

    /// GOR_TRACE_GEOM=1 only: 1 Hz settled-state samples while VR is on, so the
    /// self-test can observe the capture session over a window instead of relying on
    /// a single transition line.
    private var cameraTraceTimer: DispatchSourceTimer?
    private func updateCameraTraceHeartbeat() {
        guard GeomTrace.on else { return }
        cameraTraceTimer?.cancel(); cameraTraceTimer = nil
        guard vrModeEnabled else { return }
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + 1.0, repeating: 1.0)
        t.setEventHandler { [weak self] in MainThreadDiag.count("wake.vr"); self?.traceCameraState("tick") }
        t.resume()
        cameraTraceTimer = t
    }

    /// Republish the canonical persisted dial when VR starts, including its zero default.
    func sendPersistedBaseIPD() {
        // Always republish the canonical mm, including 0: a re-entry must not keep a stale Lua mode/value.
        publishBaseIPD(currentBaseIPD, persist: false)
    }
    private func sendSwapEyes() {
        sendRaw(VR180LookWire.setSwapEyes(swapEyes).json)
    }

    func setSwapEyes(_ on: Bool) {
        guard applyingStore else {MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.crossEye,.bool(on)))};return}
        swapEyes = on
        sendSwapEyes(); showBlinkOSD(on ? "cross-eye order on" : "cross-eye order off")
    }

    /// Blink log-only measurement (phase 2): needs head-tracking frames; starts nothing by itself.
    var blinkLogEnabled: Bool {
        if #available(macOS 12.0, *) { return HeadTracker.shared.blinkLogEnabled }
        return false
    }
    var onSoftVideoBlink: ((Double) -> Void)?
    private func showBlinkOSD(_ text: String) {
        guard let json = VR180LookSerializedWire.showText(text, durationMs: 3500).json else { return }
        sendRaw(json)
    }
    func sendRaw(_ original: String) { // Route mutations have one owner and one store revision.
        var json=original
        if var object=(try? JSONSerialization.jsonObject(with:Data(json.utf8))) as? [String:Any],
           var command=object["command"] as? [Any],command.count>2,
           let name=command[2] as? String,ThreeDRouteEnvelope.messages.contains(name) {
            guard applyingStore else {Diag.log("3D-REJECTED sender=controller-outside-applier message=\(name) values=\(command) revision=none");return}
            let revision=routeRevision
            if name == "vr180-look-plan-lock" && command.count == 4 {command.append("false")}
            // arch-195c N3: no Swift-side admission gate on the mpv wire.
            // Stamped commands go out exactly as shipped; the restored
            // shipped Lua owns admission and the 3D-REJECTED record.
            command += [String(revision),"store-applier"];object["command"]=command
            if let data=try? JSONSerialization.data(withJSONObject:object),let encoded=String(data:data,encoding:.utf8) {json=encoded}
        }
        MainActor.assumeIsolated { storeCommands.ship(json) }
    }
    var singleSwitchActive = false, singleSwitchPending = false; private(set) var detectedStereoKind: String?        // native detection of the open film (nil = not known to be stereo), read by singleSwitchPlan()
    /// Idempotent blink-control switch: the shift+e / menu toggle and the VR-entry default
    /// both land here. Blink owns a camera consumer (updateCaptureConsumers), so it works
    /// whether or not head tracking is on - the 7634 route started no camera at all unless
    /// head tracking was already running, which is why nothing responded.
    @discardableResult
    func setBlinkControlEnabled(_ on: Bool, osd: Bool = true, remember: Bool = true) -> Bool {
        print("[BLINK] set on=\(on) remember=\(remember) applyingStore=\(applyingStore) preferred=\(blinkControlPreferred) loadedVideo=\(loadedVideoActive) consumerOn=\(HeadTracker.shared.blinkLogEnabled)")   // owner 2026-12-07 16:22: the log had no blink line at all, so a store-driven OFF could not be told from a route fault
        if remember && !applyingStore {MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.blink,.bool(on)))};return on}
        guard #available(macOS 12.0, *) else {
            if osd { showBlinkOSD("blink control needs macOS 12 or later") }
            return false
        }
        blinkControlPreferred = on

        if on == HeadTracker.shared.blinkLogEnabled {
            updateCaptureConsumers()   // state unchanged; the camera may still need reconciling (file loaded, VR re-entry)
            if osd { showBlinkOSD(on ? "blink control on" : "blink control off") }
            return on
        }
        HeadTracker.shared.blinkLogEnabled = on   // turning off snapshots the session atomically inside the setter
        onExplorableSurface?()
        traceCameraState("blinkLog")
        if on {
            // gor.vr.blinkAnalog / gor.vr.blinkRobust: default ON; defaults write ... -bool NO restores the previous behaviour.
            IntentionalEyeClosure.analog = (UserDefaults.standard.object(forKey: "gor.vr.blinkAnalog") as? Bool) ?? true
            EyeGestureCommands.robust = (UserDefaults.standard.object(forKey: "gor.vr.blinkRobust") as? Bool) ?? true
            // gor.vr.blinkCadence / gor.vr.poseHoldLock (197i): default ON; -bool NO restores the shipped behaviour byte-identically.
            EyeGestureCommands.cadenceAdaptive = (UserDefaults.standard.object(forKey: "gor.vr.blinkCadence") as? Bool) ?? true
            HeadTracker.poseHoldLock = (UserDefaults.standard.object(forKey: "gor.vr.poseHoldLock") as? Bool) ?? true
            sendRaw(BlinkCommandRoute.analogIPC(IntentionalEyeClosure.analog))
            HeadTracker.shared.onBlinkIndicator = nil
            // Owner pilot: phonemsg-01M6RD9QYP8KCP2S8T2VTE2T8M double closure -> +60s (superseded by21:08 phonemsg-01M70QYE8XZCR62ETBTXN27PRE);
            // phonemsg-01M6RDAAK0XAV0GJ8ATDF39RPX / 01M6RDAG5R7R9YTQXC864HM8AQ single -> soft VIDEO blink.
            HeadTracker.shared.onEyeClosure = { [weak self] left, right, uncertain in
                self?.sendRaw(BlinkCommandRoute.lidsIPC(left, right, uncertain))
            }
            HeadTracker.shared.onBlinkControl = nil // command dispatch has one mutual-exclusion owner.
            HeadTracker.shared.onEyeCommand = { [weak self] command in
                guard let self, self.loadedVideoActive else { return }
                switch command {
                case let .seek(seconds): self.sendRaw(BlinkCommandRoute.seekIPC(seconds, commandHeld: NSEvent.modifierFlags.contains(.command)))
                case .playPause: if NSEvent.modifierFlags.contains(.control) { self.sendRaw(BlinkCommandRoute.playPauseIPC) }
                }
            }
            longClosureOwner.retire()   // new blink session: never inherit a previous session's pause
            HeadTracker.shared.onLongClosure = { [weak self] action in
                guard let self, self.loadedVideoActive else { return }
                switch action {
                case .closedLong:
                    if self.longClosureOwner.closedLong(playing: self.playbackActive) { self.sendRaw(BlinkCommandRoute.pauseIPC(true)) }
                case .reopened:
                    if self.longClosureOwner.reopened() { self.sendRaw(BlinkCommandRoute.pauseIPC(false)) }
                }
            }
            GeomTrace.beginBlinkLog(session: HeadTracker.shared.blinkSessionID) { [weak self] sid, reason in
                // Diagnostic storage failure: GeomTrace has already set blinkLogStopped for this session,
                // so no further disk writes happen and this callback never fires twice per session. Blink
                // CONTROL does not depend on the measurement log, but SCE's recognizer (logBlinkSample /
                // captureOutput) is gated on blinkLogEnabled - so the session, epoch, callbacks, preference
                // and camera consumer all stay exactly as they are: no stopBlinkLogIfCurrent, no flush, no
                // session close while live. Delivered on main; both reads below are main-serialized with
                // every session transition, so a stale failure from before an OFF->ON has zero effects.
                guard HeadTracker.shared.blinkLogEnabled, HeadTracker.shared.blinkSessionID == sid else { return }
                self?.showBlinkOSD("\(reason) - blink control stays on")
            }
        } else {
            HeadTracker.shared.flushBlinkSummary(osd: nil)
            blinkControlDidStop(osd: nil)
        }
        updateCaptureConsumers()
        if osd { showBlinkOSD(on ? "blink control on" : "blink control off") }
        return on
    }

    /// Single off-path for every stop cause (manual toggle, VR exit, diagnostic storage
    /// failure): clears the live callbacks, zeroes the shader lids through the production
    /// IPC route and releases the blink camera consumer. Safe when already stopped.
    private func blinkControlDidStop(osd: String?) {
        if #available(macOS 12.0, *) {
            HeadTracker.shared.onBlinkIndicator = nil
            HeadTracker.shared.onBlinkDetected = nil
            HeadTracker.shared.onEyeClosure = nil
            HeadTracker.shared.onEyeCommand = nil
            HeadTracker.shared.onLongClosure = nil
            longClosureOwner.retire()   // blink stop (toggle, VR exit, storage failure): ownership ends with the session
            HeadTracker.shared.onBlinkControl = nil
        }
        sendRaw(BlinkCommandRoute.lidsClearedIPC)
        updateCaptureConsumers()
        if let osd { showBlinkOSD(osd) }
    }

    @discardableResult
    func toggleBlinkLog() -> Bool {
        setBlinkControlEnabled(!blinkControlPreferred)
    }

    /// Hand gestures (set hand-gestures, owner 2026-12-04 16:27; Shift+F and the 3d menu row "Hand gestures", 16:31).
    /// Same store path as blink: the key and the menu dispatch .setEffect(.hand), the applier lands here with remember
    /// false. The camera leg is reconciled in updateCaptureConsumers; the gestures act through the player's keyboard paths.
    func setHandGesturesEnabled(_ on: Bool, remember: Bool = true) {
        print("[HAND] set on=\(on) remember=\(remember) applyingStore=\(applyingStore) preferred=\(handGesturesPreferred) loadedVideo=\(loadedVideoActive)")
        if remember && !applyingStore {MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.hand,.bool(on)))};return}
        guard on != handGesturesPreferred else { return }
        handGesturesPreferred = on
        updateCaptureConsumers()
        // Set hand-gestures-log: the store sends its 3D info line after this applier returns and it replaced this text
        // at once (owner 17:30: no text seen); shown 0.4 s later, and only if the choice still stands.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, self.loadedVideoActive, self.handGesturesPreferred == on else { return }
            self.showBlinkOSD(on ? "hand gestures on: loading, wait for ready" : "hand gestures off")
        }
    }

    @discardableResult
    func toggleSwapEyes() -> Bool {
        setSwapEyes(!swapEyes)
        return swapEyes
    }

    @discardableResult
    func toggleHeadTracking() -> Bool {
        setHeadTrackingEnabled(!headTrackingEnabled)
        showBlinkOSD(headTrackingEnabled ? "head tracking on" : "head tracking off")
        return headTrackingEnabled
    }


    /// Explicit choices are remembered; automatic VR stops preserve that preference.
    var onExplorableSurface: (() -> Void)?
    func setHeadTrackingEnabled(_ enabled: Bool, remember: Bool = true) {
        if remember && !applyingStore {MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.head,.bool(enabled)))};return}
        headTrackingPreferred=enabled
        guard enabled != headTrackingEnabled else { return }
        guard #available(macOS 12.0, *) else {
            print("[VR180Controller] Head-tracking needs macOS 12+ (VNDetectFaceRectanglesRequest revision 3).")
            return
        }
        headTrackingEnabled = enabled
        onExplorableSurface?()
        if !enabled { resetOrientation() }
        updateCaptureConsumers()
        traceCameraState("headTracking")
    }

    /// GOR_TRACE_GEOM=1 only: records whether the capture session is requested /
    /// running so the self-test can assert that opening a VR file does not start it.
    func traceCameraState(_ why: String) {
        guard GeomTrace.on else { return }
        var requested = false, running = false, consumers = 0, ambient = false
        if #available(macOS 12.0, *) {
            requested = HeadTracker.shared.isRequested
            running = HeadTracker.shared.isRunning
            (consumers, ambient) = HeadTracker.shared.traceConsumers
        }
        let vrOwned = consumers - (ambient ? 1 : 0)
        GeomTrace.log("vrCamera", "{\"k\":\"vrCamera\",\"why\":\"\(why)\",\"vr\":\(vrModeEnabled),\"head\":\(headTrackingEnabled),\"camActive\":\(headTrackingCameraActive),\"sessionRequested\":\(requested),\"sessionRunning\":\(running),\"consumers\":\(consumers),\"ambient\":\(ambient),\"vrOwned\":\(vrOwned)}")
    }

    /// Reconciles BOTH camera consumers on every state change - no shared early return,
    /// so an unchanged leg never skips the other (7634 returned early on the head edge and
    /// blink had no leg at all). Head-motion keeps its pause policy (playbackActive); the
    /// loadedVideoActive signal keeps paused head motion and blink live.
    private func updateCaptureConsumers() {
        guard #available(macOS 12.0, *) else { return }
        refreshToolsActive()
        let headShould = CaptureConsumerRules.headShouldRun(headTrackingEnabled: headTrackingEnabled, playbackActive: loadedVideoActive)
        if headShould != headTrackingCameraActive {
            headTrackingCameraActive = headShould
            if headShould {
                HeadTracker.shared.beginPoseSession(); HeadTracker.shared.onPoseUpdate = { [weak self] pose in
                    self?.applyHeadPose(pose)
                }
                if ProcessInfo.processInfo.environment["GOR_VR_SIM_POSE"] == "1" {
                    HeadTracker.shared.startSimulatedPose()   // self-test only: synthetic pose, camera never started
                } else {
                    HeadTracker.shared.start(owner: 1)
                    headOwnsRealCameraConsumer = true
                }
            } else {
                HeadTracker.shared.onPoseUpdate = nil;onSubtitleTilt?(0,0);onUITilt?(0)
                HeadTracker.shared.stopSimulatedPose()
                if headOwnsRealCameraConsumer {   // SIM_POSE acquired nothing: never release the blink leg's consumer
                    HeadTracker.shared.stop(owner: 1)
                    headOwnsRealCameraConsumer = false
                }
            }
        }
        let blinkShould = CaptureConsumerRules.blinkShouldRun(blinkOn: HeadTracker.shared.blinkLogEnabled,
                                                              vrEnabled: vrModeEnabled,
                                                              loadedVideoActive: loadedVideoActive,
                                                              cameraAllowed: Self.blinkCameraAllowed)
        if blinkShould != blinkCameraActive {
            blinkCameraActive = blinkShould
            // Blink needs frames only: never touches the onPoseUpdate slot (the head leg's
            // alone); logBlinkSample runs on every delivered camera frame in the engine.
            if blinkShould { HeadTracker.shared.start(owner: 2) } else { HeadTracker.shared.stop(owner: 2) }
        }
        // Hand leg (owner 4, set hand-gestures): frames while hand gestures are on with a file loaded; pause keeps it.
        // Never part of toolsActive: the shader, the crop and the film frame do not change when it starts or stops.
        let handShould = CaptureConsumerRules.handShouldRun(handOn: handGesturesPreferred, loadedVideoActive: loadedVideoActive,
                                                           cameraAllowed: Self.blinkCameraAllowed)
        if handShould != handCameraActive {
            handCameraActive = handShould
            if handShould {
                HeadTracker.shared.onHandGesture = { [weak self] event in
                    guard let self else { return }
                    // Owner 2026-12-07 12:45: on the empty player the gestures that need no media still act (lock, fullscreen, volume);
                    // pause, seek and 3D need a loaded file and are dropped with a log line.
                    if !self.loadedVideoActive {
                        switch event {
                        case .lock, .fullScreen, .dragBegan, .volume, .dragEnded: break
                        default: print("[HAND] main drop event=\(event) reason=no-loaded-video"); return
                        }
                    }
                    // The lock is otherwise invisible while the controls are already shown (set hand-gestures-log).
                    if case let .lock(on) = event { self.showBlinkOSD(on ? "hand control on" : "hand control off") }
                    if self.onHandGesture == nil { print("[HAND] main drop event=\(event) reason=no-player-route") }
                    self.onHandGesture?(event)
                }
                HeadTracker.shared.onHandReady = { [weak self] in
                    print("[HAND] ready shown")
                    self?.showBlinkOSD("hand gestures ready: hold an open palm to start")
                }
                HeadTracker.shared.onHandUnavailable = { [weak self] in
                    print("[HAND] unavailable shown")
                    self?.showBlinkOSD("hand gestures unavailable: the hand pose detector did not run")
                }
                HeadTracker.shared.handControlEnabled = true
                HeadTracker.shared.start(owner: 4)
                print("[HAND] leg start owner=4 consumers=\(HeadTracker.shared.traceConsumers.consumers) running=\(HeadTracker.shared.isRunning)")
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                    guard let self, self.handCameraActive else { return }
                    print("[HAND] leg check after 3s running=\(HeadTracker.shared.isRunning) consumers=\(HeadTracker.shared.traceConsumers.consumers)")
                }
            } else {
                print("[HAND] leg stop owner=4 preferred=\(handGesturesPreferred) loadedVideo=\(loadedVideoActive)")
                HeadTracker.shared.handControlEnabled = false
                HeadTracker.shared.onHandGesture = nil
                HeadTracker.shared.onHandUnavailable = nil
                HeadTracker.shared.onHandReady = nil
                HeadTracker.shared.stop(owner: 4)
            }
        }
    }

    /// Automated tests never open the camera (same posture as headTrackingAutoStartAllowed).
    static var blinkCameraAllowed: Bool {
        ProcessInfo.processInfo.environment["GOR_VR_TEST_NO_CAMERA"] != "1"
    }

    private var recenterPosePublishing=false
    var onSubtitleTilt:((Double,Double)->Void)?
    var onVRModeApplied:((Bool)->Void)?
    var onUITilt:((Double)->Void)?
    private(set) var depthDistanceMM: Double?
    private func applyHeadPose(_ pose: HeadPose) {
        depthDistanceMM = pose.distanceMM
        guard headTrackingEnabled, loadedVideoActive else { return }
        //192d: all tracked pose filtering happens in Swift before this message.
        let direction=MainActor.assumeIsolated {ThreeDStore.shared.snapshot.effects[.headInvert] == .bool(true) ? -1.0:1.0}
        let yaw   = direction * Self.headRotationGain * pose.yaw
        let pitch = direction * Self.headRotationGain * pose.pitch
        let fov:Double
        if projectionKind.hasPrefix("vr") {
            fov=Self.headTrackingRestFovDeg + direction * Self.headFovGain * Self.headLeanNudgeFovDegPerUnit * pose.zOffset
        } else {
            // Display policy, not a camera-validity threshold: a flat film stays
            // at90...125% for head distance; manual zoom-out has its own wider rail.
            // Keep the measured pupil ratio in scale space, with the original sensitivity.
            let measured=1+direction*Self.headFovGain*pose.zOffset
            let scale=measured.isFinite ? min(1.25,max(0.90,measured)):1
            fov=2*atan(tan(Self.headTrackingRestFovDeg*Double.pi/360)/scale)*180/Double.pi
        }
        let roll  = direction * Self.headRotationGain * pose.roll
        let filmRoll=projectionKind.hasPrefix("vr") ? (direction * (pose.nativeRawRoll ?? pose.roll)):roll
        let pairRoll=projectionKind.hasPrefix("vr") ? (direction * (pose.fusionRoll ?? pose.roll)):roll
        let overlayRoll=projectionKind.hasPrefix("vr") ? 0:filmRoll
        onSubtitleTilt?(overlayRoll,projectionKind.hasPrefix("vr") ? 0:pairRoll*(swapEyes ? 1:-1))
        onUITilt?(overlayRoll)
        let headX = direction * Self.headTranslateMetersPerUnit * pose.xOffset
        let headY = direction * Self.headTranslateMetersPerUnit * pose.yOffset
        let headZ = 0.0 //192d D2: fov alone carries distance zoom, never a second multiplying headZ
        // Convergence is the same bounded display-distance request for a flat
        // film. Keeping the raw value here would bypass its viewport envelope.
        let flatDistance=pose.zOffset.isFinite ? min(0.25,max(-0.10,pose.zOffset)):0
        let ipdNudge = Self.headIpdNudgePerUnit * (projectionKind.hasPrefix("vr") ? pose.zOffset:flatDistance)
        // Block 182 2: the distance rule lives in vr180-look.lua; these three args ride on the same message.
        let distArg = pose.distanceMM.map { String(format: "%.2f", $0) } ?? "none"
        let distReason = pose.distanceFallback ?? "ok"
        let mmPerPx = VRDistance.mmPerPx()
        sendRaw(VR180LookWire.setOrientation(yaw: yaw, pitch: pitch, fov: fov, roll: roll, ipdNudge: ipdNudge, headX: headX, headY: headY, headZ: headZ, distArg: distArg, distReason: distReason, mmPerPx: mmPerPx, fusionRoll: direction * (pose.fusionRoll ?? pose.roll), nativeRawRoll: direction * (pose.nativeRawRoll ?? pose.roll), ordered: recenterPosePublishing).json)
    }

    func recenterHeadTracking() {
        guard #available(macOS 12.0, *) else { return }
        resetFilmView()
        recenterPosePublishing=true;defer {recenterPosePublishing=false}
        HeadTracker.shared.recenter()
    }

    /// 180d test surface: the session IPD value for the selftest's
    /// snapshot/restore (the state itself stays private).
    var testCurrentBaseIPD: Double { currentBaseIPD }

    /// Absolute test cleanup through the same controller publication path.
    /// Inert without geometry tracing; restores the saved preference to its snapshot (below).
    /// Taken once when the selftest snapshots the dial: exact presence and value of the canonical key.
    private var testIPDSnapshot: (had: Bool, mm: Double, runtimeMM: Double)?
    func snapshotIPDForTest() { }
    func restoreBaseIPDForTest(_ value:Double) {
        guard GeomTrace.on else {return}
        MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.ipd,.number(value*Self.ndcToMM)))}
    }

    func adjustBaseIPD(by delta: Double) {
        MainActor.assumeIsolated {let store=ThreeDStore.shared;let current:Double;if case let .number(v)?=store.snapshot.effects[.ipd] {current=v} else {current=0};store.dispatch(.setEffect(.ipd,.number(current+delta*Self.ndcToMM)))}
    }
    private func publishBaseIPD(_ value: Double, persist: Bool = true) {
        currentIPDOffsetMM = value * Self.ndcToMM
        if persist && !applyingStore {MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.setEffect(.ipd,.number(currentIPDOffsetMM)))};return}
        sendRaw(VR180LookWire.setIPDmm(currentIPDOffsetMM).json)
        GeomTrace.log("vrIPD", String(format: #"{"k":"vrIPD","v":%.17g,"mm":%.17g}"#, currentBaseIPD, currentIPDOffsetMM))
    }
}

// MARK: - VRStereoControlInput.swift
/// The stereo copy uses the original live controls and their actions, with an input surface in the
/// right eye. Retain the hit target across a drag so seek/volume tracking keeps its native lifecycle.
final class VRStereoControlInput: NSView {
    weak var host: NSView?
    var sources: [NSView] = []
    var fixedEyeBand:CGRect?
    var eyeShift: CGFloat = 0; var eyeShiftY:CGFloat=0; var tiltTranslation=NSPoint.zero
    var eyeClip: CGRect = .zero
    var roll: Double = 0; var tiltCenter: NSPoint = .zero; var tiltScale: CGFloat = 1; var stereo = false
    // Layer transforms do not alter AppKit hit testing. Route BOTH eyes through the inverse.
    private func originalPoint(_ point: NSPoint) -> NSPoint {
        let dx=point.x-tiltCenter.x-tiltTranslation.x-eyeShift*0.5
        let dy=point.y-tiltCenter.y-tiltTranslation.y-eyeShiftY*0.5
        let right=inputEyeOverride ?? (stereo && (fixedEyeBand.map {!$0.contains(point)} ?? (dx*eyeShift+dy*eyeShiftY>0))); var p=point
        if right {p.x -= eyeShift;p.y -= eyeShiftY}
        p.x -= tiltTranslation.x;p.y -= tiltTranslation.y
        let c=CGFloat(cos(-roll)),s=CGFloat(sin(-roll)),inverseScale=1/max(tiltScale,0.000001)
        let x=(p.x-tiltCenter.x)*inverseScale,y=(p.y-tiltCenter.y)*inverseScale
        return NSPoint(x:tiltCenter.x+c*x-s*y,y:tiltCenter.y+s*x+c*y)
    }
    private var inputEyeOverride:Bool?,routedRightEye:Bool?,pressedRightEye:Bool?
    var active = false
    var onInteraction: (() -> Void)?
    private weak var pressed: NSView?
    // AppKit's default responder forwarding can return an unhandled event to
    // this stereo input via a browser scroll view. Never forward it twice.
    private var forwardingEvent = false
    override func acceptsFirstMouse(for event:NSEvent?)->Bool {true}
    private func target(at pointInHost: NSPoint) -> NSView? {
        guard active, let host else { return nil }
        let dx=pointInHost.x-tiltCenter.x-tiltTranslation.x-eyeShift*0.5
        let dy=pointInHost.y-tiltCenter.y-tiltTranslation.y-eyeShiftY*0.5
        let preferred=fixedEyeBand.map {!$0.contains(pointInHost)} ?? (dx*eyeShift+dy*eyeShiftY>0)
        // Safety placement can move a block across the geometric eye bisector.
        // Resolve against actual live controls in both inverse maps, not screen-x.
        defer {inputEyeOverride=nil}
        for right in (stereo ? (fixedEyeBand == nil ? [preferred,!preferred]:[preferred]):[false]) {
            inputEyeOverride=right
            let left=originalPoint(pointInHost)
            for source in sources.reversed() {
                var ancestor: NSView? = source
                var visible = true
                while let v = ancestor, v !== host {
                    visible = visible && !v.isHidden && v.alphaValue > 0.01
                    ancestor = v.superview
                }
                guard visible, let parent = source.superview,
                      source.convert(source.bounds, to: host).contains(left) else { continue }
                if let hit=source.hitTest(parent.convert(left,from:host)) {routedRightEye=right;return hit}
            }
        }
        routedRightEye=nil
        return nil
    }
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let host else { return nil }
        let pt = host.convert(point, from: superview)
        return target(at: pt) != nil ? self : nil
    }
    private func translated(_ event: NSEvent) -> NSEvent? {
        guard let host else { return nil }
        var p = host.convert(event.locationInWindow, from: nil)
        inputEyeOverride=pressedRightEye ?? routedRightEye
        defer {inputEyeOverride=nil}
        p = originalPoint(p)
        p = host.convert(p, to: nil)
        return NSEvent.mouseEvent(with: event.type, location: p, modifierFlags: event.modifierFlags,
            timestamp: event.timestamp, windowNumber: event.windowNumber, context: nil,
            eventNumber: event.eventNumber, clickCount: event.clickCount, pressure: event.pressure)
    }
    override func mouseDown(with event: NSEvent) {
        guard !forwardingEvent else {return}
        forwardingEvent = true
        defer {forwardingEvent = false}
        guard let host, let control=target(at:host.convert(event.locationInWindow,from:nil)) else{return}
        pressedRightEye=routedRightEye
        guard let e=translated(event) else {pressedRightEye=nil;return}
        onInteraction?();pressed=control
        pressed?.mouseDown(with:e)
    }
    override func mouseDragged(with event: NSEvent) {
        guard !forwardingEvent else {return}
        forwardingEvent = true
        defer {forwardingEvent = false}
        onInteraction?()
        guard let e = translated(event) else { return }; pressed?.mouseDragged(with: e)
    }
    override func mouseUp(with event: NSEvent) {
        guard !forwardingEvent else {return}
        forwardingEvent = true
        defer {forwardingEvent = false}
        defer {pressed=nil;pressedRightEye=nil}
        guard let e = translated(event) else { return }; pressed?.mouseUp(with: e)
    }
    override func scrollWheel(with event: NSEvent) {
        guard !forwardingEvent else {return}
        forwardingEvent = true
        defer {forwardingEvent = false}
        guard let host, let win = window,
              let control = target(at: host.convert(event.locationInWindow, from: nil)),
              let cg = event.cgEvent?.copy() else { return }
        // Copy the real wheel event to preserve phase, precise deltas and momentum, changing location only.
        inputEyeOverride=routedRightEye;defer {inputEyeOverride=nil}
        let local = originalPoint(host.convert(event.locationInWindow, from: nil))
        let screen = win.convertPoint(toScreen: host.convert(local, to: nil))
        let screenTop = NSScreen.screens.first?.frame.maxY ?? 0
        cg.location = CGPoint(x: screen.x, y: screenTop - screen.y)
        guard let mapped = NSEvent(cgEvent: cg) else { return }
        onInteraction?()
        control.scrollWheel(with: mapped)
    }
}

// MARK: - VRDistanceModel.swift

// Contract (enforced in acceptDistance and evaluate below):
// - Pure value type, Foundation only: no camera, no display, no IPC.
// - A positive distance is used only as a clamp: the vergence demand is capped at the
//   value at 500 mm, and at closer distances the separation is reduced. Without an
//   accepted positive distance (none, or hold expired) no distance term applies.
// - mmPerPx unset or 0 selects the MacBook constant (25.4/227). The sampled mmPerPx
//   arrives as an input slot; this type never probes a display.
// - No face: the last distance is held for 2 s, then the constant-mm path applies.
// - There is no calibration entry point.
public struct VRLookDistanceModel {

    // MARK: - Contract constants (Lua lines 339-346, 117-129, 167-168)

    /// Lua l.339: owner block 182 default IPD.
    public static let defaultIpdMM = 63.0
    /// Lua l.340: the cap is today's value at this distance.
    public static let referenceDistanceMM = 500.0
    /// Lua l.341: no face -> hold the last d this long.
    public static let distanceHoldS = 2.0
    /// Lua l.386-387: age <= 0.5 s reads "ok", then "hold-last-d".
    public static let holdOkBoundaryS = 0.5
    /// Lua l.345-346: today's base_ipd default is 0.0 (NDC, session-only),
    /// so its mm value is 0 mm; the dial is now the ipd offset in mm.
    public static let todayBaseIpdMM = 0.0
    /// Lua l.349: MacBook Air M1 13.3in panel, 2560 px at 227 ppi.
    public static let macbookMMPerPx = 25.4 / 227.0
    /// Lua l.350: the shader's clamp(combined_horizontal_shift, -0.8, 0.8).
    public static let shaderShiftLimit = 0.8
    /// Lua l.117: zoom/parallax reference fov.
    public static let zoomReferenceFovDeg = 90.0

    // MARK: - Input custody (Lua l.351: dist_in_d/reason/at/mmpx)

    /// Last accepted positive distance sample in mm (nil = no valid d).
    public private(set) var distInD: Double? = nil
    /// Why there is no valid d; verbatim Lua reasons.
    public private(set) var distInReason = "no-input"
    /// Timestamp (same clock as evaluate's `now`) of the last d sample.
    public private(set) var distInAt: Double? = nil
    /// Last received display mm/px; 0 means CGDisplayScreenSize
    /// unavailable -> the MacBook constant (Lua l.1057).
    public private(set) var distInMmPerPx: Double? = nil

    public init() {}

    /// Mirror of the set-orientation distance slots (Lua l.1053-1057):
    /// a positive d refreshes the sample and its timestamp and marks the
    /// reason "ok"; a non-ok reason without d clears the sample and keeps
    /// the reason; omitted slots stay untouched. mmPerPx is stored as
    /// received; 0/unset selects the MacBook constant at evaluation.
    public mutating func acceptDistance(dMM: Double?, reason: String?, mmPerPx: Double?, now: Double) {
        if let d = dMM, d > 0 {
            distInD = d
            distInAt = now
            distInReason = "ok"
        } else if let r = reason, !r.isEmpty, r != "ok" {
            distInD = nil
            distInReason = r
        }
        if let m = mmPerPx {
            distInMmPerPx = m
        }
    }

    // MARK: - Evaluation (Lua vr_update_distance l.364-405)

    public struct Outcome {
        /// vr_ipd_applied_base: nil while no dial value is applied
        /// (Lua l.365 resets before every evaluation).
        public var appliedBase: Double? = nil
        public var dMM: Double? = nil
        public var sTodayMM = 0.0
        public var sCapMM: Double? = nil
        public var sTotalMM = 0.0
        public var sRequestedMM = 0.0
        public var offsetMM = 0.0
        public var ipdEffMM = 0.0
        public var capped = false
        public var infeasible = false
        public var capMet = true
        public var reason = "no-input"
        public var mmPerPx = VRLookDistanceModel.macbookMMPerPx
        /// "CGDisplayScreenSize" or "macbook-227ppi" (verbatim labels).
        public var mmPerPxSource = "macbook-227ppi"
        public var eyeWidthMM = 0.0
        /// The Lua-identical geom trace line (l.399-404 formats), or the
        /// no-osd-size early form (l.368-371).
        public var trace = #"{"k":"vrDistance","reason":"no-osd-size","applied":false}"#
    }

    /// - Parameters:
    ///   - osdWidth: output width in px (mpv osd-width; <= 0 -> no-osd-size).
    ///   - vrFov, manualFov: current fov terms in degrees, summed and
    ///     clamped to [fovMinDeg, fovMaxDeg] exactly like the Lua.
    ///   - ipdNudge: today's head-nudge term (NDC fraction), per frame.
    ///   - ipdOffsetMM: the canonical dial; nil -> no applied base change
    ///     (vr_apply_ipd_mm returns early, Lua l.357-358).
    ///   - parallaxEnabled / disparity / strength: the parallax excess
    ///     terms (VR_PARALLAX_CORRECTION_*; tune overrides already resolved
    ///     by the caller, like vr_tune.* ?? defaults).
    ///   - now: same clock the samples were stamped with.
    public func evaluate(osdWidth: Double,
                         vrFov: Double, manualFov: Double,
                         fovMinDeg: Double, fovMaxDeg: Double,
                         ipdNudge: Double,
                         ipdOffsetMM: Double?,
                         parallaxEnabled: Bool,
                         parallaxDisparity: Double,
                         parallaxStrength: Double,
                         now: Double) -> Outcome {
        var o = Outcome()
        guard osdWidth > 0 else {
            o.reason = "no-osd-size"
            return o
        } // l.367-371 early trace form

        let haveMmpx = (distInMmPerPx ?? 0) > 0
        let mmpx = haveMmpx ? distInMmPerPx! : VRLookDistanceModel.macbookMMPerPx
        let eyeWMM = (osdWidth / 2.0) * mmpx
        let halfW = eyeWMM / 2.0

        var excess = 0.0
        if parallaxEnabled {
            // l.378: tan(rad(90)*0.5) / tan(rad(clamp(fov))*0.5)
            let mag = tan(VRLookDistanceModel.zoomReferenceFovDeg * .pi / 180.0 * 0.5)
                    / tan(Self.clamp(vrFov + manualFov, fovMinDeg, fovMaxDeg) * .pi / 180.0 * 0.5)
            excess = parallaxDisparity * (mag - 1.0) * parallaxStrength
        }

        let todayNorm = excess + ipdNudge + 0.0 // l.381: 0.0 = today's base_ipd default
        // vr_apply_ipd_mm (l.356-361): base_ipd = offset / halfW, so
        // offset_mm = base_ipd * half_w = the dial value, kept in the
        // Lua's two-step form for reviewability.
        let baseIpd = (ipdOffsetMM ?? 0) / halfW
        let offsetMM = baseIpd * halfW
        let sToday = todayNorm * halfW + VRLookDistanceModel.todayBaseIpdMM + offsetMM
        let ipdEff = VRLookDistanceModel.defaultIpdMM + offsetMM

        var d: Double? = nil
        var reason = distInReason
        if let sample = distInD, let at = distInAt {
            let age = now - at
            if age <= VRLookDistanceModel.distanceHoldS {
                d = sample
                reason = age <= VRLookDistanceModel.holdOkBoundaryS ? "ok" : "hold-last-d"
            } else {
                reason = "no-face-hold-expired"
            }
        }

        var sRequested = sToday
        var capped = false
        var sCap: Double? = nil
        if let d = d {
            let cap = (d / VRLookDistanceModel.referenceDistanceMM) * (ipdEff + sToday) - ipdEff
            sCap = cap
            if cap < sToday { sRequested = cap; capped = true }
        }

        var shift = sRequested / halfW
        let infeasible = abs(shift) > VRLookDistanceModel.shaderShiftLimit
        if infeasible {
            shift = Self.clamp(shift, -VRLookDistanceModel.shaderShiftLimit, VRLookDistanceModel.shaderShiftLimit)
        }
        let sTotal = shift * halfW // actual separation after the renderer limit
        let capMet: Bool
        if let d = d {
            capMet = ipdEff + sTotal <= (d / VRLookDistanceModel.referenceDistanceMM) * (ipdEff + sToday) + 1e-9
        } else {
            capMet = true
        }
        // l.398: shader total = clamp(excess + base + nudge): choose base
        // so the total is exactly `shift`.
        let applied = shift - excess - ipdNudge

        o.appliedBase = ipdOffsetMM == nil ? nil : applied
        o.dMM = d
        o.sTodayMM = sToday
        o.sCapMM = sCap
        o.sTotalMM = sTotal
        o.sRequestedMM = sRequested
        o.offsetMM = offsetMM
        o.ipdEffMM = ipdEff
        o.capped = capped
        o.infeasible = infeasible
        o.capMet = capMet
        o.reason = reason
        o.mmPerPx = mmpx
        o.mmPerPxSource = haveMmpx ? "CGDisplayScreenSize" : "macbook-227ppi"
        o.eyeWidthMM = eyeWMM
        o.trace = String(format:
            #"{"k":"vrDistance","d_mm":%@,"s_today_mm":%.4f,"s_cap_mm":%@,"s_total_mm":%.4f,"s_requested_mm":%.4f,"offset_mm":%.4f,"ipd_eff_mm":%.4f,"capped":%@,"infeasible":%@,"cap_met":%@,"reason":"%@","mm_per_px":%.6f,"mm_per_px_src":"%@","eye_w_mm":%.3f}"#,
            d.map { String(format: "%.2f", $0) } ?? "null",
            sToday,
            sCap.map { String(format: "%.4f", $0) } ?? "null",
            sTotal, sRequested, offsetMM, ipdEff,
            capped ? "true" : "false",
            infeasible ? "true" : "false",
            capMet ? "true" : "false",
            reason, mmpx, o.mmPerPxSource, eyeWMM)
        return o
    }

    /// Lua l.167 clamp.
    private static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        return max(lo, min(hi, v))
    }
}

// MARK: - LookToolsRoute.swift

// Backend routes for the vr180-look script that the controller used to spell out inline. Pure text and decisions, no player socket here:
// the caller hands the returned string to VR180Controller.sendRaw, the one existing line that owns the socket call, so a new look message
// never adds an edge to the player-connection baseline. Mirrors Tests/LookToolsRoute/look_tools_route_test.py (Linux model plus text pins).
// UNCOMPILED on a Mac.

/// Per-file source interpretation. Path key stays stable while a magnet file grows.
/// Compatibility reads while existing renderer code moves to typed state. No defaults writer remains here.
enum SourceFormatChoice {
    static func filmID(_ path:String)->FilmID {MainActor.assumeIsolated {ThreeDStore.shared.id(for:path) ?? ThreeDRecognitionBridge.filmID(path:path)}}
    static func get(_ path:String,_ d:UserDefaults = .standard)->String {
        MainActor.assumeIsolated { let store=ThreeDStore.shared;let film=store.snapshot.films[filmID(path).rawValue] ?? FilmThreeD();return raw(film.source.format == .auto && filmID(path)==store.snapshot.currentFilm ? store.snapshot.detectedSource:film.source) }
    }
    static func output(_ path:String,_ d:UserDefaults = .standard)->String {
        MainActor.assumeIsolated {ThreeDStore.shared.output(for:filmID(path)).rawValue}
    }
    static func off(_ path:String)->Bool {output(path)=="off"}
    static func lastOutput(_ path:String,_ d:UserDefaults = .standard)->String {
        MainActor.assumeIsolated {ThreeDStore.shared.snapshot.films[filmID(path).rawValue]?.lastOutput.rawValue ?? "full_sbs"}
    }
    static func raw(_ source:ThreeDSource)->String {
        let value:[ThreeDSource.Format:String]=[.auto:"auto",.flat2D:"flat",.sbsFull:"sbs",.sbsHalf:"half_sbs",.tbFull:"ou",.tbHalf:"half_ou",.vr180SBS:"vr180",.vr180TB:"vr180_tb",.vr360Mono:"vr360_mono",.vr360TB:"vr360_tb"]
        return (value[source.format] ?? "flat")+(source.swap ? ":swap":"")
    }
    static func source(_ value:String)->ThreeDSource {
        let base=value.split(separator:":").first.map(String.init) ?? value
        let values:[String:ThreeDSource.Format]=["auto":.auto,"flat":.flat2D,"sbs":.sbsFull,"half_sbs":.sbsHalf,"ou":.tbFull,"half_ou":.tbHalf,"vr180":.vr180SBS,"vr180_tb":.vr180TB,"vr360_mono":.vr360Mono,"vr360_tb":.vr360TB]
        return ThreeDSource(values[base] ?? .flat2D,swap:value.hasSuffix(":swap"))
    }
    static func kind(_ value:String)->String? {
        let s=source(value)
        if s.format == .auto {return nil}
        return s.format == .flat2D ? "mono":s.projection
    }
}

/// Messages for the look script's tools overlay and the orientation reset.
enum LookToolsRoute {
    /// The look script shows its tools overlay only while the head-tracking or blink log tools are in use with a film loaded. It must run with VR and 3D
    /// off: this message touches no aspect, no keepaspect and no stereo setting.
    static func toolsActive(headTracking: Bool, blinkLog: Bool, loadedVideo: Bool) -> Bool {
        (headTracking || blinkLog) && loadedVideo
    }

    /// {"command":["script-message-to","vr180_look","vr180-look-tools-active","true"|"false"]}
    static func toolsActiveJSON(_ active: Bool) -> String {
        VR180LookWire.toolsActive(active).json
    }

    /// Use the controller's current projection route, never a delayed player receipt.
    /// Manual offsets are independent of the continuous pose slot.
    static func motionJSON(kind:String,x:Int=0,y:Int=0,z:Int=0,projection:Bool)->String {
        if projection {return "{\"command\":[\"script-message-to\",\"vr180_look\",\"vr180-look-motion\",\"\(kind)\",\"\(x)\",\"\(y)\",\"\(z)\"]}"}
        if kind=="hold" {return "{\"command\":[\"script-message-to\",\"gor_fit\",\"hold\",\"\(x)\",\"\(y)\",\"\(z)\"]}"}
        return "{\"command\":[\"script-message-to\",\"gor_fit\",\"zoom\",\"\(z)\"]}"
    }

    static func fullFitJSON(smooth:Bool=false) -> String { VR180LookWire.fullFit(smooth: smooth).json }
    /// Orientation args: yaw, pitch, fov, roll, ipd nudge, head x, y, z. Neutral pose at the default 135 degree field of view.
    static let neutralOrientationArgs = ["0", "0", "135", "0", "0", "0", "0", "0"]

    /// Sent when head tracking is switched off, so the picture returns to the neutral pose at once.
    static func resetOrientationJSON() -> String {
        VR180LookWire.resetOrientation.json
    }
}

/// The single 3D switch: which internal output the switch picks for the film that is open, from the native detection
/// (VRRecognition.choose kind: "vr180", "flat-sbs", "flat-tb", "flat-2d3d", "mono"/nil).
/// A native stereo file plays as it is, never through the 2D to 3D depth conversion; a plain 2D film is converted.
enum SingleSwitchRoute {
    enum Plan: Equatable {
        case nativeVR180       // 180 degree equirect pair: vr180 projection, no conversion
        case nativeSBS         // flat side by side (half or full): flat-sbs projection, no conversion
        case nativeTB          // flat top and bottom: flat-tb projection, no conversion
        case convert2D         // ordinary 2D film: flat-2d3d with the depth prepare
    }

    static func plan(detected kind: String?) -> Plan {
        switch kind {
        case "vr180": return .nativeVR180
        case "flat-sbs": return .nativeSBS
        case "flat-tb": return .nativeTB
        default: return .convert2D          // nil, "mono", "flat-2d3d" and anything unknown: the film is not known to be stereo
        }
    }

    /// The projection kind VR180Controller.selectProjection takes for this plan.
    static func projection(for plan: Plan) -> String {
        switch plan {
        case .nativeVR180: return "vr180"
        case .nativeSBS: return "flat-sbs"
        case .nativeTB: return "flat-tb"
        case .convert2D: return "flat-2d3d"
        }
    }

    /// true only when the film needs the depth prepare.
    static func convertsDepth(_ plan: Plan) -> Bool { plan == .convert2D }

    /// One line the OSD or the log can show for the choice.
    static func note(_ plan: Plan) -> String {
        switch plan {
        case .nativeVR180: return "3D: VR180 video, playing it as is"
        case .nativeSBS: return "3D: side by side video, playing it as is"
        case .nativeTB: return "3D: top and bottom video, playing it as is"
        case .convert2D: return "3D: 2D film, converting to 3D"
        }
    }
}

/// Controller entry points for the routes above. They live here, outside PPController_Features, and reach the player only through VR180Controller.sendRaw.
extension VR180Controller {
    func resetTestVRProperty() {sendRaw(VR180LookWire.testVRModeReset.json)}
    /// Tools overlay on or off for the current state. Call after head tracking, the blink log, or the loaded film changes. Works with VR and 3D off.
    func refreshToolsActive() {
        // Set menus-soft-gaze: Soft surround with an outside on screen uses the same plain 2D shader path (VR180Controller.softSurroundSurface).
        sendRaw(LookToolsRoute.toolsActiveJSON(LookToolsRoute.toolsActive(headTracking: headTrackingEnabled || softSurroundSurface, blinkLog: blinkLogEnabled, loadedVideo: loadedVideoActive)))
    }

    /// Head tracking was switched off: neutral orientation at once.
    func releaseProjectionLock() {sendRaw(VR180LookWire.planLockOff.json)}
    func resetFilmView(smooth:Bool=false) { onSubtitleTilt?(0,0);onUITilt?(0);sendRaw(LookToolsRoute.fullFitJSON(smooth:smooth)) }
    func resetOrientation() { onSubtitleTilt?(0,0);onUITilt?(0);sendRaw(LookToolsRoute.resetOrientationJSON()) }

    /// Single 3D switch: what the open film is (native detection) and so which internal output to pick for it.
    func singleSwitchPlan() -> SingleSwitchRoute.Plan { SingleSwitchRoute.plan(detected: SourceFormatChoice.kind(SourceFormatChoice.get(recognitionPath)) ?? detectedStereoKind) }

    /// Legacy entry points route to the reducer. They never guess output or persist a projection.
    @discardableResult func applySingleSwitch() -> (plan: SingleSwitchRoute.Plan, final: Bool) {
        MainActor.assumeIsolated {ThreeDStore.shared.dispatch(.toggle3D)}
        return (singleSwitchPlan(),true)
    }

}

// MARK: - StereoLookNativeCommands.swift

enum StereoLookNativeCommand: Equatable {
    /// vr180-look-set-enabled "true"|"false" (Lua register_route l.998;
    /// dispatched by VR180Controller l.478).
    case setEnabled(Bool)
    /// vr180-look-set-projection <kind> <aspect> (Lua l.895; wire has
    /// exactly kind+aspect, VR180Controller l.390).
    case setProjection(kind: String, aspect: Double)
    /// vr180-look-set-pack <pack> <gain> <conv> <zoom> <soft> (Lua
    /// l.886; dispatched VR180Controller l.324).
    case setPack(pack: Int, gain: Double, conv: Double, zoom: Double, soft: Double)
    /// vr180-look-set-orientation, 13 optional numeric slots + distance
    /// reason (Lua l.1036: nil slot = leave unchanged;
    /// resetOrientationJSON sends only the first 8).
    case setOrientation(yaw: Double?, pitch: Double?, fov: Double?, roll: Double?,
                        ipdNudge: Double?, headX: Double?, headY: Double?, headZ: Double?,
                        distanceMM: Double?, distanceReason: String?, mmPerPx: Double?,
                        fusionRoll: Double?, nativeRawRoll: Double?)
    /// vr180-look-viewing-cross: "1"/"true" = swap, else 0 (Lua l.1089;
    /// dispatched VR180Controller l.328).
    case viewingCross(Bool)
    /// vr180-look-tools-active: val == "true" (Lua l.962; dispatched by
    /// VR180Controller.refreshToolsActive via LookToolsRoute).
    case toolsActive(Bool)
    /// vr180-look-set-tune <name> <value> (Lua l.767). Only the two
    /// lanes the qualified native StereoLookTune carries are accepted;
    /// every other vr_tune key has no native input lane. NO current
    /// producer (grep-verified 6:15).
    case setTuneParallaxStrength(Double)
    case setTuneParallaxDisparity(Double)
    /// vr180-look-set-swap-eyes: "1"/"true" = 1.0 (Lua l.1096;
    /// dispatched VR180Controller l.512).
    case setSwapEyes(Bool)
    /// vr180-look-set-ipd-mm <mm>: the session-scale IPD offset dial in
    /// anatomical mm on the 63 mm default (block182 md.2; Lua route
    /// l.1070-1075). Dispatched by VR180Controller.publishBaseIPD
    /// (l.793-796) on entry and on every store change (l.329). The
    /// native input owner converts mm->NDC (Lua vr_apply_ipd_mm
    /// l.356-362) with the full combined clamp (l.376-405).
    case setIpdMM(Double)
    /// vr180-look-nudge <dyaw> <dpitch> <dfov> <droll> (Lua l.1103;
    /// dispatched VR180Controller l.466/469, always all four slots).
    case nudge(dyaw: Double, dpitch: Double, dfov: Double, droll: Double)
    /// vr180-look-full-fit / vr180-look-smooth-fit (Lua l.1146/1150):
    /// input semantic = accumulated manual offsets return to zero; the
    /// 0.3s smooth animation is presentation, not input state.
    case fullFit
    case smoothFit
}

enum StereoLookNativeCommandRefusal: Error, Equatable, CustomStringConvertible {
    case missingMessage
    case badArity(String)
    case badNumber(String)
    case unknownProjectionKind(String)
    case noNativeTuneLane(String)
    /// Feature retired in source: permanent refusal with the citation.
    case retired(String)
    /// Known-or-unknown wire message with no native acceptance yet:
    /// backlog, loud refusal (host fails like any unsupported command).
    case unsupported(String)

    var description: String {
        switch self {
        case .missingMessage: return "missing message name"
        case .badArity(let m): return "bad arity for \(m)"
        case .badNumber(let m): return "bad number in \(m)"
        case .unknownProjectionKind(let k): return "unknown projection kind \(k)"
        case .noNativeTuneLane(let n): return "no native tune lane for \(n)"
        case .retired(let why): return "retired: \(why)"
        case .unsupported(let m): return "unsupported vr180_look message \(m)"
        }
    }
}

// Pure value type: no state and no player socket. Number slots are strict: a present but
// invalid or non-finite number refuses the whole command; a missing or empty optional
// slot is nil (nudge slots default to 0). vr180-look-calibration is always refused
// (the .retired case).
enum StereoLookNativeCommands {
    /// Known projection kinds (mirror's Lua set-projection map l.899).
    static let projectionKinds: Set<String> =
        ["flat-2d3d", "flat-sbs", "flat-tb", "vr180", "vr180-tb", "vr360-mono", "vr360-tb"]

    /// Parse the vr180_look message tail: parts[0] is the message name,
    /// the rest its arguments (strings on the wire, NSNumber tolerated).
    static func parse(_ parts: [Any]) -> Result<StereoLookNativeCommand, StereoLookNativeCommandRefusal> {
        func string(_ i: Int) -> String? {
            guard parts.indices.contains(i) else { return nil }
            if let s = parts[i] as? String { return s }
            if let n = parts[i] as? NSNumber { return n.stringValue }
            return nil
        }
        /// STRICT finite Double for a REQUIRED slot.
        func finite(_ i: Int, _ message: String) -> Result<Double, StereoLookNativeCommandRefusal> {
            guard let s = string(i), !s.isEmpty else { return .failure(.badArity(message)) }
            guard let v = Double(s), v.isFinite else { return .failure(.badNumber(message)) }
            return .success(v)
        }
        /// set-orientation optional slot: MISSING or EMPTY = nil (leave
        /// unchanged, Lua l.1036). PRESENT-but-invalid or non-finite is
        /// a poisoning attempt and refuses the whole command.
        func optionalNum(_ i: Int, _ message: String) -> Result<Double?, StereoLookNativeCommandRefusal> {
            guard let s = string(i), !s.isEmpty else { return .success(nil) }
            guard let v = Double(s), v.isFinite else { return .failure(.badNumber(message)) }
            return .success(v)
        }
        /// nudge slot (Lua l.1103-1108): missing/empty = 0.0;
        /// present-but-invalid or non-finite refuses (Ops correction 4:
        /// invalid -> 0.0 was wrong).
        func deltaNum(_ i: Int, _ message: String) -> Result<Double, StereoLookNativeCommandRefusal> {
            guard let s = string(i), !s.isEmpty else { return .success(0.0) }
            guard let v = Double(s), v.isFinite else { return .failure(.badNumber(message)) }
            return .success(v)
        }
        func bool01(_ i: Int) -> Bool {
            let s = string(i) ?? ""
            return s == "1" || s == "true"
        }
        guard let name = string(0), !name.isEmpty else { return .failure(.missingMessage) }
        switch name {
        case "vr180-look-set-enabled":
            guard let s = string(1) else { return .failure(.badArity(name)) }
            guard s == "true" || s == "false" else { return .failure(.badNumber(name)) }
            return .success(.setEnabled(s == "true"))
        case "vr180-look-set-projection":
            guard let kind = string(1) else { return .failure(.badArity(name)) }
            guard projectionKinds.contains(kind) else { return .failure(.unknownProjectionKind(kind)) }
            switch finite(2, name) {
            case .failure(let r): return .failure(r)
            case .success(let aspect):
                guard aspect > 0 else { return .failure(.badNumber(name)) }
                return .success(.setProjection(kind: kind, aspect: aspect))
            }
        case "vr180-look-set-pack":
            guard let packS = string(1), let pack = Int(packS), (0...3).contains(pack) else {
                return .failure(.badNumber(name))
            }
            var values = [Double]()
            for i in 2...5 {
                switch finite(i, name) {
                case .failure(let r): return .failure(r)
                case .success(let v): values.append(v)
                }
            }
            return .success(.setPack(pack: pack, gain: values[0], conv: values[1], zoom: values[2], soft: values[3]))
        case "vr180-look-set-orientation":
            var slots = [Double?]()
            for i in [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13] {
                switch optionalNum(i, name) {
                case .failure(let r): return .failure(r)
                case .success(let v): slots.append(v)
                }
            }
            return .success(.setOrientation(
                yaw: slots[0], pitch: slots[1], fov: slots[2], roll: slots[3],
                ipdNudge: slots[4], headX: slots[5], headY: slots[6], headZ: slots[7],
                distanceMM: slots[8], distanceReason: string(10), mmPerPx: slots[9],
                fusionRoll: slots[10], nativeRawRoll: slots[11]))
        case "vr180-look-viewing-cross":
            return .success(.viewingCross(bool01(1)))
        case "vr180-look-tools-active":
            return .success(.toolsActive(string(1) == "true"))
        case "vr180-look-calibration":
            // Ops correction 3: PERMANENT refusal. The shader
            // calibration mark is retired (ThreeD/Control.swift l.2259);
            // the live calibration UI is the AppKit crosshair
            // (ThreeDCornerTuneView), a separate surface that is never
            // bool-mapped onto this lane.
            return .failure(.retired("vr180-look-calibration: shader calibration retired at ThreeD/Control.swift l.2259"))
        case "vr180-look-set-tune":
            guard let tuneName = string(1) else { return .failure(.badArity(name)) }
            switch finite(2, name) {
            case .failure(let r): return .failure(r)
            case .success(let v):
                switch tuneName {
                case "vr_parallax_strength": return .success(.setTuneParallaxStrength(v))
                case "vr_parallax_disparity": return .success(.setTuneParallaxDisparity(v))
                default: return .failure(.noNativeTuneLane(tuneName))
                }
            }
        case "vr180-look-set-swap-eyes":
            return .success(.setSwapEyes(bool01(1)))
        case "vr180-look-set-ipd-mm":
            // v3: accepted, STRICT finite (Lua l.1071-1073 silently
            // tonumber-drops invalid; Ops correction 4 keeps invalid a
            // loud refusal). The owner re-validates on accept.
            switch finite(1, name) {
            case .failure(let r): return .failure(r)
            case .success(let mm): return .success(.setIpdMM(mm))
            }
        case "vr180-look-nudge":
            var deltas = [Double]()
            for i in 1...4 {
                switch deltaNum(i, name) {
                case .failure(let r): return .failure(r)
                case .success(let v): deltas.append(v)
                }
            }
            return .success(.nudge(dyaw: deltas[0], dpitch: deltas[1], dfov: deltas[2], droll: deltas[3]))
        case "vr180-look-full-fit":
            return .success(.fullFit)
        case "vr180-look-smooth-fit":
            return .success(.smoothFit)
        default:
            // plan-lock, set-output, surround-invert, set-lids,
            // set-blink-analog, menu-crop, bar-crop, source-eye-crop,
            // motion, set-ipd, store-revision, route-complete,
            // republish-film-frame, and anything unknown: backlog,
            // loud refusal (status quo on the native host today).
            return .failure(.unsupported(name))
        }
    }
}

// MARK: - StereoLookNativeInputOwner.swift

// 199dn item 5B: this station file imports NO gorav module. Everything it used to
// borrow from GorAVPlaybackCore is an app-owned value below; the Engine host
// (GorAVPlayerHost) converts to and from the package types through the
// package-public StereoLookNativeBridge, so the SPI import lives in no gor file.

/// App-owned pull sample: the presenter's physical viewport/display context,
/// copied field-for-field from the package's StereoLookPullContext by the host.
struct StereoLookPullSample: Equatable {
    var widthPx: Int
    var heightPx: Int
    var displayID: UInt32
    var mmPerPx: Double?
}

enum StereoLookNativeSourceFormat: String, Equatable { case vr180SBS, vr180TB }

/// App-owned restricted-projection capability. The host turns it into the
/// package capability through the bridge; admissionID stays stable across pulls
/// (package equality, and so the stage's .unchanged dedupe, compares it).
struct StereoLookRestrictedAdmission: Equatable {
    let admissionID: UUID
    let session: UUID
    let source: String
    let sourceGeneration: UInt64
    let acceptanceEpoch: UInt64
    let acceptedStoreRevision: UInt64
    let sourceFormat: StereoLookNativeSourceFormat
    let sourceID: String
    let sourceInventorySession: UInt64
    let sourceInventoryRevision: UInt64
    let sourcePresentationEpoch: UInt64
    let selectedVideoIndex: Int
    let uncroppedWidth: Int
    let uncroppedHeight: Int

    func matches(session: UUID, source: String, sourceGeneration: UInt64?, acceptanceEpoch: UInt64) -> Bool {
        self.session == session && self.source == source &&
        self.sourceGeneration == sourceGeneration && self.acceptanceEpoch == acceptanceEpoch &&
        selectedVideoIndex >= 0 && uncroppedWidth > 0 && uncroppedHeight > 0
    }

    /// Only an already accepted capability can follow a safe manual command.
    func advancing(to epoch: UInt64) -> StereoLookRestrictedAdmission? {
        guard epoch > acceptanceEpoch else { return nil }
        return StereoLookRestrictedAdmission(admissionID: admissionID, session: session,
            source: source, sourceGeneration: sourceGeneration, acceptanceEpoch: epoch,
            acceptedStoreRevision: acceptedStoreRevision, sourceFormat: sourceFormat,
            sourceID: sourceID, sourceInventorySession: sourceInventorySession,
            sourceInventoryRevision: sourceInventoryRevision,
            sourcePresentationEpoch: sourcePresentationEpoch,
            selectedVideoIndex: selectedVideoIndex, uncroppedWidth: uncroppedWidth,
            uncroppedHeight: uncroppedHeight)
    }
}

struct StereoLookNativeSessionValues: Equatable {
    var enabled: Bool, toolsActive: Bool, layout: Int
    var flatSbs: Bool, flatMono: Bool, flatPack: Int
    var pkConv: Double, pkZoom: Double, pkSoft: Double, d3Gain: Double
}

struct StereoLookNativeControlValues: Equatable {
    var yaw: Double, pitch: Double, fov: Double, roll: Double
    var manualYaw: Double, manualPitch: Double, manualFov: Double, manualRoll: Double
    var headX: Double, headY: Double, headZ: Double
    var baseIpd: Double, ipdNudge: Double
    var appliedIpdBase: Double?, nativeRawRoll: Double?
    var swapEyes: Double, crossEye: Double, calibration: Double
}

struct StereoLookNativeGeometryValues: Equatable {
    var eyeAspect: Double
    var sourceX: Double, sourceY: Double, sourceW: Double, sourceH: Double
}

struct StereoLookNativeTuneValues: Equatable {
    var parallaxStrength: Double
    var parallaxDisparity: Double
}

struct StereoLookNativeDistanceTraceValues: Equatable {
    var distanceMM: Double?, sTodayMM: Double
    var sRequestedMM: Double?, sCapMM: Double?, sTotalMM: Double?
    var offsetMM: Double?, ipdEffMM: Double?
    var capped: Bool, infeasible: Bool, capMet: Bool
    var reason: String, mmPerPx: Double, mmPerPxSource: String
    var eyeWidthMM: Double, halfWidthMM: Double
    var baseIpdRaw: Double, appliedIpdBase: Double
}

/// One admitted pull in app-owned values: the accepted lanes plus the custody the
/// host must carry into the package's StereoLookHostInput (field names match it).
struct StereoLookNativeInputValues: Equatable {
    var session: StereoLookNativeSessionValues
    var controls: StereoLookNativeControlValues
    var geometry: StereoLookNativeGeometryValues
    var tune: StereoLookNativeTuneValues
    var hostSession: UUID
    var source: String
    var acceptanceEpoch: UInt64
    var sourceGeneration: UInt64?
    var withheldLanes: [String]
    var policyConstantLanes: [String]
    var restrictedAdmission: StereoLookRestrictedAdmission?
    var distanceTrace: StereoLookNativeDistanceTraceValues
}

/// Queue-time origin of one typed command (header 6): which host
/// session, which source, which source generation the command was
/// QUEUED under. Captured by the transport closure at install; never
/// derived at receipt time.
struct StereoLookCommandOrigin: Equatable {
    var session: UUID
    var source: String
    var generation: UInt64
}

/// DECLARED-CONSTANT initial values (header 0), DEFINED AND JUSTIFIED
/// AT THE HOST CALL SITE (file:line), validated here at install.
/// Accept-required IPD has no initial value. Tune is absent by default;
/// only the explicit shippedLuaPair policy opts into declared initialization.
enum StereoLookDeclaredTuneInitialization: Equatable {
    // vr180-look.lua: correction enabled, strength=0.4, disparity=-strength;
    // then copied independently into vr_tune at script initialization.
    case shippedLuaPair
}

struct StereoLookNativeInitial: Equatable {
    var poseYaw: Double
    var posePitch: Double
    var poseFov: Double
    var poseRoll: Double
    /// Retired-feature policy value, always 0.0 (ThreeD/Control.swift
    /// l.2259); no command can change it (parser refuses loud).
    var calibration: Double
    // Nil retains owner14/v2's withheld tune initialization exactly.
    var declaredTune: StereoLookDeclaredTuneInitialization? = nil

    var allFinite: Bool {
        [poseYaw, posePitch, poseFov, poseRoll, calibration]
            .allSatisfy { $0.isFinite }
    }
}

// v14: the viewport/display context type StereoLookPullContext lives
// in the PACKAGE (StereoLookStageSource.swift, GorAVPlaybackCore,
// package patch pull-model v8) because the presenter - the owning
// source - builds it. This owner consumes it only via pullInput.

/// One full-contract base evaluation (header 0c), computed at pull
/// time with a FRESH clock. Diagnostic surface for qualification and
/// for the shell's geom-trace equivalent (block182 md.2 logging: d,
/// s, clamp flag, fallback reason); not a recovery channel.
struct StereoLookBaseEvaluation: Equatable {
    var baseIpdRaw: Double       // offset_mm / half_w (Lua base_ipd, l.361)
    var appliedIpdBase: Double   // shift - excess - ipdNudge (Lua l.405)
    var distanceMM: Double?
    var sTodayMM: Double
    var sCapMM: Double?
    /// full182 D3: remaining Lua trace fields (pin c455d945 l.406-413),
    /// computed where the values already exist - never re-derived downstream.
    var sRequestedMM: Double
    var sTotalMM: Double
    var offsetMM: Double
    var ipdEffMM: Double
    var capped: Bool
    var infeasible: Bool
    var capMet: Bool
    var reason: String
    var mmPerPx: Double
    var mmPerPxSource: String    // "host-display-<id>" (bound sample) or "macbook-227ppi" (Lua l.349 fallback)
    /// DIAGNOSTIC ONLY (Ops 8:11:41): the orientation-command mmPerPx
    /// slot as accepted on the wire. NEVER consumed by the evaluation.
    var orientationScaleSlot: Double?
    var eyeWidthMM: Double
    var halfWidthMM: Double
}

// Contract (each point is enforced in the code below):
// - Accept-required lanes: enabled, projection, pack, toolsActive, swapEyes, viewingCross.
//   pullInput vends nil until all are accepted for the installed session and generation,
//   enabled is true and admissionBlockers is empty. admissionBlockers is a subset of
//   "tune" and "ipdDial"; "tune" needs both parallax lanes.
// - policyConstantLanes names constants that are not accepted values: "pose" until yaw,
//   pitch, fov and roll were all supplied, "calibration" (retired, refused by the parser),
//   "crop" (full eye by design), and tune lanes that are set but not accepted.
// - Origin fence: install binds session, source and generation. accept refuses a missing
//   or mismatched origin. A re-install drops every lane. acceptanceEpoch is this owner's
//   own monotone counter.
// - accept validates before it mutates; a refusal leaves all lanes untouched. An unknown
//   projection kind is refused, never mapped to layout 0.
// - Distance custody: producer reasons pass through verbatim, empty custody evaluates as
//   "no-input", and the distance is used as given, never filtered again here. Hold expiry
//   uses a fresh clock at every pull.
// - Accept (producer) and pull (consumer) are both @MainActor: no lock, no async hop.
@MainActor final class StereoLookNativeInputOwner {
    private(set) var installedSession: UUID?
    private(set) var installedSource: String?
    private(set) var installedGeneration: UInt64?
    private(set) var acceptanceEpoch: UInt64 = 0
    private var restrictedProjectionAdmission: StereoLookRestrictedAdmission?
    private var projectionSensorInputAccepted = false
    private var projectionEpochExhausted = false

    func invalidateRestrictedProjectionAdmission() {
        restrictedProjectionAdmission = nil
    }

    /// Called only by the native intent adapter after its accepted checked batch.
    /// Never turns generic owner completeness into an explicit-Off guarantee.
    func acceptRestrictedProjectionAdmission(_ admission: StereoLookRestrictedAdmission,
        origin: StereoLookCommandOrigin, expectedKind: String, expectedAspect: Double) -> String? {
        guard matchesOrigin(origin), !projectionSensorInputAccepted, !projectionEpochExhausted,
              admission.matches(session: origin.session, source: origin.source,
                  sourceGeneration: origin.generation, acceptanceEpoch: acceptanceEpoch),
              enabled == true, toolsActive == false, pack?.pack == 0,
              projection?.kind == expectedKind, projection?.aspect == expectedAspect,
              (admission.sourceFormat == .vr180SBS && expectedKind == "vr180") ||
              (admission.sourceFormat == .vr180TB && expectedKind == "vr180-tb") else {
            restrictedProjectionAdmission = nil
            return "native projection: accepted restricted-domain owner state unavailable"
        }
        restrictedProjectionAdmission = admission
        return nil
    }
    /// v14: there is NO context-free accepted input. The only vending
    /// path is pullInput(expectedSession:context:) with the live
    /// pull-time sample (Path A). NIL whenever admissionBlockers is
    /// non-empty (header 0/1) or the context is nil/invalid.
    /// Missing required live routes blocking admission right now
    /// (subset of ["tune", "ipdDial"], computed at every
    /// reassemble). Diagnostic only; not a recovery channel.
    private(set) var admissionBlockers: [String] = []
    /// Lane-status diagnostics (Ops taxonomy, differentiated):
    /// missing/unaccepted live routes vs reviewed policy constants.
    private(set) var withheldLanes: [String] = []
    private(set) var policyConstantLanes: [String] = []
    /// The derived session transform of the ACCEPTED lanes, exposed
    /// for qualification while the full input is admission-blocked
    /// (contains no missing-live-route field). Diagnostic only.
    private(set) var diagnosticSession: StereoLookNativeSessionValues?

    // -- ACCEPT-REQUIRED lanes (header 0 class A): UNKNOWN until
    //    accepted from a command this session+generation ------------
    private(set) var enabled: Bool?
    private(set) var projection: (kind: String, aspect: Double)?
    private(set) var pack: (pack: Int, gain: Double, conv: Double, zoom: Double, soft: Double)?
    private(set) var toolsActive: Bool?
    private(set) var swapEyes: Bool?
    private(set) var viewingCross: Bool?

    // -- POLICY-CONSTANT + accepted lanes ----------------------------
    private(set) var yaw = 0.0, pitch = 0.0, fov = 0.0, roll = 0.0
    private(set) var headX = 0.0, headY = 0.0, headZ = 0.0
    private(set) var ipdNudge = 0.0
    private(set) var nativeRawRoll: Double?
    private(set) var manualYaw = 0.0, manualPitch = 0.0, manualFov = 0.0, manualRoll = 0.0
    private(set) var calibration = 0.0
    /// Per-field pose acceptance (header 0, Ops v9 probe): an
    /// orientation command supplies authority ONLY for the fields it
    /// actually carries (Lua l.1036 nil = keep). The pose leaves the
    /// policy-constant list once ALL FOUR were supplied.
    private(set) var poseYawAccepted = false
    private(set) var posePitchAccepted = false
    private(set) var poseFovAccepted = false
    private(set) var poseRollAccepted = false

    // -- WITHHELD lanes (header 0): nil until accepted; never pushed
    //    while nil (packet delta (0b)) --------------------------------
    private(set) var tuneStrength: Double?
    private(set) var tuneDisparity: Double?
    private(set) var tuneStrengthAccepted = false
    private(set) var tuneDisparityAccepted = false
    /// The accepted session-scale IPD dial in anatomical mm (offset on
    /// the 63 mm default, block182 md.2; parser v3 set-ipd-mm, Lua
    /// l.1070-1075). nil until a dial command is accepted this
    /// session+generation; admission blocker "ipdDial" while nil.
    private(set) var ipdOffsetMM: Double?

    /// Distance-rule custody (H2/H3): the producer's one-euro-FILTERED
    /// distance (H4: consumed verbatim, never re-filtered), the
    /// monotonic accept-time of the last POSITIVE sample, the
    /// producer's verbatim reason, and the orientation-command mmPerPx
    /// slot - the slot is DIAGNOSTIC-ONLY (Ops 8:11:41): kept for wire
    /// parity, NEVER consumed by the evaluation (the display-bound
    /// scale arrives per pull in the context).
    private(set) var distanceCustody: (mm: Double?, at: Double?, reason: String?, mmPerPx: Double?)

    /// Fresh monotonic clock for hold evaluation at every pull (H3).
    /// Injected so qualification is deterministic; the shell supplies
    /// a real monotonic source. REQUIRED, never defaulted.
    private let clock: () -> Double

    /// Why the last install/accept refused, for diagnostics. Not a
    /// recovery channel: callers must not branch on the string.
    private(set) var lastRefusal: String?

    /// Lua nudge clamp constants (header 5; every value cited).
    private static let luaYawClampDivisor = 45.0 / 4.0   // vr_f / VR_YAW_CLAMP factor (lua l.15, l.50)
    private static let luaPitchLimitRad = 85.0 * .pi / 180.0  // VR_PITCH_LIMIT_DEG (lua l.48-49)
    private static let luaFovMin = 45.0 / 2.0             // VR_FOV_MIN = vr_f/2 (lua l.51)
    private static let luaFovMaxSpherical = 45.0 * 3.5    // VR_FOV_MAX = vr_f*3.5 (lua l.52)
    private static let luaFovMaxFlat = 179.0              // vr_fov_max() flat branch (lua l.55)

    /// Full-contract base constants (header 0c; every value cited).
    private static let luaDefaultIpdMM = 63.0              // VR_DEFAULT_IPD_MM (lua l.339, block182 md.2)
    private static let luaReferenceDistanceMM = 500.0      // VR_REFERENCE_DISTANCE_MM (lua l.340)
    private static let luaDistanceHoldS = 2.0              // VR_DISTANCE_HOLD_S (lua l.341)
    private static let luaHoldOkThresholdS = 0.5           // "ok" vs "hold-last-d" boundary (lua l.390)
    private static let luaMacbookMMPerPx = 25.4 / 227.0    // VR_MACBOOK_MM_PER_PX (lua l.349)
    private static let luaShaderShiftLimit = 0.8           // VR_SHADER_SHIFT_LIMIT (lua l.350)
    private static let luaTodayBaseIpdMM = 0.0             // VR_TODAY_BASE_IPD_MM (lua l.346-347)
    private static let luaZoomReferenceFovDeg = 90.0       // VR_ZOOM_REFERENCE_FOV_DEG (lua l.117)
    private static let luaParallaxStrengthDefault = 0.4    // VR_PARALLAX_CORRECTION_STRENGTH (lua l.125)
    private static let luaParallaxDisparityDefault = -0.4  // = strength * -1 (lua l.129)

    init(clock: @escaping () -> Double) {
        self.clock = clock
        installedSession = nil
        installedSource = nil
        installedGeneration = nil
        ipdOffsetMM = nil
        distanceCustody = (nil, nil, nil, nil)
    }

    /// Bind to one host session+source+generation with the host's
    /// EXPLICIT validated declared-constant initial. Refuses (loud
    /// reason, no state change) on non-finite initial values. A
    /// re-install drops every lane from the previous install (explicit
    /// loss, never stale reuse) - this is also the source-adoption
    /// reset the session's onStereoSourceAdopted hook drives (header
    /// 6).
    @discardableResult
    func install(session: UUID, source: String, generation: UInt64,
                 initial: StereoLookNativeInitial) -> String? {
        guard initial.allFinite else {
            lastRefusal = "non-finite initial value"
            return lastRefusal
        }
        installedSession = session
        installedSource = source
        installedGeneration = generation
        acceptanceEpoch = 0
        restrictedProjectionAdmission = nil
        projectionSensorInputAccepted = false
        projectionEpochExhausted = false
        enabled = nil; projection = nil; pack = nil
        toolsActive = nil; swapEyes = nil; viewingCross = nil
        yaw = initial.poseYaw; pitch = initial.posePitch
        fov = initial.poseFov; roll = initial.poseRoll
        headX = 0; headY = 0; headZ = 0; ipdNudge = 0
        nativeRawRoll = nil
        manualYaw = 0; manualPitch = 0; manualFov = 0; manualRoll = 0
        calibration = initial.calibration
        poseYawAccepted = false; posePitchAccepted = false
        poseFovAccepted = false; poseRollAccepted = false
        tuneStrength = initial.declaredTune == .shippedLuaPair ? 0.4 : nil
        tuneDisparity = initial.declaredTune == .shippedLuaPair ? -0.4 : nil
        tuneStrengthAccepted = false; tuneDisparityAccepted = false
        ipdOffsetMM = nil
        admissionBlockers = []
        withheldLanes = []
        policyConstantLanes = []
        diagnosticSession = nil
        distanceCustody = (nil, nil, nil, nil)
        lastRefusal = nil
        reassemble()   // diagnostics/blockers exist from install, not first accept
        return nil
    }

    // Narrow origin check, not an applied-state snapshot or a new mutation.
    func matchesOrigin(_ origin: StereoLookCommandOrigin) -> Bool {
        installedSession == origin.session && installedSource == origin.source &&
            installedGeneration == origin.generation
    }

    func uninstall() {
        restrictedProjectionAdmission = nil
        projectionSensorInputAccepted = false
        projectionEpochExhausted = false
        installedSession = nil
        installedSource = nil
        installedGeneration = nil
        ipdOffsetMM = nil
        distanceCustody = (nil, nil, nil, nil)
        admissionBlockers = []
        withheldLanes = []
        policyConstantLanes = []
        diagnosticSession = nil
    }

    /// The wire projection-kind whitelist (VR180Controller
    /// publishProjection l.376-390 kinds). The owner re-validates the
    /// parser's enum at the typed boundary (header 4).
    private static let projectionKindWhitelist: Set<String> = [
        "flat-2d3d", "flat-sbs", "flat-tb",
        "vr180", "vr180-tb", "vr360-mono", "vr360-tb",
    ]

    /// Accept one typed command under its QUEUE-TIME origin (header
    /// 6). Full validation happens BEFORE any mutation; a refusal
    /// (missing/stale origin or invalid value) leaves all lanes
    /// untouched. Returns a loud refusal reason or nil on acceptance
    /// / silent Lua-parity ignore.
    @discardableResult
    func accept(_ command: StereoLookNativeCommand, origin: StereoLookCommandOrigin?) -> String? {
        guard let origin,
              installedSession == origin.session,
              installedSource == origin.source,
              installedGeneration == origin.generation else {
            lastRefusal = "missing or stale command origin"
            return lastRefusal
        }
        // Lua l.1104 parity: a nudge while disabled is ignored
        // SILENTLY (no accumulation, no epoch bump, no refusal).
        if case .nudge = command, enabled != true { return nil }
        // -- validation phase (no mutation below this line on failure)
        switch command {
        case .setOrientation(let oyaw, let opitch, let ofov, let oroll,
                             let oipd, let ohx, let ohy, let ohz,
                             let odmm, _, let ommpx, let ofuse, let oraw):
            for v in [oyaw, opitch, ofov, oroll, oipd, ohx, ohy, ohz, odmm, ommpx, ofuse, oraw] {
                if let v, !v.isFinite {
                    lastRefusal = "non-finite orientation slot"
                    return lastRefusal
                }
            }
        case .setPack(let p, let gain, let conv, let zoom, let soft):
            guard (0...3).contains(p), gain.isFinite, conv.isFinite, zoom.isFinite, soft.isFinite else {
                lastRefusal = "invalid pack value"
                return lastRefusal
            }
        case .setProjection(let kind, let aspect):
            guard Self.projectionKindWhitelist.contains(kind) else {
                lastRefusal = "unknown projection kind"
                return lastRefusal
            }
            guard aspect.isFinite, aspect > 0 else {
                lastRefusal = "invalid aspect"
                return lastRefusal
            }
        case .setTuneParallaxStrength(let v), .setTuneParallaxDisparity(let v):
            guard v.isFinite else {
                lastRefusal = "non-finite tune value"
                return lastRefusal
            }
        case .setIpdMM(let mm):
            guard mm.isFinite else {
                lastRefusal = "non-finite ipd mm value"
                return lastRefusal
            }
        case .nudge(let dyaw, let dpitch, let dfov, let droll):
            let ny = manualYaw + dyaw, np = manualPitch + dpitch
            let nf = manualFov + dfov, nr = manualRoll + droll
            guard ny.isFinite, np.isFinite, nf.isFinite, nr.isFinite else {
                lastRefusal = "nudge accumulation overflow"
                return lastRefusal
            }
        case .setEnabled, .viewingCross, .toolsActive, .setSwapEyes, .fullFit, .smoothFit:
            break
        }
        // Only manual operations that cannot start/change capture consumers or
        // the projection route may carry an existing admission forward. Generic
        // commands remain accepted as before; only this capability is invalidated.
        let preservesProjectionAdmission: Bool
        switch command {
        case .nudge, .fullFit, .smoothFit, .setSwapEyes, .viewingCross,
             .setIpdMM, .setTuneParallaxStrength, .setTuneParallaxDisparity:
            preservesProjectionAdmission = true
        case .toolsActive(let active):
            preservesProjectionAdmission = !active && toolsActive == false
        case .setEnabled(let on):
            preservesProjectionAdmission = on && enabled == true
        default:
            preservesProjectionAdmission = false
        }
        if !preservesProjectionAdmission { restrictedProjectionAdmission = nil }
        if case .setOrientation = command { projectionSensorInputAccepted = true }
        // -- mutation phase (validated)
        switch command {
        case .setEnabled(let on):
            enabled = on
            // Lua parity (header 5): disable zeroes the manual
            // offsets; enable does not touch them.
            if !on { manualYaw = 0; manualPitch = 0; manualFov = 0; manualRoll = 0 }
        case .setProjection(let kind, let aspect): projection = (kind, aspect)
        case .setPack(let p, let gain, let conv, let zoom, let soft):
            pack = (p, gain, conv, zoom, soft)
        case .toolsActive(let on): toolsActive = on
        case .setSwapEyes(let on): swapEyes = on
        case .viewingCross(let on): viewingCross = on
        case .setOrientation(let oyaw, let opitch, let ofov, let oroll,
                             let oipd, let ohx, let ohy, let ohz,
                             let odmm, let odrsn, let ommpx, _, let oraw):
            // Lua l.1036: nil slot keeps the current value. Acceptance
            // is PER ACTUAL SUPPLIED FIELD (Ops v9 probe): an all-nil
            // command supplies no pose authority and must not clear
            // the pose candidate label.
            if let oyaw { yaw = oyaw; poseYawAccepted = true }
            if let opitch { pitch = opitch; posePitchAccepted = true }
            if let ofov { fov = ofov; poseFovAccepted = true }
            if let oroll { roll = oroll; poseRollAccepted = true }
            if let oipd { ipdNudge = oipd }
            if let ohx { headX = ohx }
            if let ohy { headY = ohy }
            if let ohz { headZ = ohz }
            // Lua l.1054-1057 EXACT (Ops hazards H2/H3): only a
            // POSITIVE supplied distance refreshes the sample AND its
            // age; a supplied non-ok reason WITHOUT a positive
            // distance CLEARS the prior sample (a reason never
            // inherits an old mm); omitted slots leave everything
            // untouched and never refresh the age. mmpx is kept as
            // supplied (0 = scale unavailable -> the MacBook
            // constant, Lua l.1057).
            if let odmm, odmm > 0 {
                distanceCustody.mm = odmm
                distanceCustody.at = clock()
                distanceCustody.reason = "ok"
            } else if let odrsn, !odrsn.isEmpty, odrsn != "ok" {
                distanceCustody.mm = nil
                distanceCustody.at = nil
                distanceCustody.reason = odrsn
            }
            if let ommpx { distanceCustody.mmPerPx = ommpx }
            // Lua assigns the optional slot unconditionally (nil when
            // omitted) - Lua parity, Ops-confirmed.
            nativeRawRoll = oraw
        case .setIpdMM(let mm):
            ipdOffsetMM = mm
        case .setTuneParallaxStrength(let v):
            tuneStrength = v; tuneStrengthAccepted = true
        case .setTuneParallaxDisparity(let v):
            tuneDisparity = v; tuneDisparityAccepted = true
        case .nudge(let dyaw, let dpitch, let dfov, let droll):
            // Lua l.1103-1112 accumulation WITH the live clamps,
            // constants cited in header (5).
            let yawBound = Double.pi / Self.luaYawClampDivisor
            manualYaw = min(max(manualYaw + dyaw, -yawBound), yawBound)
            manualPitch = min(max(manualPitch + dpitch, -Self.luaPitchLimitRad), Self.luaPitchLimitRad)
            manualRoll += droll   // no clamp (lua l.1107)
            let layout = projection.map { Self.layout(for: $0.kind) } ?? 0
            let fovMax = layout < 3 ? Self.luaFovMaxFlat : Self.luaFovMaxSpherical
            manualFov = min(max(manualFov + dfov, Self.luaFovMin - fov), fovMax - fov)
        case .fullFit, .smoothFit:
            // Input semantic (Lua cinema_reset l.421-425 via l.1146;
            // smooth-fit l.1150 animates presentation): accumulated
            // manual offsets return to zero.
            manualYaw = 0; manualPitch = 0; manualFov = 0; manualRoll = 0
        }
        let priorAcceptanceEpoch = acceptanceEpoch
        acceptanceEpoch &+= 1
        if acceptanceEpoch <= priorAcceptanceEpoch {
            projectionEpochExhausted = true
            restrictedProjectionAdmission = nil
        } else if preservesProjectionAdmission, let admission = restrictedProjectionAdmission {
            restrictedProjectionAdmission = admission.advancing(to: acceptanceEpoch)
        }
        lastRefusal = nil
        reassemble()
        return nil
    }

    /// Lua set-projection layout mapping (l.899-902) over a kind the
    /// owner has ALREADY re-validated (header 4) - no silent layout 0
    /// for unknown kinds is possible here.
    private static func layout(for kind: String) -> Int {
        switch kind {
        case "flat-sbs": return 1
        case "flat-tb": return 2
        case "vr180": return 3
        case "vr180-tb": return 4
        case "vr360-mono": return 5
        case "vr360-tb": return 6
        default: return 0   // flat-2d3d (whitelist-guaranteed)
        }
    }

    /// Rebuild the immutable accepted input after any accepted command.
    /// Whole-input availability per header (1): EVERY accept-required
    /// lane accepted this session+generation AND enabled == true.
    /// While unavailable the pull vends nil - partial route, never
    /// full stage admission with unknown required inputs.
    private func reassemble() {
        // Lane-status diagnostics + admission blockers are maintained
        // even while the route is partial (visible unresolved state).
        var blockers: [String] = []
        if tuneStrength == nil || tuneDisparity == nil {
            blockers.append("tune")
        }
        if ipdOffsetMM == nil { blockers.append("ipdDial") }
        admissionBlockers = blockers
        withheldLanes = blockers
        var policies: [String] = []
        if !(poseYawAccepted && posePitchAccepted && poseFovAccepted && poseRollAccepted) {
            policies.append("pose")          // neutral-reset policy
        }
        policies.append("calibration")       // retired-policy constant
        policies.append("crop")              // constant-by-design
        if tuneStrength != nil && !tuneStrengthAccepted { policies.append("tuneStrength") }
        if tuneDisparity != nil && !tuneDisparityAccepted { policies.append("tuneDisparity") }
        policyConstantLanes = policies
        guard installedSession != nil, installedSource != nil,
              let enabled, enabled,
              let projection, let pack,
              let toolsActive, swapEyes != nil, viewingCross != nil else {
            diagnosticSession = nil
            return
        }
        let layout = Self.layout(for: projection.kind)
        let kind = projection.kind
        let flatSbs = kind == "flat-sbs" || kind == "flat-tb" || kind == "flat-2d3d"
        let flatMono = kind == "flat-2d3d"
        // flat_pack: Lua set-pack deterministic parts (l.889); the
        // Lua-internal vr_pack_blocked is not transported - the native
        // pipeline's own gate semantics apply.
        let flatPack = layout >= 3 ? 0 : max(0, min(3, pack.pack))
        // pk params: accepted values with the Lua's own clamps (l.890);
        // the producer serializes these lanes directly, so clamps are
        // applied ONCE here.
        let pkConv = max(0.1, min(0.9, pack.conv))
        let pkZoom = max(0.4, min(2.0, pack.zoom))
        let pkSoft = pack.soft >= 0.5 ? 1.0 : 0.0
        // d3Gain: the Lua pushes final D3_GAIN = 0.04*clamp(gain,0...2)
        // (l.889, which supersedes the older l.41 constant); the
        // producer serializes vr_d3_gain directly, so the cited
        // transform is applied here, once.
        let d3Gain = 0.04 * max(0, min(2, pack.gain))

        let sessionInput = StereoLookNativeSessionValues(
            enabled: enabled, toolsActive: toolsActive,
            layout: layout, flatSbs: flatSbs, flatMono: flatMono,
            flatPack: flatPack, pkConv: pkConv, pkZoom: pkZoom,
            pkSoft: pkSoft, d3Gain: d3Gain)
        diagnosticSession = sessionInput
        // The complete input itself is built at PULL time in
        // buildInput(now:) (H3): the hold expiry advances with the
        // fresh monotonic clock even when no command arrives.
    }

    // MARK: pull-side (MainActor, synchronous, no hops)

    /// The session provider's per-frame pull, fenced by the caller's
    /// EXPECTED session token: a provider closure that outlived its
    /// session gets nil, never another session's accepted input.
    /// Custody rides the return in the package type (header 7). The
    /// base evaluation runs HERE with a fresh clock (H3).
    /// PATH A (Ops 8:11:41): the pull carries the presenter's live
    /// sample of the actual attached view. NIL context (detached,
    /// geometry mismatch, display unresolved) vends NIL - an absent
    /// or unimplemented source never falls back. A bound context with
    /// a nil scale falls back to the panel constant inside the
    /// evaluation (labeled "macbook-227ppi").
    func pullInput(expectedSession: UUID, context: StereoLookPullSample?) -> StereoLookNativeInputValues? {
        guard installedSession == expectedSession else { return nil }
        guard let context, context.widthPx > 0, context.heightPx > 0 else { return nil }
        return buildInput(now: clock(), context: context)
    }

    /// Build the admitted complete input at pull time (header 0/1/0c).
    /// NIL whenever any accept-required lane is missing, enabled is not
    /// true, or any missing live route is unresolved (admissionBlockers
    /// non-empty): the complete input is STOPPED at the adapter
    /// boundary - no payload, never a leaked default or prior-origin
    /// value.
    private func buildInput(now: Double, context: StereoLookPullSample) -> StereoLookNativeInputValues? {
        guard let session = installedSession, let source = installedSource,
              let enabled, enabled,
              let projection, let pack,
              let toolsActive, let swapEyes, let viewingCross,
              admissionBlockers.isEmpty,
              let tuneStrength, let tuneDisparity,
              let ipdOffsetMM else {
            return nil
        }
        let layout = Self.layout(for: projection.kind)
        let kind = projection.kind
        let flatSbs = kind == "flat-sbs" || kind == "flat-tb" || kind == "flat-2d3d"
        let flatMono = kind == "flat-2d3d"
        // flat_pack: Lua set-pack deterministic parts (l.889); the
        // Lua-internal vr_pack_blocked is not transported - the native
        // pipeline's own gate semantics apply.
        let flatPack = layout >= 3 ? 0 : max(0, min(3, pack.pack))
        // pk params: accepted values with the Lua's own clamps (l.890);
        // the producer serializes these lanes directly, so clamps are
        // applied ONCE here.
        let pkConv = max(0.1, min(0.9, pack.conv))
        let pkZoom = max(0.4, min(2.0, pack.zoom))
        let pkSoft = pack.soft >= 0.5 ? 1.0 : 0.0
        // d3Gain: the Lua pushes final D3_GAIN = 0.04*clamp(gain,0...2)
        // (l.889, which supersedes the older l.41 constant); the
        // producer serializes vr_d3_gain directly, so the cited
        // transform is applied here, once.
        let d3Gain = 0.04 * max(0, min(2, pack.gain))
        // Full-contract base evaluation at THIS pull's fresh now (H3),
        // on THIS pull's sampled viewport/display context (Path A).
        let evaluation = evaluateAppliedBase(now: now, layout: layout,
                                             context: context,
                                             offsetMM: ipdOffsetMM)

        let sessionInput = StereoLookNativeSessionValues(
            enabled: enabled, toolsActive: toolsActive,
            layout: layout, flatSbs: flatSbs, flatMono: flatMono,
            flatPack: flatPack, pkConv: pkConv, pkZoom: pkZoom,
            pkSoft: pkSoft, d3Gain: d3Gain)
        let controls = StereoLookNativeControlValues(
            yaw: yaw, pitch: pitch, fov: fov, roll: roll,
            manualYaw: manualYaw, manualPitch: manualPitch,
            manualFov: manualFov, manualRoll: manualRoll,
            headX: headX, headY: headY, headZ: headZ,
            baseIpd: evaluation.baseIpdRaw, ipdNudge: ipdNudge,
            appliedIpdBase: evaluation.appliedIpdBase,
            nativeRawRoll: nativeRawRoll,
            swapEyes: swapEyes ? 1.0 : 0.0,
            crossEye: viewingCross ? 1.0 : 0.0,
            calibration: calibration)
        // Source crop: full eye (0,0,1,1), constant BY DESIGN at
        // publishProjection (VR180Controller l.381-385; probeEyeCrop is
        // UI-only, never transported). [DECLARED constant-by-design]
        let geometry = StereoLookNativeGeometryValues(
            eyeAspect: projection.aspect,
            sourceX: 0, sourceY: 0, sourceW: 1, sourceH: 1)
        // Both values exist from explicit declared initialization and/or
        // independently accepted current-origin per-key tune commands.
        let tune = StereoLookNativeTuneValues(parallaxStrength: tuneStrength,
                                              parallaxDisparity: tuneDisparity)
        return StereoLookNativeInputValues(
            session: sessionInput, controls: controls,
            geometry: geometry, tune: tune,
            hostSession: session,
            source: source,
            acceptanceEpoch: acceptanceEpoch,
            sourceGeneration: installedGeneration,
            withheldLanes: withheldLanes,
            policyConstantLanes: policyConstantLanes,
            restrictedAdmission: restrictedProjectionAdmission,
            // full182 D2: the contract's geom-trace payload (owner order
            // item 2). This pull's own evaluation, verbatim; transport
            // only, admission-neutral.
            distanceTrace: StereoLookNativeDistanceTraceValues(
                distanceMM: evaluation.distanceMM,
                sTodayMM: evaluation.sTodayMM,
                sRequestedMM: evaluation.sRequestedMM,
                sCapMM: evaluation.sCapMM,
                sTotalMM: evaluation.sTotalMM,
                offsetMM: evaluation.offsetMM,
                ipdEffMM: evaluation.ipdEffMM,
                capped: evaluation.capped,
                infeasible: evaluation.infeasible,
                capMet: evaluation.capMet,
                reason: evaluation.reason,
                mmPerPx: evaluation.mmPerPx,
                mmPerPxSource: evaluation.mmPerPxSource,
                eyeWidthMM: evaluation.eyeWidthMM,
                halfWidthMM: evaluation.halfWidthMM,
                baseIpdRaw: evaluation.baseIpdRaw,
                appliedIpdBase: evaluation.appliedIpdBase))
    }

    /// The full block182 base evaluation (header 0c), pure over the
    /// accepted lanes + custody + a supplied monotonic now. H4: the
    /// custody distance is consumed VERBATIM (the producer's one-euro
    /// fD is the single filter authority, Sensing.swift l.221/1299).
    private func evaluateAppliedBase(now: Double, layout: Int, context: StereoLookPullSample, offsetMM: Double) -> StereoLookBaseEvaluation {
        // mm/px scale (Path A): the pull context's DISPLAY-BOUND sample
        // when positive; a bound-but-unavailable scale falls back to
        // the MacBook panel constant (Lua l.359-360, l.349). The
        // orientation-command slot is NEVER consulted (Ops 8:11:41:
        // diagnostic-only). Source named verbatim for the trace.
        let boundScale = context.mmPerPx
        let haveScale = boundScale != nil && boundScale! > 0
        let mmpx = haveScale ? boundScale! : Self.luaMacbookMMPerPx
        let src = haveScale ? "host-display-\(context.displayID)" : "macbook-227ppi"
        let eyeWMM = (Double(context.widthPx) / 2.0) * mmpx
        let halfW = eyeWMM / 2.0
        // Parallax excess (Lua l.376-381; PARALLAX_CORRECTION_ENABLED =
        // true l.122). Tune unset -> the Lua defaults 0.4 / -0.4
        // (l.125, l.129): exact parity while no tune dispatch exists;
        // the admission gate still blocks an unset tune (header 0), so
        // the default branch is reachable only in diagnostics.
        let strength = tuneStrength ?? Self.luaParallaxStrengthDefault
        let disparity = tuneDisparity ?? Self.luaParallaxDisparityDefault
        let fovMax = layout < 3 ? Self.luaFovMaxFlat : Self.luaFovMaxSpherical
        let fovEff = min(max(fov + manualFov, Self.luaFovMin), fovMax)
        let mag = tan(Self.luaZoomReferenceFovDeg * .pi / 180.0 * 0.5) / tan(fovEff * .pi / 180.0 * 0.5)
        let excess = disparity * (mag - 1.0) * strength
        // Today's separation (Lua l.382-385; VR_TODAY_BASE_IPD_MM = 0).
        let todayNorm = excess + ipdNudge + 0.0
        let sToday = todayNorm * halfW + Self.luaTodayBaseIpdMM + offsetMM
        let ipdEff = Self.luaDefaultIpdMM + offsetMM
        // Distance hold, evaluated with the FRESH now (Lua l.386-394;
        // H3). Only a positive accepted sample has an age (H2/H3).
        var d: Double? = nil
        var reason = distanceCustody.reason ?? "no-input"   // Lua init l.352
        if let mm = distanceCustody.mm, let at = distanceCustody.at {
            let age = now - at
            if age <= Self.luaDistanceHoldS {
                d = mm
                reason = age <= Self.luaHoldOkThresholdS ? "ok" : "hold-last-d"
            } else {
                reason = "no-face-hold-expired"
            }
        }
        // Vergence cap on the COMBINED separation (Lua l.395-398); it
        // only ever SHRINKS the separation at close distance.
        var sRequested = sToday
        var capped = false
        var sCap: Double? = nil
        if let d {
            let cap = (d / Self.luaReferenceDistanceMM) * (ipdEff + sToday) - ipdEff
            sCap = cap
            if cap < sToday { sRequested = cap; capped = true }
        }
        // Shader feasibility clamp (Lua l.399-402).
        var shift = sRequested / halfW
        let infeasible = abs(shift) > Self.luaShaderShiftLimit
        if infeasible {
            shift = min(max(shift, -Self.luaShaderShiftLimit), Self.luaShaderShiftLimit)
        }
        let sTotal = shift * halfW
        // cap_met diagnostic (Lua l.404).
        let capMet = (d == nil) || (ipdEff + sTotal <= (d! / Self.luaReferenceDistanceMM) * (ipdEff + sToday) + 1e-9)
        // Applied base (Lua l.405) and raw dial conversion (l.361).
        let applied = shift - excess - ipdNudge
        return StereoLookBaseEvaluation(
            baseIpdRaw: offsetMM / halfW, appliedIpdBase: applied,
            distanceMM: d, sTodayMM: sToday, sCapMM: sCap,
            sRequestedMM: sRequested, sTotalMM: sTotal,
            offsetMM: offsetMM, ipdEffMM: ipdEff,
            capped: capped, infeasible: infeasible, capMet: capMet,
            reason: reason, mmPerPx: mmpx, mmPerPxSource: src,
            orientationScaleSlot: distanceCustody.mmPerPx,
            eyeWidthMM: eyeWMM, halfWidthMM: halfW)
    }

    /// Same-module qualification surface: the full-contract evaluation
    /// at an explicit now on an explicit pull context. NIL while the
    /// dial custody is missing. Diagnostic only, never a recovery
    /// channel.
    func diagnosticEvaluateBase(now: Double, context: StereoLookPullSample) -> StereoLookBaseEvaluation? {
        guard let ipdOffsetMM else { return nil }
        let layout = projection.map { Self.layout(for: $0.kind) } ?? 0
        return evaluateAppliedBase(now: now, layout: layout,
                                   context: context, offsetMM: ipdOffsetMM)
    }
}

// MARK: - StereoLookNativeIntentAdapter.swift

/// App-owned copy of the opened-source receipt facts this adapter checks (199dn item 5B:
/// no gorav import in this station file). The Engine host builds it from the package's
/// NativeStereoEntryReceipt field-for-field, so equality here is receipt equality.
struct StereoLookNativeEntryEvidence: Equatable {
    let originalMediaID: String
    let playbackMediaID: String
    let prepared: Bool
    let sourceID: String
    let inventorySession: UInt64
    let inventoryRevision: UInt64
    let presentationEpoch: UInt64
    let selectedVideoIndex: Int
    let uncroppedWidth: Int
    let uncroppedHeight: Int
    let pixelAspect: Double?
    let pixelAspectOrigin: String?
    let attachedPicture: Bool
}

/// Ordinary Store intent to the native input owner. No mpv receipts or applied
/// snapshots enter this seam. Revision suffixes on the old string route are not
/// its fence: the actual current Store snapshot and revision are checked here.
@MainActor final class StereoLookNativeIntentAdapter {
    private var boundOrigin: StereoLookCommandOrigin?
    private var lastRevision: UInt64?
    private struct Intent: Equatable {
        let plan: ThreeDPresentationPlan
        let sourceIsExplicit: Bool
        let effects: ThreeDGlobalEffects
        init(_ state: ThreeDState) {
            plan=ThreeDPresentationPlan.make(state: state)
            sourceIsExplicit=state.current.userSource == true
            effects=state.effects
        }
    }
    private var lastIntent: Intent? // Intent dedupe only, never applied truth.
    private var lastEvidence: StereoLookNativeEntryEvidence?

    /// full182 tune dispatch: the pinned Lua DEFAULT tune lanes, dispatched
    /// explicitly at entry so the owner's admission can complete (its gate
    /// blocks an unset tune). Values are exactly today's #define defaults -
    /// VR_PARALLAX_CORRECTION_STRENGTH 0.4 (pin c455d945 l.125), DISPARITY
    /// = strength * -1 (l.129) - identical to the shader's own constants
    /// (StereoProjectionPass PARALLAX_CORRECTION_*), so the owner's excess
    /// recomputation matches the shader's and a default tune changes no
    /// output. This is the FIXED-TUNING native-policy candidate the owner
    /// header names; it is declared here so Ops review sees it as a
    /// versioned policy, not a hidden default. A future live tune control
    /// replaces these two commands with per-key current-origin dispatch.
    private static let tuneParallaxStrengthPolicy = 0.4
    private static let tuneParallaxDisparityPolicy = -0.4

    func reset(origin: StereoLookCommandOrigin?) {
        boundOrigin=origin; lastRevision=nil; lastIntent=nil; lastEvidence=nil
    }

    func hasAcceptedSourceEvidence(_ receipt: StereoLookNativeEntryEvidence) -> Bool {
        lastEvidence == receipt
    }

    /// Current Store/source checks for the projection capability at EVERY pull,
    /// including revisions whose unsupported intent was not accepted by apply.
    func hasCurrentRestrictedProjectionIntent(_ receipt: StereoLookNativeEntryEvidence,
        state: ThreeDState, revision: UInt64, origin: StereoLookCommandOrigin) -> Bool {
        guard boundOrigin == origin, lastEvidence == receipt, lastRevision == revision,
              let accepted = lastIntent, accepted == Intent(state),
              accepted.sourceIsExplicit, accepted.plan.output == .vr180,
              accepted.plan.engine == .nativeVR180, accepted.plan.pack == 0,
              [.vr180SBS, .vr180TB].contains(accepted.plan.filmSource.format),
              accepted.effects[.head] == .bool(false), accepted.effects[.blink] == .bool(false)
        else { return false }
        return true
    }

    @discardableResult
    func apply(state: ThreeDState, effects: [ThreeDEffect], revision: UInt64,
               currentState: ThreeDState, currentRevision: UInt64,
               receipt: StereoLookNativeEntryEvidence, receiptIsCurrent: Bool,
               origin: StereoLookCommandOrigin, filmID: FilmID,
               owner: StereoLookNativeInputOwner) -> String? {
        guard boundOrigin == origin, owner.matchesOrigin(origin) else { return "native entry: stale source origin" }
        guard receiptIsCurrent, origin.source == receipt.playbackMediaID else { return "native entry: stale opened-source evidence" }
        guard state.currentFilm == filmID else { return "native entry: original film binding mismatch" }
        guard revision == currentRevision, state == currentState,
              lastRevision == nil || revision >= lastRevision! else { return "native entry: stale Store revision or snapshot" }
        let intent=Intent(state)
        if lastRevision == revision, let prior=lastIntent, prior != intent {
            return "native entry: conflicting same-revision intent"
        }
        guard !effects.contains(.resetView) else { return "native entry: reset-view intent unavailable" }
        // Current but unsupported intent must not retain the old projection
        // capability. Stale origin/revision refusals above remain non-mutating.
        owner.invalidateRestrictedProjectionAdmission()
        let plan=ThreeDPresentationPlan.make(state: state)
        // Off is a bound safety exit, not an assertion of a supported output.
        if plan.output == .off {
            if let why=owner.accept(.setEnabled(false), origin: origin) { return why }
            commit(state, revision, receipt)
            return nil
        }
        guard !receipt.prepared, receipt.originalMediaID == receipt.playbackMediaID else {
            return "native entry: prepared-source enabled plan unavailable"
        }
        guard plan.output == .vr180, plan.engine == .nativeVR180,
              state.current.userSource == true,
              [.vr180SBS, .vr180TB].contains(plan.filmSource.format),
              plan.pack == 0, state.renderedSource == nil, state.renderedOutput == nil,
              state.renderedAspect == nil else {
            return "native entry: only explicit original native VR180 SBS/TB to VR180 is supported"
        }
        let fx=state.effects
        guard fx[.head] == .bool(false), fx[.blink] == .bool(false) else {
            return "native entry: camera tools unavailable; native viewer-camera consumer path is not integrated"
        }
        guard fx[.surroundInvert] == .bool(false) else { return "native entry: surround inversion unavailable" }
        guard fx[.quality] == .text("auto"), fx[.osdLine] == .bool(true),
              fx[.headInvert] == nil || fx[.headInvert] == .bool(false) else {
            return "native entry: requested ancillary effect unavailable"
        }
        guard case let .bool(cross)?=fx[.crossEye],
              case let .number(ipdMM)?=fx[.ipd], ipdMM.isFinite,
              case let .number(strength)?=fx[.strength], strength.isFinite,
              case let .number(depth)?=fx[.screenDepth], depth.isFinite, depth > 0,
              case let .number(size)?=fx[.screenSize], size.isFinite, size > 0,
              case let .text(surround)?=fx[.surround], ["soft", "black"].contains(surround)
        else { return "native entry: required effect intent absent or invalid" }
        let facts=receipt
        guard facts.selectedVideoIndex >= 0, !facts.attachedPicture,
              facts.uncroppedWidth > 0, facts.uncroppedHeight > 0 else {
            return "native entry: selected source geometry unavailable or attached picture"
        }
        // Preserve the current VR180Controller.knownEyeAspect spherical basis.
        // PAR is carried as optional source evidence, not defaulted to 1. That
        // legacy spherical basis uses uncropped width/height/2 for both kinds.
        let aspect=Double(facts.uncroppedWidth)/Double(facts.uncroppedHeight)/2
        guard aspect.isFinite, aspect > 0 else { return "native entry: invalid uncropped aspect" }
        let p=ThreeDAutoRoute.previewParams(mode: plan.output.rawValue,
            strength: strength, screenDepthM: depth, screenDeg: size, surround: surround)
        guard [p.gain, p.conv, p.zoom, p.soft].allSatisfy({ $0.isFinite }) else {
            return "native entry: invalid derived pack intent"
        }
        if lastRevision == revision, lastEvidence == receipt, !effects.contains(.reapply) {
            return sealRestrictedProjectionAdmission(receipt: receipt, revision: revision,
                origin: origin, plan: plan, aspect: aspect, owner: owner)
        }
        // Every value and fence is checked before the first mutation. This
        // synchronous batch cannot interleave an adoption or Store revision.
        var commands: [StereoLookNativeCommand] = []
        let routeChanged=lastIntent.map { $0.plan != plan } ?? true
        if routeChanged { commands.append(.setEnabled(false)) }
        commands += [
            .setProjection(kind: plan.luaKind, aspect: aspect),
            .setPack(pack: plan.pack, gain: p.gain, conv: p.conv, zoom: p.zoom, soft: p.soft),
            .toolsActive(false), // Both requested consumers are explicitly off.
            .setSwapEyes(cross != plan.filmSource.swap), .viewingCross(cross),
            .setTuneParallaxStrength(Self.tuneParallaxStrengthPolicy),
            .setTuneParallaxDisparity(Self.tuneParallaxDisparityPolicy),
            .setIpdMM(ipdMM), .setEnabled(true)
        ]
        for command in commands {
            if let why=owner.accept(command, origin: origin) {
                _ = owner.accept(.setEnabled(false), origin: origin)
                return "native entry: validated batch refused: " + why
            }
        }
        commit(state, revision, receipt)
        return sealRestrictedProjectionAdmission(receipt: receipt, revision: revision,
            origin: origin, plan: plan, aspect: aspect, owner: owner)
    }

    /// Reached only AFTER all real current-source/explicit-Off guards above.
    private func sealRestrictedProjectionAdmission(receipt: StereoLookNativeEntryEvidence,
        revision: UInt64, origin: StereoLookCommandOrigin, plan: ThreeDPresentationPlan,
        aspect: Double, owner: StereoLookNativeInputOwner) -> String? {
        let facts = receipt
        let format: StereoLookNativeSourceFormat =
            plan.filmSource.format == .vr180TB ? .vr180TB : .vr180SBS
        let admission = StereoLookRestrictedAdmission(
            admissionID: UUID(), session: origin.session, source: origin.source, sourceGeneration: origin.generation,
            acceptanceEpoch: owner.acceptanceEpoch, acceptedStoreRevision: revision,
            sourceFormat: format, sourceID: facts.sourceID,
            sourceInventorySession: facts.inventorySession,
            sourceInventoryRevision: facts.inventoryRevision,
            sourcePresentationEpoch: facts.presentationEpoch,
            selectedVideoIndex: facts.selectedVideoIndex,
            uncroppedWidth: facts.uncroppedWidth, uncroppedHeight: facts.uncroppedHeight)
        return owner.acceptRestrictedProjectionAdmission(admission, origin: origin,
            expectedKind: plan.luaKind, expectedAspect: aspect)
    }

    private func commit(_ state: ThreeDState, _ revision: UInt64, _ evidence: StereoLookNativeEntryEvidence) {
        lastIntent=Intent(state); lastRevision=revision; lastEvidence=evidence
    }
}

// MARK: - CaptureConsumerRules.swift
/// Which camera consumers should run for the current feature state. Pure so the harness
/// pins the composition; VR180Controller.updateCaptureConsumers applies the edges.
enum CaptureConsumerRules {
    /// Both consumers use loaded-video authority; paused video must still respond to head motion.
    static func headShouldRun(headTrackingEnabled: Bool, playbackActive: Bool) -> Bool {
        headTrackingEnabled && playbackActive
    }
    /// Blink leg: frames whenever blink is on with a file loaded, VR or normal playback alike
    /// (owner 2026-11-21); vrEnabled is retained for call-site stability only. Pause must NOT stop it.
    static func blinkShouldRun(blinkOn: Bool, vrEnabled: Bool, loadedVideoActive: Bool, cameraAllowed: Bool) -> Bool {
        blinkOn && loadedVideoActive && cameraAllowed
    }
    /// Hand leg (set hand-gestures, owner 2026-12-04 16:27): frames while hand gestures are on with a file loaded, VR or
    /// normal playback alike. Pause must NOT stop it: a pinch has to be able to resume.
    static func handShouldRun(handOn: Bool, loadedVideoActive: Bool, cameraAllowed: Bool) -> Bool {
        // Owner 2026-12-07 12:45: hand gestures also work on the empty player (fullscreen above all); loadedVideoActive is kept for call-site stability.
        handOn && cameraAllowed
    }
}

// MARK: - BlinkCommandRoute.swift
/// Production blink-callback -> mpv IPC mapping. Pure and top-level so Tests/HeadPose
/// compiles this exact text and asserts the exact strings the app sends; the closures in
/// setBlinkControlEnabled call these, there is no second copy of the formats.
enum BlinkCommandRoute {
    static func lidsIPC(_ left: Double, _ right: Double, _ uncertain: Bool) -> String {
        VR180LookWire.blinkLids(left: left, right: right, uncertain: uncertain).json
    }
    static func seekIPC(_ seconds: Int, commandHeld: Bool = false) -> String {
        let seconds = commandHeld ? -abs(seconds) : seconds
        return VR180LookWire.seekRelative(seconds).json
    }
    static let playPauseIPC = VR180LookWire.cyclePause.json
    static func pauseIPC(_ paused: Bool) -> String { VR180LookWire.setPause(paused).json }
    static let lidsClearedIPC = lidsIPC(0.0, 0.0, true)
    static func analogIPC(_ on: Bool) -> String {
        VR180LookWire.blinkAnalog(on).json
    }
}
