// Controller/PPController-Crop.swift
// Playback controller (part 2, from the crop state machine on) plus view stub, engine-refusal HUD, menu queries, flat-control refresh gate, font-drop guard, script-message hub, owned-player socket and chrome overlay.
// Uses: AppKit, CoreImage, Foundation, IOKit, CoreGraphics, Darwin, QuartzCore, IOKit.ps, App, UI, Engine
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
#if canImport(Glibc)
import Glibc
#endif

// MARK: - PPController.swift
extension PPController {
    /// The audio subset of the playable extensions (Files.swift playableExts). A loaded local file with one of
    /// these extensions opens in music mode (owner 2026-12-09: a .wav opened from Finder stayed in video mode);
    /// the enter hook is the file-loaded arm below, the skip is in openMediaFileOnMPV.
    static let audioOpenFileExtensions: Set<String> = ["mp3", "flac", "wav", "aac", "ogg", "opus", "m4a", "aiff", "wma"]
    // MARK: - Crop

    // ── Crop state machine ────────────────────────────────────────────
    /// Anti-oscillation: every runtime change to the applied crop funnels
    /// through transitionCrop. Applying from a cold start is free; reverting
    /// to default or changing the rect needs stronger evidence than the
    /// detector's 2/3 gate, plus a cooldown since the last visible transition,
    /// so no vote sequence can flap the picture. Manual redetect overrides
    /// the cooldown (user intent) but never the evidence bar; the reset menu
    /// always transitions immediately. A reset disarms the cooldown, so a
    /// new file's first crop is never delayed by the last file's history.
    enum CropTransition {
        case apply(CGRect)   // default -> applied
        case revert          // applied -> default (measured no-bars)
        case reRect(CGRect)  // applied -> applied with a different rect
        case reset           // reset menu: always allowed
    }

    static let cropTransitionCooldown: TimeInterval = 15.0
    static let cropRevertMinConfidence: Double = 0.75

    /// Set by reDetectCrop, consumed by the next detector result: exactly one
    /// decisive transition per click, cooldown exempt.

    func sameCrop(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) < 0.02 && abs(a.minY - b.minY) < 0.02 &&
        abs(a.width - b.width) < 0.02 && abs(a.height - b.height) < 0.02
    }

    // MARK: - gor 514 real crop (mpv vf crop, labelled @gorcrop)


    // ── P4 (card 713), scope B: observed rendered-rect state ────────────────
    // Accepted osd-dimensions value plus the state it was tagged with at
    // accept time; both nil whenever validity is in doubt (landed bound then).
    /// True while a filter mutation may be un-acked or the physical filter
    /// state is otherwise unknown. Set at SEND time, never only at ack.
    /// True once an add may physically exist; false only on proven absence.
    /// Socket-arrival barrier: accepted values must postdate it.
    /// P4/R1: mutation generation, bumped at EVERY uncertainty-setting event.
    /// A clearing event applies only while its captured generation still
    /// matches: a stale generation can never clear a newer uncertainty (the
    /// reset -> later add -> old ack and removing -> new crop -> old
    /// completion interleavings).
    /// False once this mpv rejects the osd-dimensions observation.
    /// Launch-monotonic ids for the reconnect chain readback: never reused, so
    /// a reply correlates to the connection the command was written to by
    /// construction (write() no-ops while disconnected).
    /// The OSD chain readback's request ids: an explicit EXCLUSIVE upper bound (it was open-ended). Disjoint from every other id block, notably the export seal-query block
    /// (MPVCommand.sealQueryIdRange 10_197_000_000..<10_198_000_000) and the observation-ack block (10_198_000_001..<11_198_000_000, the same id space). Launch-monotonic: never reused
    /// across reconnect/teardown; at the bound the query is refused (chain stays uncertain) rather than wrapping.
    static let osdQueryIdRange = 3_000_001..<9_000_000

    func invalidateOpeningLayout() {
        guard !embeddedBackend else{return}
        cropLastCommandValue=nil;cropLayoutReadback=nil;cropPropertyLayout=nil;cropWindowIssuedLayout=nil
        nativeVideoAspect=nil;videoLayoutAspect=nil;videoLayoutRotation=0
        videoDisplayW=0;videoDisplayH=0
        lastDisplayDimsValid=false;lastDisplayDimsPath=""
        lastSourceCropValue="";sourceCropPropertyActive=false
        appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero
        latestOsdDims=nil;latestOsdEpoch=nil;surfaceDrawableSnapshot=nil
        deferredWindowRefitAspect=nil
    }
    func resetCropForOpening() {
        queuedManualCrop=nil
        cropSearchWake &+= 1;cropSearchWakePending=false
        cropDetectionStopped=false
        cropFreshFollowup &+= 1;cropReceiverSeekToken=nil;cropSourceOpening &+= 1;cropMeasurementEpoch &+= 1;cropSeekFenceActive=false;cropFreshMeasurementRequired=false;cropConfirmedRect=nil;cropConfirmedIdentity=nil;cropSourceAcceptanceAnchor=nil
        cropPacketToken=nil;cropPacketTokenAttempts=0
        dropCropPacketIntent()
        rejectedCropRetryAvailable=true
        cancelCropMotion();cropGeometryOwnedUntil=0;cropPresentationRect=Self.fullSourceCrop
        lastDisplayDimsValid=false;lastDisplayDimsPath="";manualRedetectInFlight=false
        invalidateOpeningLayout()
        vr180Controller?.invalidateOpenReceipt()
        deferredWindowRefitAspect = nil; windowRefitAnchorFrame = nil
        stereoManualAspect = nil; stereoMenuCropAspect = nil; stereoMenuOriginalFrame = nil; stereoGeometryKey = ""; stereoProjectionBaseAspect = nil; stereoRestorePending = false
        (NSApp.delegate as? AppDelegate)?.currentAspectPreset = .defaultAR
        ipcCommand(#"{"command":["set","video-aspect-override","no"]}"#)
        ipcCommand(#"{"command":["script-message-to","vr180_look","vr180-look-menu-crop","1","1"]}"#)
        cropActionGeneration &+= 1
        cropRect = nil
        lastSeekableEnd = 0; lastVideoTrackID = 0   // file transition: the previous file's buffer end and track id never carry over
        cropAutoRetries = 0
        lastCropTransitionAt = .distantPast
        // P4: retained margins never survive a file transition. The reset
        // removal is fire-and-forget, so the physical filter state is
        // uncertain ONLY if a filter may exist (otherwise it is a no-op and
        // the missing-label semantics of mpv never matter).
        if filterMayExist {
            osdFilterUncertain = true
            osdMutationGen &+= 1
            resetRemovalGen = osdMutationGen
        }
        latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
        menuCropOwnsSelection=false
        manualMenuCropAspect=nil;lastSourceCropValue=""
        sourceCropPropertyActive=false;sourceCropPropertyRequested=false
        _=applyCropPresentation(Self.fullSourceCrop)
        if !embeddedBackend {runCropActions(cropMPV.resetForNewFile())}
    }

    /// All explicit crop reset controls share this path. Stop the detector first so an
    /// old completion cannot put the removed crop back, and refit even when vf was idle.
    func clearOwnedCropFromMenu() {
        if embeddedBackend && embeddedSourceCrop == nil {_=refuseEmbedded("source crop adapter");return}
        dropCropPacketIntent() // invalidate sender intent AND receiver token before the explicit reset
        cropDetector.cancel();manualRedetectInFlight=false;menuCropOwnsSelection=true
        clearStereoMenuCrop()
        // A reset is cleanup, not a user crop action: it must not be labelled manual (the manual flag is
        // what lets a revert drop the settled record), and the settled record itself has to go first, or the
        // next automatic trigger puts the same rect back without scanning (PPController.swift:2899).
        settledCrop = nil; settledNoBars = nil; noBarsRun = nil
        transitionCrop(.reset, manual: false)
        refitWindowForCrop(aspect:stereoManualAspect ?? nativeVideoAspect)
        appliedVideoFrame = .zero
        appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds: bounds)
    }

    func requestRealCrop(_ rect: CGRect, automatic:Bool=false, measured:Bool=false, newIntent:Bool=false, resuming:UInt64?=nil) {
        // Validity is the first gate: an invalid or non-finite rect must never
        // reach the token query, the retry path, or the recorded intent.
        guard rect.minX>=0,rect.minY>=0,rect.width>0,rect.height>0,rect.maxX<=1,rect.maxY<=1,
              [rect.minX,rect.minY,rect.width,rect.height].allSatisfy({$0.isFinite}) else{return}
        if !embeddedBackend,!vrModeEnabled,!surfaceToolsEnabled,Self.gorFitScriptActive,
           cropBoundLaunchSession != Self.cropPacketSession {return}
        // The transport guarantee covers every accepted request, cached-token
        // motions included: the desired rect is recorded BEFORE the token
        // branch so a rotation mid-motion can re-acquire and finish THIS crop,
        // and a newer desire always replaces an older intent, never merges.
        if !embeddedBackend && !vrModeEnabled && !surfaceToolsEnabled && Self.gorFitScriptActive,!currentFilePath.isEmpty {
            // Poll/reconfiguration re-drives are not fresh measurements or new explicit actions.
            if cropFreshMeasurementRequired,!newIntent,resuming==nil,rect != Self.fullSourceCrop {return}
            if let resuming {
                guard resuming==cropPacketIntentGen,let intent=cropPacketIntent,intent.path==currentFilePath,intent.rect==rect,
                      intent.opening==cropSourceOpening,(!intent.measured || intent.epoch==cropMeasurementEpoch) else{return}
            } else if newIntent || cropPacketIntent?.path != currentFilePath || cropPacketIntent?.rect != rect {
                cropPacketIntent=(rect,currentFilePath,automatic,measured,cropMeasurementEpoch,cropSourceOpening)
                cropPacketIntentGen &+= 1;cropPacketPending=nil;cropPacketFinal=nil
            }
        }
        if !embeddedBackend && !vrModeEnabled && !surfaceToolsEnabled && Self.gorFitScriptActive && cropPacketToken==nil {
            if let inFlight=cropPacketPending,inFlight.path==currentFilePath,inFlight.rect==rect {return} // identical query already in flight; let its ACK land
            cropPacketPending=nil // a genuinely newer crop request replaces any in-flight token query; its late reply no longer matches
            requestCropPacketToken(rect);return
        }

        if embeddedBackend && embeddedSourceCrop == nil {_=refuseEmbedded("source crop adapter");return}
        if !embeddedBackend,(surfaceToolsEnabled || vrModeEnabled),surfaceDrawableReceipt()==nil {surfaceCropAwaitingDrawable=true;return}
        // Reconfiguration/poll receipts must not restart an in-flight transition.
        if cropMotionActive,rect == cropMotionTargetRect {return}
        if !embeddedBackend,Self.gorFitScriptActive {ipcCommand(MPVCommand.make(["script-message-to","gor_fit","cancel"]))}
        cancelCropMotion()
        let generation=cropMotionGeneration,source=currentFilePath,openingToken=cropPacketToken
        let from=cropPresentationRect,windowFrom=window?.frame
        cropMotionActive=true;cropMotionTargetRect=rect;cropMotionPlanning=true;cropMotionWindowTarget=nil
        let aspect=cropWindowAspect(rect)
        refitWindowForCrop(aspect:aspect)
        cropMotionPlanning=false
        let windowTo=cropMotionWindowTarget
        let usesCropPacket = !embeddedBackend && !vrModeEnabled && !surfaceToolsEnabled
        // External mpv source crop is a single final command. Lua waits for
        // source reconfiguration (or500ms) before animating only the window.
        let clock=CropMotionClock(started:ProcessInfo.processInfo.systemUptime,duration:usesCropPacket ? 0:0.42)
        @MainActor func step(_ host:PPController,_ now:Double) {
            guard host.cropMotionGeneration==generation,host.currentFilePath==source,host.cropPacketToken==openingToken else{return}
            let phase=clock.phase(now),sample=CropMotionClock.mix(from,rect,phase)
            let previous=host.cropPresentationRect
            host.cropPresentationRect=sample
            var packet:[PlayerCropSample]=[]
            let capture:((PlayerCropSample)->Void)?=usesCropPacket ? {packet.append($0)}:nil
            guard host.applyCropPresentation(sample,publish:capture) else {
                host.cropPresentationRect=previous
                host.cropRect=previous == Self.fullSourceCrop ? nil:previous
                host.cancelCropMotion();return
            }
            if let a=windowFrom,let b=windowTo {
                host.cropGeometryOwnedUntil=now+0.65
                let frame=CropMotionClock.mix(a,b,phase)
                if host.embeddedBackend {
                    guard host.embeddedCropWindow?(frame,aspect ?? 1,phase>=1)==true else {
                        host.spineUI.showMPVOSD("gorav crop window refused",force:true);host.interruptCropMotion();return
                    }
                } else if let screen=host.window?.screen ?? NSScreen.main,
                          let geom=GorOpeningFit.clampGeometry(frame:frame,screen:screen,chromeStyleMask:(NSApp.delegate as? AppDelegate)?.pictureInPictureActive == true ? .borderless:GorOpeningFit.mpvWindowMask) {
                    let sample=PlayerCropSample.window(geom,scripted:Self.gorFitScriptActive,final:phase>=1)
                    if usesCropPacket {packet.append(sample)} else {host.playbackOperations.publish(sample)}
                }
            }
            if usesCropPacket {
                // A script-message queue is not atomic with a preceding native property.
                // Run source + window updates inside one validated Lua callback, unlock first.
                if Self.gorFitScriptActive {
                    guard let prepared=PlayerFitProtocol.packet(packet,scripted:true,token:openingToken,source:source,intent:host.cropPacketIntentGen,motion:generation,sequence:&host.cropPacketSampleSequence,final:phase>=1),
                          let crop=prepared.crop,let openingToken else{host.cancelCropMotion();return}
                    let sequence=host.cropPacketSampleSequence,intent=host.cropPacketIntentGen
                    if phase>=1 {
                        host.cropPacketFinal=(openingToken,source,intent,generation,sequence,crop,rect)
                        host.cropPacketAcceptance="awaiting"
                        host.cropReceiptGate.beginFinal(host.cropReceiptKey,now:ProcessInfo.processInfo.systemUptime)
                        host.cropWindowMotion.arm(token:openingToken,path:source,intent:intent,motion:generation,sequence:sequence,now:ProcessInfo.processInfo.systemUptime)
                        DispatchQueue.main.asyncAfter(deadline:.now()+CropReceiptGate.receiptDeadline) { [weak host] in
                            guard let host,host.cropPacketFinal?.sequence==sequence,host.cropPacketFinal?.motion==generation,host.cropPacketAcceptance=="awaiting" else{return}
                            host.cropPacketAcceptance="receipt-missing"
                            if host.noteCropReceiptMissed(resendLimit:PPController.receiptMissingResendLimit) {host.scheduleReceiptMissingRecovery()}
                            host.cropDetector.resetLastFile() // remove only the settled-success latch, no immediate scan
                            host.showCropDetectOSD("crop not confirmed: receiver receipt missing")
                            print("[crop-receipt] final command acceptance unresolved; intent retained intent=\(intent) motion=\(generation) sequence=\(sequence) resends=\(host.cropCommandRecoveryAttempts)")   // pairs with the script's "crop-packet drop" line of the same sequence
                        }
                    }
                    host.playbackOperations.deliver(prepared,generation:generation,final:phase>=1)
                } else if let prepared=PlayerFitProtocol.packet(packet,scripted:false,token:openingToken,source:source,intent:host.cropPacketIntentGen,motion:generation,sequence:&host.cropPacketSampleSequence,final:phase>=1) {
                    host.playbackOperations.deliver(prepared,generation:generation,final:phase>=1)
                }
            }
            if phase>=1 {
                host.cropMotionTimer?.invalidate();host.cropMotionTimer=nil;host.cropMotionActive=false
                // A refit refused while the motion ran is replayed once now (latest aspect only).
                if let pending=host.pendingMotionRefitAspect {host.pendingMotionRefitAspect=nil;host.refitWindowForCrop(aspect:pending)}
            }
            // Final layout must resolve the settled accessor even if the property
            // tuple arrived during interpolation and will not change on the next poll.
            host.appliedVideoFrame = .zero;host.appliedVideoFrameWindowSize = .zero
            host.applyVideoFrame(bounds:host.bounds)
            if phase>=1 {
                host.reconcileCropPropertyWindow()
                if !(usesCropPacket && Self.gorFitScriptActive),host.cropPacketIntent?.path==source,host.cropPacketIntent?.rect==rect {host.cropPacketIntent=nil}
                if !host.usesCropCommandReceipts,!host.embeddedBackend,let aspect,let delegate=NSApp.delegate as? AppDelegate,delegate.pictureInPictureActive {
                    delegate.refitPictureInPicture(aspect:aspect)
                }
            }
        }
        step(self,clock.started)
        guard cropMotionActive else{return}
        let timer=Timer(timeInterval:1.0/60,repeats:true) { [weak self] _ in
            guard let self else{return}
            guard self.cropMotionGeneration==generation else{return}
            guard self.currentFilePath==source else {self.cancelCropMotion();return}
            MainThreadDiag.time("cropMotionTimer") { MainActor.assumeIsolated {step(self,ProcessInfo.processInfo.systemUptime)} }
        }
        cropMotionTimer=timer;RunLoop.main.add(timer,forMode:.common)
    }
    /// Real invalidation of the desired crop: user/lifecycle paths only.
    func dropCropPacketIntent() {
        if !embeddedBackend,!vrModeEnabled,!surfaceToolsEnabled,Self.gorFitScriptActive {
            // Never let the next explicit reset reuse the token this fence is about to revoke.
            cropPacketToken=nil
            playbackOperations.fenceCropIntent()
        }
        cropPacketFinal=nil;cropPacketAcceptance="unresolved"
        cropWindowMotion.clear()
        cropPacketPending=nil;cropPacketIntent=nil;cropPacketIntentGen &+= 1
    }
    func cancelCropMotion() {
        cropWindowRecoveryTicket &+= 1;cropWindowRecoveryKey=nil
        // The window request (deferredWindowRefitAspect) is not crop motion state: a crop motion that is cancelled must not take the
        // window request with it (owner log 2026-12-03 03:08: 3D off on a 4:3 film, the refit waited behind the geometry-transition
        // gate, the 2D crop re-detect cancelled the motion, the request was gone and the window stayed 819x305). File changes clear it
        // in their own resets (beginMediaTransition, resetCropForOpening, the embedded source change).
        cropLayoutReadback=nil;cropWindowIssuedLayout=nil
        cropPacketFinal=nil;cropWindowMotion.clear()
        if cropMotionActive,!embeddedBackend,Self.gorFitScriptActive {ipcCommand(MPVCommand.make(["script-message-to","gor_fit","cancel"]))}
        cropMotionGeneration &+= 1
        playbackOperations.resetCrop(cropMotionGeneration)
        cropMotionTimer?.invalidate();cropMotionTimer=nil
        cropMotionActive=false;cropMotionPlanning=false;cropMotionWindowTarget=nil;cropMotionTargetRect=nil;pendingMotionRefitAspect=nil
    }
    func stopEmbeddedCropWork() {stopCropFreshFollowthrough();dropCropPacketIntent();cancelCropMotion();cropDetector.cancel()}
    func interruptCropMotion() {
        cropGeometryOwnedUntil=0
        dropCropPacketIntent() // the user took over, even if we are still waiting for a token
        guard cropMotionActive else{return}
        cropRect=cropPresentationRect == Self.fullSourceCrop ? nil:cropPresentationRect
        cancelCropMotion()
    }
    /// Set ui-sync (log 20:40, 3D off inside PiP: mpv's video-crop was empty for a moment, the UI was laid on the full 16:9
    /// picture, 881x496 inside an 881x654 window that already had the crop's shape; [CROP-VERIFY] re-sent the crop, the repair
    /// still read 16:9: "STILL DIFF"). In 2D with the file's settled crop on, the UI rectangle takes the crop's aspect when mpv
    /// has not reported one yet; it no longer falls back to the uncropped picture.
    var settledCropDisplayAspect: Double? {
        guard !vrModeEnabled, let s = settledCrop, s.path == currentFilePath, cropRect == s.rect else { return nil }
        return cropWindowAspect(s.rect)
    }
    func cropWindowAspect(_ rect:CGRect)->Double? {
        if vrModeEnabled,let source=d3CroppedEyeAspect(vr180Controller?.flatUIEyeAspect ?? stereoProjectionBaseAspect ?? nativeVideoAspect.map({$0*0.5})),
           let plan=StereoMenuGeometry.plan(sourceAspect:source,aspectOverride:stereoManualAspect,cropAspect:stereoMenuCropAspect,gap:effectiveVrGap?.value ?? 0) {
            let v=StereoMenuGeometry.viewport(plan,detected:rect,menuOwns:menuCropOwnsSelection)
            return Int(videoLayoutRotation)%180 == 0 ? v.windowAspect:1/v.windowAspect
        }
        return stereoManualAspect ?? manualMenuCropAspect ?? nativeVideoAspect.map {$0*Double(rect.width/rect.height)}
    }
    /// Each sample is applied through the real engine operation. No screenshot zoom substitute.
    func applyCropPresentation(_ rect:CGRect,publish:(@MainActor (PlayerCropSample)->Void)?=nil)->Bool {
        let send=publish ?? { [weak self] in self?.playbackOperations.publish($0) }
        if embeddedBackend {
            if let why=embeddedSourceCrop?(currentFilePath,rect) {spineUI.showMPVOSD("gorav crop refused: "+why,force:true);return false}
            guard embeddedSourceCrop != nil else{return false}
            sourceCropPropertyRequested=true
            return true
        }
        if !vrModeEnabled && !surfaceToolsEnabled {
            let w=cropDetector.sourcePixelWidth,h=cropDetector.sourcePixelHeight
            let x=Int((Double(rect.minX)*Double(w)).rounded()),y=Int((Double(rect.minY)*Double(h)).rounded())
            let cw=Int((Double(rect.width)*Double(w)).rounded()),ch=Int((Double(rect.height)*Double(h)).rounded())
            if rect == Self.fullSourceCrop {
                sourceCropPropertyRequested=false
                cropLastCommandValue=""
                send(.source(""))
                return true
            }
            guard w>0,h>0,cw>0,ch>0,CropInvariant.fits(x:x,y:y,w:cw,h:ch,srcW:Int(w),srcH:Int(h)) else{return false}
            sourceCropPropertyRequested=true
            let value="\(cw)x\(ch)+\(x)+\(y)"
            cropLastCommandValue=value
            send(.source(value))
            return true
        }
        sourceCropPropertyRequested=false
        send(.source(""))
        if vrModeEnabled {
            vr180Controller?.clearMeasuredEyeAspect();refreshStereoMenuGeometry(force:true)
            return true
        }
        if surfaceToolsEnabled {return publishSurfaceWindowCrop(x:Double(rect.width),y:Double(rect.height),cx:Double(rect.midX),cy:Double(rect.midY))}
        return true
    }

    /// P4: one read-only vf-list query to resolve physical-filter uncertainty
    /// after a (re)connect. The launch-monotonic id correlates the reply to
    /// THIS connection by construction (never reused; written only while
    /// connected, so only an mpv on this connection can answer it).
    func sendOsdChainQuery() {
        guard Self.osdQueryIdRange.contains(nextOsdQueryId) else { pendingOsdChainQueryId = nil; return }   // exhausted: refuse, the chain stays uncertain (landed bound)
        let id = nextOsdQueryId
        nextOsdQueryId += 1
        pendingOsdChainQueryId = id
        chainQueryGen = osdMutationGen
        persistentConnection.write(GorCropPlan.queryCommand(id: id))
    }

    /// P4: the chain readback proves the LOGICAL filter chain at processing
    /// time, not physical pixels. It clears uncertainty only on a verified
    /// match of the current phase; anything else stays uncertain (landed
    /// bound), and a reply to anything but the latest minted id is ignored.
    func noteOsdChainReply(id: Int, ok: Bool, data: Any?, arrival: UInt64) {
        guard id == pendingOsdChainQueryId, chainQueryGen == osdMutationGen else { return }
        pendingOsdChainQueryId = nil
        guard ok else { return }
        switch cropMPV.phase {
        case .active(let f):
            guard GorCropPlan.verify(vfList: data, expected: f) else { return }
            filterMayExist = true
        case .idle:
            guard !GorCropPlan.isPresent(vfList: data) else { return }
            filterMayExist = false
        default:
            return
        }
        osdFilterUncertain = false
        osdAcceptFloor = max(osdAcceptFloor, arrival)
        latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
    }

    /// P4: GorCrop reply handling with physical-state bookkeeping. The ONLY
    /// clearing events for margins uncertainty:
    /// - entering .active (GorFit's own verify+confirm - its strongest signal);
    /// - the correlated ok reply to the latest resetForNewFile removal
    ///   (request_id match is the documented correlation mechanism);
    /// - a tracked removal completing ok (.removing -> .idle).
    /// Each also raises the acceptance floor to that reply's socket arrival.
    func noteGorCropReply(id: Int, ok: Bool, data: Any?, arrival: UInt64) {
        var wasActive = false
        if case .active = cropMPV.phase { wasActive = true }
        var wasRemoving = false
        if case .removing = cropMPV.phase { wasRemoving = true }
        var wasProbing = false
        if case .probing = cropMPV.phase { wasProbing = true }
        runCropActions(cropMPV.reply(id: id, ok: ok, data: data))
        var nowActive = false
        if case .active = cropMPV.phase { nowActive = true }
        var nowRemoving = false
        if case .removing = cropMPV.phase { nowRemoving = true }
        var nowProbing = false
        if case .probing = cropMPV.phase { nowProbing = true }
        // A flow or removal that STARTS under the current generation inherits
        // it (covers flows started by settle() from a coalesced request).
        if nowProbing, !wasProbing { activeFlowGen = osdMutationGen }
        if nowRemoving, !wasRemoving { removingGen = osdMutationGen }
        // Every clearing additionally requires its captured generation to
        // still be current: a reply about an older mutation can never clear
        // uncertainty a LATER send created (R1).
        if nowActive, !wasActive, activeFlowGen == osdMutationGen {
            filterMayExist = true
            osdFilterUncertain = false
            osdAcceptFloor = max(osdAcceptFloor, arrival)
            latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
        }
        if ok, id == cropMPV.lastResetRemovalId, resetRemovalGen == osdMutationGen {
            filterMayExist = false
            osdFilterUncertain = false
            osdAcceptFloor = max(osdAcceptFloor, arrival)
            latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
        }
        if ok, wasRemoving, case .idle = cropMPV.phase, removingGen == osdMutationGen {
            filterMayExist = false
            osdFilterUncertain = false
            osdAcceptFloor = max(osdAcceptFloor, arrival)
            latestOsdDims = nil; latestOsdEpoch = nil;surfaceDrawableSnapshot=nil
        }
    }

    /// P4 (card 713), scope B: accept mpv's reported rendered-picture rect ONLY
    /// from the observed osd-dimensions stream, when its socket arrival order
    /// (PollEngine Meta - arrival order, not physical causality) postdates
    /// every geometry transition signal and the latest filter barrier, the
    /// filter state is certain, the socket is live, and the property is
    /// available. Any doubt keeps the landed bound.
    func acceptOsdDims(results: [String: Any], meta: PollEngine.Meta) {
        // Block 180: env-gated rejection trace so the self-test capture shows
        // exactly which guard refuses acceptance (change-gated, main queue).
        func reject(_ why: String) {
            GeomTrace.logChanged("osdAcceptReject", String(format: #"{"k":"osdAcceptReject","why":"%@"}"#, why))
        }
        guard !osdFilterUncertain else { reject("filter-uncertain"); return }
        guard persistentConnection.isConnected else { reject("socket-down"); return }
        guard osdDimsAvailable else { reject("unavailable"); return }
        guard let raw = results["osd-dimensions"] as? [String: Any] else { reject("no-feed"); return }
        var d = [String: Double]()
        for k in ["w", "h", "ml", "mr", "mt", "mb"] {
            if let n = (raw[k] as? NSNumber)?.doubleValue, n.isFinite { d[k] = n }
        }
        // Structural garbage reject only; documented dummy values that look
        // sane (mpv: VO window not created/visible) are NOT detectable this way.
        // Block 180 (architect): negative margins are ACCEPTED - under zoom the
        // rendered picture can be larger than the window. applyVideoFrame
        // intersects the rendered rect with the visible window, so the bound
        // always tracks the current picture instead of holding a stale one.
        guard d.count == 6, let w = d["w"], let h = d["h"], w > 1, h > 1,
              let ml = d["ml"], let mr = d["mr"], let mt = d["mt"], let mb = d["mb"] else { reject("garbage"); return }
        guard let oSeq = meta.keySeq["osd-dimensions"], oSeq > osdAcceptFloor, oSeq > lastAcceptedOsdSeq else { reject("stale-seq"); return }
        var predates: String? = nil
        for k in ["path", "video-params/rotate", "video-params/dw", "video-params/dh"] {
            if let s = meta.keySeq[k], oSeq <= s { predates = k; break }
        }
        if let preKey = predates { reject("predates-" + preKey); return }
        lastAcceptedOsdSeq = oSeq
        let moved = latestOsdDims.map { o in d.contains { abs($0.value - (o[$0.key] ?? .infinity)) > 1 } } ?? true
        if moved { osdLayoutSeq = oSeq }
        if moved { GeomTrace.logChanged("osdAccept", String(format: #"{"k":"osdAccept","why":"accepted","w":%.1f,"h":%.1f,"ml":%.1f,"mr":%.1f,"mt":%.1f,"mb":%.1f,"seq":%llu}"#, w, h, ml, mr, mt, mb, oSeq)) }
        latestOsdDims = d;surfaceDrawableSnapshot=(w,h)
        if surfaceCropAwaitingDrawable {surfaceCropAwaitingDrawable=false;DispatchQueue.main.async { [weak self] in guard let self else {return};if self.vrModeEnabled {self.refreshStereoMenuGeometry(force:true)} else if self.surfaceToolsEnabled {self.requestRealCrop(self.cropRect ?? CGRect(x:0,y:0,width:1,height:1))} }}
        latestOsdEpoch = (osdW: w, osdH: h, rotation: videoLayoutRotation, path: currentFilePath)
        if moved, bounds.width > 1, bounds.height > 1 {
            appliedVideoFrame = .zero
            appliedVideoFrameWindowSize = .zero
            applyVideoFrame(bounds: bounds)
        }
    }

    /// (socket down, mpv gone), so the overlay path takes over and later requests are not blocked.
    func runCropActions(_ actions: [GorCropMPV.Action]) {
        let generation = cropActionGeneration
        for action in actions {
            switch action {
            case .send(let json):
                persistentConnection.write(json)
            case .sendAfter(let json, let ms):
                DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(ms)) { [weak self] in
                    guard let self, self.cropActionGeneration == generation else { return }
                    self.persistentConnection.write(json)
                }
            case .overlayIdentity:
                appliedVideoFrame           = .zero
                appliedVideoFrameWindowSize = .zero
                applyVideoFrame(bounds: bounds)
            case .refit(let aspect):
                if vrModeEnabled { refreshStereoMenuGeometry(force:true) }
                else if menuCropOwnsSelection {refitWindowForCrop(aspect:stereoManualAspect ?? manualMenuCropAspect ?? nativeVideoAspect)}
                else { refitWindowForCrop(aspect: aspect) }
            case .refitFull:
                if let aspect=stereoManualAspect ?? manualMenuCropAspect ?? nativeVideoAspect {refitWindowForCrop(aspect:aspect);break}
                if vrModeEnabled { refreshStereoMenuGeometry(force:true) }
                else { refitWindowForCrop(aspect: nil) }
            case .failed(let why):
                print("[cropdetect] real crop: \(why)")
            case .cropAbandoned:
                // Window and video are back at the full frame: drop the UI crop too (never window-full with an
                // overlay-cropped UI), and allow ONE automatic re-measure so a transient failure can recover.
                guard let keptRect = cropRect else { break }
                // Applied-crop invariant: an automatic failure never clears the crop. Re-issue the SAME rect once.
                print(CropInvariant.keptLine("real crop abandoned"))
                applyVideoFrame(bounds: bounds)
                if cropAutoRetries < 1 {
                    cropAutoRetries += 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                        guard let self, self.cropActionGeneration == generation,
                              let r = self.cropRect, r == keptRect else { return }
                        self.requestRealCrop(r)
                    }
                }
            }
        }
        if let awaited = cropMPV.awaitedId {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
                guard let self, self.cropActionGeneration == generation else { return }
                // P4: a watchdog timeout leaves a removal un-acked (socket down
                // / mpv gone): the physical filter state is unknown from here
                // on. Absence of a feed is NOT proof retained margins are safe.
                self.osdFilterUncertain = true
                self.osdMutationGen &+= 1
                self.latestOsdDims = nil; self.latestOsdEpoch = nil
                self.runCropActions(self.cropMPV.timedOut(id: awaited))
            }
        }
    }

    /// Window follows the cropped aspect: user's width kept, centered after crop (uncrop stays anchored), shrunk
    /// to fit the usable screen on BOTH axes, written as an absolute mpv geometry like the opening fit.
    @discardableResult
    func reconcileCropPropertyWindow(settledFrame:NSRect?=nil)->Bool {
        guard usesCropCommandReceipts,!cropMotionActive,!mediaTransitionPending,
              !presentationIsQuitting,!cropDetectionStopped,manualMenuCropAspect==nil,
              let layout=cropPropertyLayout,let readback=cropLayoutReadback,
              readback.intent==cropPacketIntentGen,layout.tag==readback.tag,
              let aspect=currentOpeningPropertyAspect,aspect.isFinite,aspect>0 else{return false}
        guard cropWindowIssuedLayout?.tag != readback.tag || cropWindowIssuedLayout?.aspect != aspect else{return false}
        let delegate=NSApp.delegate as? AppDelegate
        guard delegate?.playerFullscreenState != true,delegate?.windowGeometryTransitionActive != true,
              !openingFitPending,window != nil else{return false}
        // Use the real refit caller. Property mismatch is actual geometry, not target acceptance.
        // No unscoped deferred aspect is created here: every later attempt revalidates identity.
        if cropWindowRecoveryKey?.tag != readback.tag || cropWindowRecoveryKey?.aspect != aspect {
            cropWindowRecoveryTicket &+= 1;cropWindowRecoveryKey=(readback.tag,aspect,0)
        }
        let ticket=cropWindowRecoveryTicket,tag=readback.tag,path=currentFilePath,opening=cropSourceOpening,intent=cropPacketIntentGen
        guard refitWindowForCrop(aspect:aspect,settledFrame:settledFrame,completion:{ [weak self] outcome in
            guard let self,self.cropWindowRecoveryTicket==ticket,self.currentFilePath==path,self.cropSourceOpening==opening,
                  self.cropPacketIntentGen==intent,self.cropLayoutReadback?.tag==tag else{return}
            switch outcome {
            case .landed,.alreadyEqual:break // Classified geometry receipt, never decoded-frame proof.
            case .userTakeover,.superseded:self.cropWindowRecoveryTicket &+= 1
            case .rejected,.unproven:
                guard let key=self.cropWindowRecoveryKey,key.tag==tag,key.aspect==aspect,key.attempts<3 else{return}
                self.cropWindowRecoveryKey=(tag,aspect,key.attempts+1)
                DispatchQueue.main.asyncAfter(deadline:.now()+[0.5,1.0,2.0][key.attempts]) { [weak self] in
                    guard let self,self.cropWindowRecoveryTicket==ticket,self.currentFilePath==path,
                          self.cropSourceOpening==opening,self.cropPacketIntentGen==intent,self.cropLayoutReadback?.tag==tag else{return}
                    self.cropWindowIssuedLayout=nil
                    self.reconcileCropPropertyWindow()
                }
            }
        }) else{return false}
        cropWindowIssuedLayout=(readback.tag,aspect)
        return true
    }
    func noteUserWindowGeometry(frame: NSRect) {
        guard !cropGeometryTransitionActive else{return}
        guard (NSApp.delegate as? AppDelegate)?.windowGeometryTransitionActive != true else { return }
        // The refit anchor is a window-mode size (set crop-handover-mpv, owner 2026-12-04 01:58, Il Dono): after two fullscreen
        // round trips, blink off refit the 1003x727 window to 1763x1280, the screen height. The refit keeps the anchor's width
        // and the anchor had taken a fullscreen-sized receipt (2048 wide at 4:3 -> clamped to 1763x1280; no window-mode frame
        // of this session was that wide). A frame that covers the whole screen, or any frame while mpv reports fullscreen, is
        // never the user's window size.
        if (NSApp.delegate as? AppDelegate)?.playerFullscreenState == true { return }
        if let s = window?.screen ?? NSScreen.main, frame.width >= s.frame.width - 1, frame.height >= s.frame.height - 1 { return }
        cropWindowRecoveryTicket &+= 1
        windowRefitAnchorFrame = frame
    }
    @discardableResult
    func finishFullscreenGeometryTransition(frame: NSRect) -> Bool {
        if reconcileCropPropertyWindow(settledFrame:frame) {return true}
        guard let aspect = deferredWindowRefitAspect else { return false }
        deferredWindowRefitAspect = nil
        refitWindowForCrop(aspect: aspect, settledFrame: frame)
        return true
    }
    // (a) crop/fit evidence (owner 22:41): one bounded encoder per player; rows go to the existing
    // bounded DiagSessionSink, never a new file. Repeated gate refusals aggregate into a counter
    // per gate; a row is emitted on the 1st, 2nd, 4th, 8th... refusal so a stuck gate reads as a
    // count, not as thousands of lines. Both the counter keys (a fixed gate-name set) and the
    // emission schedule (log-spaced) are bounded; the encoder caps rows and bytes on top.

    /// Log-spaced emission schedule for repeated gate refusals (pure; Linux-harness pinned).
    static func cropFitGateEmits(_ count: Int) -> Bool { count > 0 && (count & (count - 1)) == 0 }

    /// Landing row assembly (pure; Linux-harness pinned against the real encoder verdict).
    /// Window-frame aspects are compared on both sides, so identical chrome cancels in the ratio.
    static func cropFitLandingNumbers(physicallyMatched: Bool, target t: GorFitRect, observed o: GorFitRect?) -> (numbers: [String: Double], reason: String) {
        var n: [String: Double] = ["target_x": t.x, "target_y": t.y, "target_w": t.w, "target_h": t.h,
                                   "target_aspect": t.h > 0 ? t.w / t.h : 0, "tolerance": 0.005,
                                   "observed": physicallyMatched ? 1 : 0, "matched": physicallyMatched ? 1 : 0]
        if let o {
            n["observed_x"] = o.x; n["observed_y"] = o.y; n["observed_w"] = o.w; n["observed_h"] = o.h
            n["observed_aspect"] = o.h > 0 ? o.w / o.h : 0
        }
        return (n, physicallyMatched ? "landed" : "unproven")
    }

    func emitCropFit(_ stage: CropFitEvidenceEncoder.Stage, numbers: [String: Double] = [:], reason: String = "none") {
        let event = CropFitEvidenceEncoder.Event(stage: stage,
            utcMilliseconds: Int64(Date().timeIntervalSince1970 * 1000),
            monotonicSeconds: ProcessInfo.processInfo.systemUptime, numbers: numbers, reason: reason)
        let identity = CropFitEvidenceEncoder.Identity(
            player: PlayerSessionContext.shared?.rawRoot.lastPathComponent ?? "main",
            window: max(1, window?.windowNumber ?? 1), load: cropFitLoad, scan: cropFitScan)
        if let data = cropFitEvidence.encode(event, identity: identity) { _ = DiagSessionSink.append(data) }
    }

    /// New owner load: the evidence identity advances and the per-load gate counters reset.
    func noteCropFitLoad() {
        cropFitLoad &+= 1
        cropFitScan = 0
        cropFitGateCounts.removeAll(keepingCapacity: true)
    }

    func noteRefitGate(_ gate: String) {
        let n = (cropFitGateCounts[gate] ?? 0) + 1
        cropFitGateCounts[gate] = n
        if Self.cropFitGateEmits(n) { emitCropFit(.fitGated, numbers: ["gate": Double(n)], reason: gate) }
    }

    func emitCropFitLanding(outcome: GorGeometryOutcome, target: GorFitRect, observed: GorFitRect?) {
        let r = Self.cropFitLandingNumbers(physicallyMatched: outcome == .landed, target: target, observed: observed)
        emitCropFit(.landing, numbers: r.numbers, reason: r.reason)
    }

    @discardableResult
    func refitWindowForCrop(aspect: Double?, settledFrame: NSRect? = nil,completion:((GorGeometryOutcome)->Void)?=nil) -> Bool {
        emitCropFit(.requested, numbers: ["target_aspect": aspect ?? appliedSourceCropAspect ?? 0])
        if cropMotionActive && !cropMotionPlanning { pendingMotionRefitAspect = aspect ?? appliedSourceCropAspect; noteRefitGate("crop-motion"); return false }
        if cropRect != nil { print(CropInvariant.transitionLine("window refit", crop: cropRect, display: (videoDisplayW, videoDisplayH))) }
        var a = aspect ?? appliedSourceCropAspect ?? (videoDisplayH > 0 ? videoDisplayW / videoDisplayH : 0)
        // Set fit-hold (owner 2026-12-05 20:09: "in PiP and on the way back from PiP with 3D on, a tendency to go back to the default
        // aspect ratio ... black strips at the top and bottom"; log 19:24, 3D off after a PiP round trip: the settled crop went back on and
        // the window landed 1003x745 (1.3462), then one more refit at 1.7777, the full 16:9 picture, landed 1003x564: black bands
        // above and below, and PiP in 2D afterwards was shaped 16:9). That refit was the tail of the 3D-off reset (clear the crop,
        // refit to the whole picture) arriving after the crop was back. In 2D, with the file's settled crop on and no aspect chosen
        // from a menu, a refit is to the crop's window aspect: any other aspect is a stale request and is turned into the crop's
        // (logged). A crop that is not applied, a menu aspect or a 3D window are not touched.
        if !vrModeEnabled, !menuCropOwnsSelection, stereoManualAspect == nil, manualMenuCropAspect == nil,
           let s = settledCrop, s.path == currentFilePath, cropRect == s.rect,
           let want = cropWindowAspect(s.rect), want > 0, a > 0, abs(a - want) / want > 0.02 {
            print("[CROP-SETTLED] window refit at \(String(format: "%.4f", a)) is not the settled crop's \(String(format: "%.4f", want)): stale request, refit to the crop")
            a = want
        }
        guard a > 0 else { noteRefitGate("no-aspect"); return false }
        if mediaTransitionPending {deferredWindowRefitAspect=a;noteRefitGate("media-transition");return false}
        if (NSApp.delegate as? AppDelegate)?.windowGeometryTransitionActive == true {
            deferredWindowRefitAspect = a
            noteRefitGate("geometry-transition")
            return false
        }
        if let delegate=NSApp.delegate as? AppDelegate,delegate.pictureInPictureActive {
            if cropMotionPlanning,let win=window,let screen=win.screen ?? NSScreen.main {
                cropMotionWindowTarget=PlayerPictureInPicture.croppedFrame(current:win.frame,screen:screen.frame,aspect:a)
            } else {delegate.refitPictureInPicture(aspect:a,completion:completion)}
            return true
        }
        guard let win = window else { noteRefitGate("no-window"); return false };if openingFitPending { deferredWindowRefitAspect = a; noteRefitGate("opening-fit"); return false }
        deferredWindowRefitAspect = nil
        let f = settledFrame ?? win.frame
        let receiptScreen = settledFrame.flatMap { f in NSScreen.screens.max {
            let a = $0.frame.intersection(f), b = $1.frame.intersection(f)
            return (a.isNull ? 0 : a.width*a.height) < (b.isNull ? 0 : b.width*b.height)
        } }
        guard let screen = receiptScreen ?? win.screen ?? NSScreen.main else { noteRefitGate("no-screen"); return false }
        let vf = screen.visibleFrame
        let probe = NSWindow.frameRect(forContentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                                       styleMask: GorOpeningFit.mpvWindowMask)
        // Keep the user's width across format round-trips. A portrait fit may shrink to screen height;
        // that derived narrow width must not become the next landscape proposal.
        if windowRefitAnchorFrame == nil { windowRefitAnchorFrame = f }
        let width = windowRefitAnchorFrame?.width ?? f.width
        guard let r = GorCropPlan.refitFrame(
                frame: GorFitRect(x: f.minX, y: f.minY, w: width, h: f.height),
                aspect: a, chromeW: probe.width - 100, chromeH: probe.height - 100,
                avail: GorFitRect(x: vf.minX, y: vf.minY, w: vf.width, h: vf.height)) else { noteRefitGate("plan-nil"); return false }
        // A committed crop centers on the same screen; uncrop keeps its old anchor.
        let target = NSRect(x: aspect != nil ? vf.midX - r.w / 2 : r.x,
                            y: aspect != nil ? vf.midY - r.h / 2 : r.y,
                            width: r.w, height: r.h)
        if cropMotionPlanning {cropMotionWindowTarget=target;return true}
        if embeddedBackend {return embeddedCropWindow?(target,a,true)==true}
        if target.isAlmostEqual(to:f,epsilon:1.5) {
            let lr = Self.cropFitLandingNumbers(physicallyMatched: true, target: GorFitRect(x: target.minX, y: target.minY, w: target.width, h: target.height), observed: GorFitRect(x: f.minX, y: f.minY, w: f.width, h: f.height))
            emitCropFit(.landing, numbers: lr.numbers, reason: "already-equal")
            completion?(.alreadyEqual);return true
        }
        guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen) else{noteRefitGate("clamp-nil");return false}
        emitCropFit(.fitTarget, numbers: ["target_x": target.minX, "target_y": target.minY, "target_w": target.width, "target_h": target.height, "target_aspect": a])
        if let delegate = NSApp.delegate as? AppDelegate {
            // Same fence as the clamp: our own refit receipt is not mistaken for a user resize, and a user drag
            // during it is not swallowed (landing unproven -> re-evaluation).
            delegate.issueFencedGeometry(geom, before: f, target: target,completion:completion)
        } else {
            sendGeometryUntracked(geom)
            completion?(.unproven)
        }
        return true
    }

    func transitionCrop(_ transition: CropTransition, confidence: Double = 1.0, manual: Bool = false) {
        let cooledDown = manual ||
            Date().timeIntervalSince(lastCropTransitionAt) >= Self.cropTransitionCooldown
        if cropRect != nil { print(CropInvariant.transitionLine("transition \(transition) manual=\(manual)", crop: cropRect, display: (videoDisplayW, videoDisplayH))) }
        func suppress(_ reason: String) {
            print("[cropdetect] \(reason) — crop state unchanged")
            // Never lock the file into a suppressed state: the next dims
            // change re-measures and the transition can land then.
            cropDetector.resetLastFile()
        }
        switch transition {
        case .reset:
            queuedManualCrop=nil
            vr180Controller?.clearMeasuredEyeAspect()
            // A reset forgets crop history: the next file's first crop
            // applies instantly, never blocked by the last file's cooldown.
            cropRect = nil
            manualMenuCropAspect=nil
            cropAutoRetries = 0
            lastCropTransitionAt = .distantPast
            if filterMayExist { osdFilterUncertain = true; osdMutationGen &+= 1 }   // P4: removal may be pending
            sourceCropPropertyRequested=false
            requestRealCrop(Self.fullSourceCrop,automatic:!manual,newIntent:true)
            if !embeddedBackend {runCropActions(cropMPV.clear())}
            if case .removing = cropMPV.phase { removingGen = osdMutationGen }   // P4/R1
        case .apply(let rect):
            // Identical crop already applied: re-applying it only flashes the re-rect, so return early (199al / 199ai.1).
            if cropRect == rect { if manual || ((cropFreshMeasurementRequired || cropMayRedriveIdenticalTarget) && cropMayAutomaticallyReplaceTarget(rect)) {requestRealCrop(rect,automatic:!manual,measured:true,newIntent:true);cropFreshMeasurementRequired=false};return }
            guard cropRect == nil else { return }
            guard manual || cropMayAutomaticallyReplaceTarget(rect) else {suppress(CropInvariant.keptLine("auto apply after unresolved reset"));return}
            guard cooledDown else { suppress("apply suppressed by anti-flap cooldown"); return }
            cropRect = rect
            lastCropTransitionAt = Date()
            print("[cropdetect] target planned: \(rect.debugDescription)")
            cropFreshMeasurementRequired=false
            requestRealCrop(rect,automatic:!manual,measured:true,newIntent:true)
        case .revert:
            guard cropRect != nil else { return }
            vr180Controller?.clearMeasuredEyeAspect()
            guard CropInvariant.mayChange(manual: manual) else { suppress(CropInvariant.keptLine("auto revert")); return }
            guard cooledDown else { suppress("revert suppressed by anti-flap cooldown"); return }
            cropRect = nil
            lastCropTransitionAt = Date()
            print("[cropdetect] crop reverted to default")
            if filterMayExist { osdFilterUncertain = true; osdMutationGen &+= 1 }   // P4: removal may be pending
            sourceCropPropertyRequested=false
            requestRealCrop(Self.fullSourceCrop,automatic:!manual,measured:true,newIntent:true)
            if !embeddedBackend {runCropActions(cropMPV.clear())}
            if case .removing = cropMPV.phase { removingGen = osdMutationGen }   // P4/R1
        case .reRect(let rect):
            guard let current = cropRect else { return }
            if sameCrop(current, rect) {
                if manual || ((cropFreshMeasurementRequired || cropMayRedriveIdenticalTarget) && cropMayAutomaticallyReplaceTarget(rect)) {
                    cropFreshMeasurementRequired=false
                    let previousFilter = cropMPV.displayedFilter
                    // Set ui-transition-hold: an automatic re-drive of the SAME crop sends the applied target (current), not the
                    // slightly different new measurement (log 23:54: mpv got 232/1456 while the target stayed 234/1454; on the next
                    // crop write the window refitted to the other one). A manual Redetect still sends what it measured.
                    requestRealCrop(manual ? rect : current,automatic:!manual,measured:true,newIntent:true)  // explicit Redetect re-triggers the physical chain, not only UI crop
                    if let filter = previousFilter { refitWindowForCrop(aspect:GorCropPlan.effectiveAspect(filter)) }
                    appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
                    applyVideoFrame(bounds:bounds)
                }
                return
            }
            // A later measurement may always widen the applied crop (less crop); automatic narrowing stays
            // blocked and keeps the applied crop, and a manual reRect is unchanged.
            let widensAppliedCrop = cropMayAutomaticallyReplaceTarget(rect)
            guard CropInvariant.mayChange(manual: manual) || widensAppliedCrop else { suppress(CropInvariant.keptLine("auto re-rect")); return }
            guard cooledDown else { suppress("re-rect suppressed by anti-flap cooldown"); return }
            cropRect = rect
            lastCropTransitionAt = Date()
            print("[cropdetect] target updated: \(rect.debugDescription)")
            cropFreshMeasurementRequired=false
            requestRealCrop(rect,automatic:!manual,measured:true,newIntent:true)
        }
        appliedVideoFrame           = .zero
        appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds: bounds)
    }

    func clearStereoMenuCrop(refit: Bool = true) {
        guard stereoMenuCropAspect != nil else { return }
        stereoMenuCropAspect = nil
        if refit { refreshStereoMenuGeometry(force:true) }
    }
    func restoreStereoMenuFrame(eyeAspect: Double? = nil) {
        stereoRestorePending = true
        stereoMenuOriginalFrame = nil
        // A historical size may have the previous mode's aspect. Use the same current-content
        // refit path as aspect/crop changes, including fullscreen transition deferral.
        // Leaving a packed stereo mode refits to ONE eye (the picture plain 2D shows), never the packed frame.
        // Music mode: the window goes back to the cover's own aspect through reconcileMusicWindow (the refit below never sizes the
        // music window, and the poll repeats the reconcile until it holds, so a gate that is closed now only delays it).
        if isMusicMode { musicStereoPairAspect = nil; musicCoverReturnPending = true; stereoRestorePending = false; reconcileMusicWindow(); return }
        refitWindowForCrop(aspect: eyeAspect ?? nativeVideoAspect)
    }
    func resetCrop() {
        clearOwnedCropFromMenu()
    }

    func reDetectCrop() {
        guard !presentationIsQuitting else{return}
        cropDetectionStopped=false
        rejectedCropRetryAvailable=true;cropPacketTokenAttempts=0
        cropReceiptGate.explicitRestart(cropReceiptKey)   // an explicit detect opens a new attempt for this load
        if embeddedBackend && embeddedSourceCrop == nil {_=refuseEmbedded("source crop adapter");return}
        refreshCropSourcePacking()
        menuCropOwnsSelection=false;manualMenuCropAspect=nil; stereoRestorePending = false
        if cropDetector.isPending, cropDetector.hasScanProgress {
            if !manualRedetectInFlight {
                queuedManualCrop=(currentFilePath,cropSourceOpening,cropMeasurementEpoch,cropDetector.retryToken)
            }
            showCropDetectOSD(manualRedetectInFlight ? "crop detect: manual measurement already running" : "crop detect: manual pass queued after current measurement")
            return
        }
        queuedManualCrop=nil
        guard !currentFilePath.hasPrefix("http://localhost") || CropDetector.isWTPlayback(currentFilePath) else {
            print("[cropdetect] unknown localhost source — skipping reDetect")
            return
        }
        // Keep the current crop displayed while re-measuring: one decisive
        // result per click, no uncrop bounce.
        manualRedetectInFlight = true
        cropDetector.cancel()
        cropDetector.resetLastFile()
        cropDetector.detect(
            filePath:         currentFilePath,
            videoW:           videoDisplayW,
            videoH:           videoDisplayH,
            fallbackDuration: duration,
            manualPriority:   true
        )
    }

    func cancelCropDetection() {
        queuedManualCrop=nil
        stopCropFreshFollowthrough()
        manualRedetectInFlight = false
        cropDetector.cancel()
    }

    /// Transient on-screen text through mpv's own OSD, so crop-detect
    /// feedback is visible over the video no matter where the spine UI is.
    func showCropDetectOSD(_ text: String) {
        if embeddedBackend {spineUI.showMPVOSD(text,force:true);return}
        let escaped = text
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        ipcCommand("{\"command\":[\"show-text\",\"\(escaped)\",2500]}")
    }

    // MARK: - Layout

    override func layout() {
        super.layout()
        // A changed video frame already relaid out both panels before refreshing mirrors.
        // Preserve the fallback for unchanged/degenerate geometry and AppKit-only layout.
        if !applyVideoFrame(bounds: bounds) {
            musicModeController?.relayout()
            iptvModeController?.relayout()
        }
    }

    // MARK: - Brightness
    func setBrightness(_ value: Float) { brightness.setUserBrightness(value) }

    func fadeToOriginalBrightnessForQuit(completion: @escaping () -> Void) {
        brightness.quitFade(completion: completion)
    }

    func restoreOriginalBrightnessForQuitDeadline() {
        brightness.restoreForQuitDeadline()
    }

    // MARK: - Auto-hide

    func setupAutoHide() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.mouseMoved, .leftMouseDragged, .leftMouseDown, .scrollWheel]
        ) { [weak self] e in
            self?.wakeUI()
            return e
        }
    }

    override func scrollWheel(with event: NSEvent) {
        if spineUI.scrollTrackDropdownIfNeeded(with:event) {wakeUI();return}
        if vrModeEnabled {
            vr180Controller?.sendVRLookNudge(deltaX: event.scrollingDeltaX, deltaY: event.scrollingDeltaY)
            wakeUI()
            return
        }

        // Photon HUD scrolls only while the pointer hovers its rows and the
        // content overflows; otherwise the event keeps the old routing, so
        // the two-finger subtitle-position scroll stays untouched outside
        // the HUD.
        if spineUI.scrollPhotonHUDIfNeeded(with: event, in: self) {
            wakeUI()
            return
        }

        subtitleView.scrollWheel(with: event)

        wakeUI()

    }

    override func magnify(with event: NSEvent) {
        guard vrModeEnabled else {
            super.magnify(with: event)
            return
        }
        let dFov = event.magnification * VR180Controller.vrFovDegPerMagnifyUnit
        vr180Controller?.sendVRFovNudge(deltaFovDegrees: dFov)
        wakeUI()
    }

    override func rotate(with event:NSEvent) {
        guard vrModeEnabled else {super.rotate(with:event);return}
        vr180Controller?.sendVRLookNudge(deltaX:0,deltaY:0,deltaRollDegrees:Double(event.rotation))
        wakeUI()
    }

    /// Owner 2026-12-07 12:43: in 2D->3D the camera pip's right-eye copy must NOT fade with the controls (the left pip does not). The root layer
    /// is never faded now; each mirror layer fades itself, except the pip's copy unless camera menu > "camera pip hides with ui" is on.
    func setVRMirrorChromeOpacity(_ opacity: Float, duration: CFTimeInterval) {
        let key = "chromeOpacity"
        vrChromeFactor = opacity
        vrControlMirrorRoot.removeAnimation(forKey: key)
        vrControlMirrorRoot.opacity = 1
        for (index, mirror) in vrControlMirrorLayers.enumerated() {
            mirror.removeAnimation(forKey: key)
            if index == vrPipMirrorIndex && !CameraPip.hidesWithUI { mirror.opacity = vrMirrorOpacity(Float(mirror.opacity), index: index); continue }
            let fromOpacity = mirror.presentation()?.opacity ?? mirror.opacity
            guard duration > 0, !mirror.isHidden else { continue }
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.fromValue = fromOpacity
            animation.toValue = opacity
            animation.duration = duration
            animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            mirror.add(animation, forKey: key)
        }
    }
    /// A mirror layer's opacity: the source's own alpha chain times the chrome fade; the pip's copy ignores the fade unless it hides with the ui.
    func vrMirrorOpacity(_ alpha: Float, index: Int) -> Float {
        (index == vrPipMirrorIndex && !CameraPip.hidesWithUI) ? alpha : alpha * vrChromeFactor
    }

    func wakeUI() {
        if spineUI.alphaValue < 1 {
            setVRMirrorChromeOpacity(1.0, duration: 0.2)
            ThreeDCornerTuneView.shared.setChromeAlpha(1.0, duration: 0.2)
            CameraPip.shared.setChromeAlpha(1.0, duration: 0.2)
            NSAnimationContext.runAnimationGroup {
                $0.duration = 0.2
                self.spineUI.animator().alphaValue   = 1.0
                self.sidebarUI.animator().alphaValue = 1.0
                self.musicPanel?.animator().alphaValue = 1.0   // music panel follows the chrome (owner 2026-12-02 01:13)
                self.iptvPanel?.setChromeAlpha(1.0, animated: true)
                (NSApp.delegate as? AppDelegate)?.magnetBrowser?.panel.setChromeAlpha(1.0, animated: true)
            }
        }
        if spineUI.alphaValue >= 1 {
            ThreeDCornerTuneView.shared.setChromeAlpha(1.0, duration: 0)
            iptvPanel?.setChromeAlpha(1.0)
            musicPanel?.alphaValue = 1.0
            (NSApp.delegate as? AppDelegate)?.magnetBrowser?.panel.setChromeAlpha(1.0)
        }
        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in self?.hideUI() }
    }

    /// The controls' rest fade (the 2.5 s timer above), callable directly: the hand-gesture lock closes with it
    /// (set hand-gestures). Same body the timer ran before.
    func hideUI() {
        hideTimer?.invalidate(); hideTimer = nil
        setVRMirrorChromeOpacity(0.0, duration: 0.5)
        ThreeDCornerTuneView.shared.setChromeAlpha(0.0, duration: 0.5)
        CameraPip.shared.setChromeAlpha(0.0, duration: 0.5)
        NSAnimationContext.runAnimationGroup {
            $0.duration = 0.5
            self.spineUI.animator().alphaValue   = 0.0
            self.sidebarUI.animator().alphaValue = 0.0
            // Music panel hides with the sidebar and spine when the mouse rests (owner 2026-12-02 01:13); not while its search field is being typed in.
            if let p = self.musicPanel, !p.isHidden,
               !((self.window?.firstResponder as? NSView)?.isDescendant(of: p) ?? false) { p.animator().alphaValue = 0.0 }
            self.iptvPanel?.setChromeAlpha(0.0, animated: true)
            (NSApp.delegate as? AppDelegate)?.magnetBrowser?.panel.setChromeAlpha(0.0, animated: true)
        }
        spineUI.clearMPVOSD(animated: true)
    }

    func checkCursorHide() {
        var isDialogOpen = false
        if let keyWindow = NSApp.keyWindow {
            isDialogOpen = keyWindow.isKind(of: NSPanel.self)
        }
        // A window frame lives in global screen coordinates and keeps its
        // value when the window is carried onto another Space. Geometric
        // containment alone therefore also matched the same rectangle on
        // whatever desktop is active: the cursor vanished over the player's
        // old position with no player on that Space. Only a window that is
        // visible on the active Space may own cursor hiding (same gate as
        // the drag/drop path in Controller/Input.swift).
        let win = window
        let windowUsable = win != nil && win!.isVisible && win!.isOnActiveSpace
        let mouseInWindow = win != nil && win!.frame.contains(NSEvent.mouseLocation)

        switch Self.cursorHideDecision(dialogOpen: isDialogOpen,
                                       windowUsable: windowUsable,
                                       mouseInWindow: mouseInWindow,
                                       timeSinceLastMove: inputController?.timeSinceLastMouseMove ?? 0,
                                       hidden: cursorHidden) {
        case .hide:
            CGDisplayHideCursor(CGMainDisplayID()); cursorHidden = true
        case .show:
            CGDisplayShowCursor(CGMainDisplayID()); cursorHidden = false
        case .keep:
            break
        }
    }

    enum CursorHideDecision { case hide, show, keep }

    /// Pure hide/show decision, extracted for platform-independent testing.
    /// Hide only while the pointer rests over a usable (visible, active-Space)
    /// player window; every other state shows a hidden cursor exactly once.
    static func cursorHideDecision(dialogOpen: Bool,
                                   windowUsable: Bool,
                                   mouseInWindow: Bool,
                                   timeSinceLastMove: TimeInterval,
                                   hidden: Bool) -> CursorHideDecision {
        guard !dialogOpen, windowUsable, mouseInWindow else {
            return hidden ? .show : .keep
        }
        if timeSinceLastMove > 1.5, !hidden { return .hide }
        if timeSinceLastMove <= 1.5, hidden { return .show }
        return .keep
    }

    // MARK: - Mouse events

    // First click while another app's window had focus: the borderless overlay window is the one under the cursor, and an
    // NSView refuses the activating click by default (acceptsFirstMouse is false), so AppKit used the first click only to
    // activate and the click never reached gor; a second click was needed. Accept it, and make sure gor really is the
    // active app with this window key and the player (not a text field) as first responder. Nothing is forced when a
    // sheet or modal window is up, and an editing text control keeps its focus. Click, drag and double-click handling is
    // the same code as before and now also runs for the first click.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func claimFocusForClick() {
        guard let w = window, w.attachedSheet == nil, NSApp.modalWindow == nil else { return }
        if !NSApp.isActive { NSApp.activate(ignoringOtherApps: true) }
        // An open input panel owns the key window: a player click keeps its action but no
        // longer tears key (and the search field's first responder) away from the panel.
        guard PanelKeyOwnership.shared.mayKeyPlayerWindow() else { return }
        if !w.isKeyWindow { w.makeKeyAndOrderFront(nil) }
        if let r = w.firstResponder, r !== self, !(r is NSText), !(r is NSTextView), !(r is NSControl) {
            w.makeFirstResponder(self)
        }
    }

    override func mouseDown(with event: NSEvent) {
        claimFocusForClick()
        let handled = inputController?.handleMouseDown(with: event) ?? false
        if !handled { super.mouseDown(with: event) }
    }

    override func mouseDragged(with event: NSEvent) {
        inputController?.handleMouseDragged(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        inputController?.handleMouseUp(with: event)
        super.mouseUp(with: event)
    }

    override func mouseEntered(with event: NSEvent) {
        inputController?.handleMouseEntered(with: event)
        super.mouseEntered(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        inputController?.handleMouseExited(with: event)
        spineUI.handleExternalMouseExited()
        super.mouseExited(with: event)
    }

    override func mouseMoved(with event: NSEvent) {
        inputController?.handleMouseMoved(with: event)
        spineUI.handleExternalMouseMoved(with: event)
        super.mouseMoved(with: event)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        trackingAreas.forEach { removeTrackingArea($0) }

        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
            owner: self, userInfo: nil
        ))
    }

    // MARK: - Keyboard

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        if inputController?.handleViewKeyDown(event) != true {
            super.keyDown(with: event)
        }
    }


    // MARK: - Video frame calculation
    // I27: sole writer of spineUI/sidebarUI/subtitleView frames.
    @discardableResult
    func applyVideoFrame(bounds: CGRect) -> Bool {
        // Native view frames and their free-standing HUD/OSD layers land in one
        // transaction. Otherwise CALayer geometry eases behind the moving UI.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let winW = bounds.width
        let winH = bounds.height
        guard winW > 1, winH > 1 else { return false }
        GeomTrace.log("applyVideoFrame", "win=\(Int(winW))x\(Int(winH)) applied=\(Int(appliedVideoFrameWindowSize.width))x\(Int(appliedVideoFrameWindowSize.height)) fs=\(mpvFullscreen)")

        if appliedVideoFrame != .zero,
           abs(appliedVideoFrameWindowSize.width  - winW) > 2 ||
           abs(appliedVideoFrameWindowSize.height - winH) > 2 {
            appliedVideoFrame           = .zero
            appliedVideoFrameWindowSize = .zero
        }

        let displayRect: CGRect
        if vrModeEnabled || committedFilmFrame != nil {
            // MAIN projection fills the drawable, independent of the encoded SBS aspect.
            displayRect = CGRect(x: 0, y: 0, width: winW, height: winH)
        } else if videoDisplayW > 0, videoDisplayH > 0 {
            // gor 514 real crop: while mpv shows a verified crop, the displayed picture IS the cropped aspect.
            // Music mode (owner 2026-12-03 16:20: film -> music mode showed a square window with a 16:9 UI again; owner same day:
            // in fullscreen the cover was stretched over the screen). Designed rule: in the music window mpv's picture fills the
            // window (keepaspect no) and the window takes the cover's aspect, so the UI frame IS the window, whatever the film left
            // behind in the crop and aspect state; in fullscreen the cover keeps its own aspect (keepaspect yes while fullscreen,
            // musicFullscreenAspectLock) and the UI frame is the cover inside the screen, like a film frame.
            let musicFullscreen = (NSApp.delegate as? AppDelegate)?.playerFullscreenState == true
            let musicAR: Double? = isMusicMode ? (musicFullscreen ? (musicCoverAspect ?? Double(winW) / Double(winH)) : Double(winW) / Double(winH)) : nil
            let videoAR = musicAR ?? stereoManualAspect ?? manualMenuCropAspect ?? nativePresentedCropAspect ?? cropMPV.displayedFilter.map {
                let aspect = GorCropPlan.effectiveAspect($0)
                return Self.rotatedAspect(width: aspect, height: 1, rotation: videoLayoutRotation) ?? aspect
            } ?? settledCropDisplayAspect ?? videoLayoutAspect ?? (videoDisplayW / videoDisplayH)   // set ui-sync: the settled crop before the full picture
            let winAR   = Double(winW) / Double(winH)

            if videoAR > winAR + 0.02 {
                let h = (winW / CGFloat(videoAR)).rounded()
                let y = ((winH - h) / 2).rounded()
                displayRect = CGRect(x: 0, y: y, width: winW, height: h)
            } else if winAR > videoAR + 0.02 {
                let w = (winH * CGFloat(videoAR)).rounded()
                let x = ((winW - w) / 2).rounded()
                displayRect = CGRect(x: x, y: 0, width: w, height: winH)
            } else {
                displayRect = CGRect(x: 0, y: 0, width: winW, height: winH)
            }
        } else {
            displayRect = CGRect(x: 0, y: 0, width: winW, height: winH)
        }


        let target: CGRect
        if !vrModeEnabled, !cropMPV.overlayIsIdentity, !sourceCropPropertyRequested, let sourceCrop = visualCropRect, sourceCrop.width > 0.1, sourceCrop.height > 0.1 {
            let cr = Self.rotatedCropRect(sourceCrop, rotation: videoLayoutRotation)
            let dX = displayRect.minX + cr.minX * displayRect.width
            let dW = cr.width * displayRect.width

            let bottomBandRatio = 1.0 - cr.minY - cr.height
            let dY = displayRect.minY + bottomBandRatio * displayRect.height
            let dH = cr.height * displayRect.height

            target = CGRect(x: dX.rounded(), y: dY.rounded(),
                            width: dW.rounded(), height: dH.rounded())
        } else {
            target = displayRect
        }

        let roundedTarget = CGRect(x: round(target.minX), y: round(target.minY),
                                   width: round(target.width), height: round(target.height))
        guard !roundedTarget.isAlmostEqual(to: appliedVideoFrame, epsilon: 2.0) else { return false }
        appliedVideoFrame           = roundedTarget
        appliedVideoFrameWindowSize = CGSize(width: winW, height: winH)
        // The photon HUD bounds itself to this rect (horizontal crop edge and
        // vertical room); keep it in sync whenever the target is recomputed.
        // P4 (card 713) + block 180 (architect): the bound is mpv's
        // actually-rendered picture rect INTERSECTED with the visible window.
        // Negative margins are accepted, so the rendered rect tracks zoom and
        // pan; the intersection clamps it to what is actually visible. Bounds
        // are never kept stale: when accepted osd dims exist they win, and
        // only a missing/uncertain/degenerate feed falls back to the current
        // frame's target.
        // v8 overlay-crop mapped branch (cropRect set, overlay non-identity):
        // the crop fractions are mapped into the ACCEPTED rendered rect with
        // the same arithmetic as the target mapping (rotatedCropRect +
        // bottom-band flip), clamped to the view.
        var hudBounds = roundedTarget
        var hudBoundsSource = "target"
        // Block 180: change-gated skip-reason trace for the bound source.
        func osdBranchSkip() {
            let why: String
            if osdFilterUncertain { why = "filter-uncertain" }
            else if !persistentConnection.isConnected { why = "socket-down" }
            else if !osdDimsAvailable { why = "unavailable" }
            else if latestOsdDims == nil || latestOsdEpoch == nil { why = "no-accepted" }
            else if let ep = latestOsdEpoch {
                if abs(ep.osdW - Double(winW)) > 2 || abs(ep.osdH - Double(winH)) > 2 { why = "epoch-window" }
                else if ep.rotation != videoLayoutRotation { why = "epoch-rotation" }
                else if ep.path != currentFilePath { why = "epoch-path" }
                else { why = "dims-shape" }
            } else { why = "unknown" }
            GeomTrace.logChanged("osdBranch", String(format: #"{"k":"osdBranch","why":"%@"}"#, why))
        }
        if !vrModeEnabled, !osdFilterUncertain, persistentConnection.isConnected, osdDimsAvailable,
           let od = latestOsdDims, let ep = latestOsdEpoch,
           abs(ep.osdW - Double(winW)) <= 2, abs(ep.osdH - Double(winH)) <= 2,
           ep.rotation == videoLayoutRotation, ep.path == currentFilePath,
           let ow = od["w"], let oh = od["h"], ow > 1, oh > 1,
           let ml = od["ml"], let mr = od["mr"], let mt = od["mt"], let mb = od["mb"] {
            let sx = winW / CGFloat(ow)
            let sy = winH / CGFloat(oh)
            let x0 = max(0, CGFloat(ml) * sx)
            let x1 = min(winW, CGFloat(ow - mr) * sx)
            let y0 = max(0, CGFloat(mb) * sy)           // mpv top-left origin -> view bottom-left
            let y1 = min(winH, CGFloat(oh - mt) * sy)
            if x1 - x0 > 1, y1 - y0 > 1 {
                let rendered = CGRect(x: x0.rounded(), y: y0.rounded(),
                                      width: (x1 - x0).rounded(), height: (y1 - y0).rounded())
                if sourceCropPropertyRequested || cropMPV.overlayIsIdentity || cropRect == nil {
                    // rendered is already intersected with the visible window
                    // (max(0)/min(win) above): the block 180 bound.
                    hudBounds = rendered
                    hudBoundsSource = "osd-floor"
                } else if let sourceCrop = cropRect, sourceCrop.width > 0.1, sourceCrop.height > 0.1,
                          !rendered.isAlmostEqual(to: displayRect, epsilon: 1.0) {
                    // v8 mapped branch: map the crop fractions into the accepted
                    // rendered rect with the SAME arithmetic as the target mapping
                    // (rotatedCropRect + bottom-band flip), clamped to the view.
                    let cr = Self.rotatedCropRect(sourceCrop, rotation: videoLayoutRotation)
                    let mX = rendered.minX + cr.minX * rendered.width
                    let mW = cr.width * rendered.width
                    let bottomBandRatio = 1.0 - cr.minY - cr.height
                    let mY = rendered.minY + bottomBandRatio * rendered.height
                    let mH = cr.height * rendered.height
                    let mapped = CGRect(x: mX.rounded(), y: mY.rounded(),
                                        width: mW.rounded(), height: mH.rounded())
                        .intersection(CGRect(x: 0, y: 0, width: winW, height: winH))
                    if !mapped.isNull, mapped.width > 1, mapped.height > 1 {
                        hudBounds = mapped
                        hudBoundsSource = "osd-mapped"
                    }
                }
            } else {
                osdBranchSkip()
            }
        } else {
            osdBranchSkip()
        }
        // Block 180 3d / 181: in VR the chrome (HUD/OSD/spine/subtitles) is
        // drawn once inside the LEFT eye's band and mirrored into the right
        // eye by replicator layers. chromeBounds = hudBounds clipped to the
        // left-eye band; the band edges mirror vr180-look.lua
        // (half_gap = gap * 0.25 around 0.5). Outside VR chromeBounds ==
        // hudBounds and every replicator keeps instanceCount 1.
        var chromeBounds = hudBounds
        var vrEyeShift: CGFloat = 0
        let vrGap = vrModeEnabled ? effectiveVrGap : nil
        // No sourced gap value: do not replicate - single instance, loud
        // gsrc=none trace, the v2 leg FAILS instead of accepting a fallback.
        let vrReplicating = committedFilmFrame.map {($0["instances"] ?? 1)>1} ?? (vrModeEnabled && vrGap != nil && displayRect.width > 1)
        if vrReplicating, let gap = vrGap?.value {
            let halfGap = gap * 0.25
            let leftEndX   = displayRect.minX + (0.5 - halfGap) * displayRect.width
            let rightStart = (0.5 + halfGap) * displayRect.width
            let band = CGRect(x: displayRect.minX, y: hudBounds.minY,
                              width: leftEndX - displayRect.minX, height: hudBounds.height)
            let clipped = hudBounds.intersection(band)
            if !clipped.isNull, clipped.width > 1 { chromeBounds = flatEyeContentBounds(clipped) }
            vrEyeShift = rightStart
        }
        if committedFilmFrame?["layout"] == 1 || committedFilmFrame?["layout"] == 2 {vrEyeShift=0}
        if let frame=committedFilmFrame {
            let fw=CGFloat(frame["frameW"]!)*winW,fh=CGFloat(frame["frameH"]!)*winH
            chromeBounds=CGRect(x:CGFloat(frame["baseX"]!)*winW-fw/2,y:(1-CGFloat(frame["baseY"]!))*winH-fh/2,width:fw,height:fh)
        } else if let fallback=missingFlatFilmBounds(in:bounds) {
            chromeBounds=fallback
        }
        visiblePictureBounds=chromeBounds
        // Every chrome surface is confined to the cropped film frame. Spine,
        // sidebar and the 3D tune overlay share this rect in 2D, SBS and tilt.
        // Owner 2026-12-16 04:37: landscape, the UI width pins at the pad and the height grows with zoom;
        // once the frame runs past the window the overlay stops inside its own pad. The pad is not computed
        // here - it is chromePad inside the box (Style.swift:473) - so this only shapes the box; at a
        // non-zero rotation the growth fades with the angle (owner 2026-12-16 19:01) and the rect is back
        // on the launch fit at 90 degrees. SBS: the chrome lives inside the left eye's band, so the box is that band.
        // The box carries its ORIGIN, not only its size. In SBS the chrome lives in the left eye's band, and
        // a size alone cannot say where that band starts: the clamp centred the overlay on the film's midX -
        // the eye boundary - so the right half of it sat in the other eye's band (2026-12-16).
        // SBS: the box is the whole bounds, not the left eye's band. The per-eye mapping is the replicator's
        // own (vrEyeShift = rightStart, PPController-Crop.swift:1318, applied at :1371 and :1397), and zoom must not
        // re-derive it: a band-wide box shrank the launch overlay from 2048 to 1017.6.
        // A3 (owner 2026-12-14): the rail the chrome is laid into is the picture bounded by the window it is
        // drawn in - the window content rect in window mode, the screen in fullscreen. The rail still follows
        // the picture, and it can never leave the window (owner 22:50, session 20261214-225046-95a5: with the
        // screen as the only clip, a zoomed window clipped the UI while the check said inside=yes).
        // The scale keeps its own ceiling (chromeScaleCeiling).
        let isFullscreen = (NSApp.delegate as? AppDelegate)?.playerFullscreenState == true
        // Block 2502h: the ceiling is the SCREEN - visibleFrame in window mode, frame in fullscreen - and never the
        // window; the rail is clamped to it and the window grows only as far as it allows.
        let screenFrame = (window?.screen ?? NSScreen.main)?.frame ?? CGRect(origin: .zero, size: bounds.size)
        let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)
        let railClip = ceilingRect.size
        var spineChromeBounds = PhotonFont.chromeRail(for: chromeBounds, screen: railClip)
        // Block 2502h: the vr180-look fov IS the 3D zoom. manual_fov is a delta in degrees on the look's 135-degree
        // base (vr180-look.lua:46, 48); the magnification is tan(67.5)/tan(fov/2) (PhotonFont.vrFovScale). Only the
        // height is scaled, and only up to the screen ceiling.
        let fovScale = PhotonFont.vrFovScale(manualFov: vrManualFov)
        if fovScale > 1.0001 {
            let h = min(spineChromeBounds.height * fovScale, ceilingRect.height)
            spineChromeBounds = CGRect(x: spineChromeBounds.minX, y: spineChromeBounds.midY - h / 2,
                                       width: spineChromeBounds.width, height: h)
        }
        // Owner 2026-12-16 (the overflowing frame): the surface fits the frame-and-screen intersection first, then the screen
        // area, corners touching the edges - a UI that stops at the window edge while the picture is zoomed past it is the
        // complaint. The window grows DOWNWARD, top edge and width untouched, only as far as the screen allows, and only in
        // the 3D case. uiClip on the [wire] line measures whether the rect ended up inside the grown view.
        if committedFilmFrame != nil, let win = window {
            let need = spineChromeBounds.maxY - bounds.maxY
            // Block 2502h: the window grows only as far as the screen allows; the ceiling is a height, the frame
            // already carries the title bar.
            let cap = max(0, ceilingRect.height - win.frame.height)
            let growTotal = min(need, cap)
            let vis = (win.screen ?? NSScreen.main)?.visibleFrame ?? win.frame
            let down = min(growTotal, max(0, win.frame.minY - vis.minY))
            let up = min(growTotal - down, max(0, vis.maxY - win.frame.maxY))
            if down > 0.5 || up > 0.5 {
                var f = win.frame
                f.origin.y -= down
                f.size.height += down + up
                win.setFrame(f, display: true)
            }
        }
        // Block 2502d: the rail ported from e5158b9 has no state to get out of step, so one line names the four
        // numbers the acceptance reads: the picture, the box it was clipped to, the rail and the layout scale.
        GeomTrace.logChanged("zoomRail", String(format: "[3D-ZOOM-RAIL] fullscreen=%d picture=%.1f,%.1f,%.1fx%.1f railClip=%.1fx%.1f rail=%.1f,%.1f,%.1fx%.1f layoutScale=%.6f",
            isFullscreen ? 1 : 0,
            Double(chromeBounds.minX), Double(chromeBounds.minY), Double(chromeBounds.width), Double(chromeBounds.height),
            Double(railClip.width), Double(railClip.height),
            Double(spineChromeBounds.minX), Double(spineChromeBounds.minY),
            Double(spineChromeBounds.width), Double(spineChromeBounds.height),
            Double(PhotonFont.chromeLayoutScale(for: spineChromeBounds))))
        controlChromeBounds = spineChromeBounds
        // Local chrome layout only: derive from the pre-tilt film rail.
        // Delivery film snapshot still owns pose/fit and applies tilt/zoom once.
        PhotonFont.setChromeLayoutScale(PhotonFont.chromeLayoutScale(for: spineChromeBounds))
        // The two numbers the golden cannot see anywhere else (capture.swift.txt): the applied scale and pad.
        GeomTrace.logChanged("padGolden", String(
            format: "[PAD-GOLDEN] scale=%.6f chromePad=%.4f pad=%.2f designPad=%.2f "
                  + "frame=%.2f,%.2f,%.2fx%.2f overlay=%.2f,%.2f,%.2fx%.2f",
            Double(PhotonFont.chromeLayoutScale(for: ChromeGeometry.launchFit(chromeBounds, in: bounds))), Double(PhotonFont.chromePad),
            Double(PhotonFont.pad), Double(PhotonFont.designPad),
            Double(chromeBounds.minX), Double(chromeBounds.minY),
            Double(chromeBounds.width), Double(chromeBounds.height),
            Double(spineChromeBounds.minX), Double(spineChromeBounds.minY),
            Double(spineChromeBounds.width), Double(spineChromeBounds.height)))
        spineUI.hudCropBounds      = visiblePictureBounds
        GeomTrace.logChanged("hudCropBounds", String(format: #"{"k":"hudCropBounds","r":[%.0f,%.0f,%.0f,%.0f],"disp":[%.0f,%.0f,%.0f,%.0f],"rot":%.0f,"vw":%.0f,"vh":%.0f,"win":[%.0f,%.0f],"osdSeq":%llu,"src":"%@","chrome":[%.0f,%.0f,%.0f,%.0f]}"#,
            hudBounds.minX, hudBounds.minY, hudBounds.width, hudBounds.height,
            displayRect.minX, displayRect.minY, displayRect.width, displayRect.height,
            videoLayoutRotation, videoDisplayW, videoDisplayH, winW, winH, osdLayoutSeq, hudBoundsSource,
            chromeBounds.minX, chromeBounds.minY, chromeBounds.width, chromeBounds.height))
        // Per-eye clip: while replicating, the container is masked to the
        // left eye's band so overflow cannot bleed across the physical gap;
        // otherwise the mask is removed - identical to pre-180d parenting.
        if let hostLayer = layer {
            vrChromeReplicator.frame = hostLayer.bounds
            vrChromeContainer.frame  = hostLayer.bounds
            updateUIChromeClip(hostLayer: hostLayer, rect: spineChromeBounds, eyeShift: vrEyeShift, replicating: vrReplicating)
            if vrChromeMask.backgroundColor == nil { vrChromeMask.backgroundColor = NSColor.black.cgColor }
            vrChromeMask.frame = spineChromeBounds
            if vrReplicating {
                vrChromeContainer.mask = vrChromeMask
            } else {
                vrChromeContainer.mask = nil
            }
        }
        vrChromeReplicator.instanceCount = vrReplicating ? 2 : 1
        let pixelScale=window?.backingScaleFactor ?? 1
        let eyePixels=max(0,chromeBounds.width*pixelScale)
        let factor=ThreeDSubtitleDepth.dial(vr180Controller?.subtitleDepthPoints ?? 1)
        let legacyDepth=StereoDepth.placeDepth(disparityPX:-Double(eyePixels)*0.004*factor,
            distanceMM:vr180Controller?.depthDistanceMM,mmPerPX:VRDistance.mmPerPx(),swapEyes:swapEyes)
        let fraction=ThreeDSubtitleDepth.subtitleFraction(base:0.004*factor,width:Double(eyePixels),event:subtitleView.depthEvent,now:ProcessInfo.processInfo.systemUptime)
        let subDepth=ThreeDSubtitleDepth.experimentalOn ? StereoDepth.placeDepth(disparityPX:-Double(eyePixels)*fraction,distanceMM:vr180Controller?.depthDistanceMM,mmPerPX:VRDistance.mmPerPx(),swapEyes:swapEyes) : legacyDepth
        let uiDepth=legacyDepth // F never moves controls or the saved subtitle dial.
        let sharedPreview=(committedFilmFrame?["layout"] ?? 0)==1 || (committedFilmFrame?["layout"] ?? 0)==2
        let subLeft=vrReplicating ? CGFloat(subDepth.left)/pixelScale : 0
        let subRight=vrReplicating ? CGFloat(subDepth.right)/pixelScale : 0
        let uiLeft=vrReplicating && !sharedPreview ? CGFloat(uiDepth.left)/pixelScale : 0
        let uiRight=vrReplicating && !sharedPreview ? CGFloat(uiDepth.right)/pixelScale : 0
        trackedUICenter=NSPoint(x:controlChromeBounds.midX,y:controlChromeBounds.midY); trackedUILeftOffset=uiLeft
        if abs(trackedUIRoll)<1e-10 { // Layout must not expose an untilted intermediate frame.
            vrChromeContainer.sublayerTransform=CATransform3DMakeTranslation(uiLeft,0,0)
            vrChromeReplicator.instanceTransform=CATransform3DMakeTranslation(vrEyeShift+uiRight-uiLeft,0,0)
        }
        let vrDialSigned = subRight-subLeft
        vrControlMirrorOn = vrReplicating
        vrControlMirrorShift = vrEyeShift+uiRight-uiLeft
        vrControlSourceOffset=uiLeft
        vrControlMirrorClip = spineChromeBounds.offsetBy(dx: vrEyeShift, dy: 0)
        spineUI.setVRChrome(on: vrReplicating, shiftX: vrEyeShift, leftOffset:uiLeft, rightOffset:uiRight)
        // Subtitles stay inside the cropped film frame (chromeBounds is the committed film rect,
        // and subtitleView.frame is set to it), not the whole display rect. Local coordinates.
        let subtitleFilmCanvas = committedFilmFrame != nil ? CGRect(origin:.zero,size:chromeBounds.size) : displayRect.offsetBy(dx:-chromeBounds.minX,dy:-chromeBounds.minY)
        subtitleView.setVRReplica(on: vrReplicating, shiftX: vrEyeShift, offsetX: vrDialSigned, leftOffset:subLeft,screen:subtitleFilmCanvas,overlayScreen:displayRect.offsetBy(dx:-chromeBounds.minX,dy:-chromeBounds.minY))
        // Establish the VR canvas before layout/trace on the very first entry.
        // Keep the trailing pin too: the crop alignment below resets frames.
        if vrReplicating, chromeBounds.width > 1 {
            subtitleView.frame = chromeBounds
            sidebarUI.frame = CGRect(x: spineChromeBounds.maxX - sidebarUI.sidebarWidth, y: spineChromeBounds.minY,
                                     width: sidebarUI.sidebarWidth, height: spineChromeBounds.height)
        }
        onVideoFrameApplied?(bounds, displayRect, target)
        CameraPip.shared.view?.place(reason: "film rect", animated: false)   // r2 P1: the pip follows the film's picture rectangle

        // One visible-picture authority for every chrome surface, including
        // normal zoom/pan. target/displayRect describe the unzoomed layout;
        // chromeBounds already carries accepted osd-dimensions and VR clipping.
        spineUI.frame = CGRect(x:spineChromeBounds.minX,y:spineChromeBounds.minY,
                               width:spineUI.spineWidth,height:spineChromeBounds.height)
        // Spine, sidebar and the 3D tune overlay share the same cropped film rail.
        sidebarUI.frame = CGRect(x:spineChromeBounds.maxX-sidebarUI.sidebarWidth,y:spineChromeBounds.minY,
                                 width:sidebarUI.sidebarWidth,height:spineChromeBounds.height)
        subtitleView.frame = chromeBounds
        subtitleView.setTrackedOverlayBounds(controlChromeBounds,in:self)
        // Set camera-wire-3d (owner 2026-12-06 11:49: "2d-to-3d SBS modda wireframe görünmüyor... her iki göz görüntüsüne de
        // çizilmeli"): the overlay draws over the 3D output too. In SBS it is laid into both eye bands - the left eye's
        // chrome band and the same band shifted into the right eye - like the chrome replicator mirrors the chrome; a
        // committed film frame keeps its own rectangle. The rects go over in the view's own coordinates (its frame is the
        // display rect). Known simplification: the coating does not follow the tracked-UI tilt.
        var wireEyeRects = WireEyeLayout.rects(display: displayRect, chrome: chromeBounds, eyeShift: vrEyeShift, replicating: vrReplicating, filmFrame: committedFilmFrame != nil, eyeMargin: CGFloat(liveD3Margin))
        // Block dia-20261207-1545 D2: with two instances the wire takes the shader's published per-eye rectangles exactly, no shift computed
        // here. Missing fields: the left eye only and one "[wire] eye-rect missing" line.
        if let frame = committedFilmFrame, (frame["instances"] ?? 1) > 1 {
            if let eyes = WireEyeLayout.published(frame: frame, winW: winW, winH: winH) {
                wireEyeRects = [eyes.left, eyes.right]
            } else {
                wireEyeRects = Array(wireEyeRects.prefix(1))
            }
            if let line = WireEyeLayout.eyesLine(rects: wireEyeRects, published: WireEyeLayout.published(frame: frame, winW: winW, winH: winH) != nil) { print(line) }
        }
        // Set wire-apply-changed (owner decision 2026-12-06, item 5 option A): drawRects rebuilds every wire layer on each set,
        // so the same rectangles are not written again. Same picture, less main-thread work per applied frame.
        let wireLocalRects = wireEyeRects.map { $0.offsetBy(dx: -displayRect.minX, dy: -displayRect.minY) }
        if cameraWireView.frame != displayRect { cameraWireView.frame = displayRect }
        // WL-68 (2026-12-10): in 3D the wire covers its eye band the way the camera picture does. The owner's
        // complaint (2026-12-10 tour item 8: "3D kamerada kucuk, fit yerine cover") is the fit inside a band
        // whose aspect is not the camera's: the wire shrinks to a letterboxed rectangle instead of filling.
        // 2D keeps the film-frame rule exactly as before.
        cameraWireView.coverFill = committedFilmFrame != nil || vrModeEnabled   // owner 2026-12-06 point 8: film-frame layouts cover the chrome rect; WL-68 adds 3D
        if cameraWireView.drawRects != wireLocalRects {
            cameraWireView.drawRects = wireLocalRects
            // dia-20261206-1830b C3: one wire view per player; the audit prints "[wire] views=<n> bands=<n> cleared=<n>" when the numbers change.
            WireViewAudit.audit(root: self, keep: [cameraWireView] + (CameraPip.shared.view.map { [$0.wire] } ?? []), bands: wireLocalRects.count)
        }
        if let wireLine = WireRectsLine.lineIfChanged(WireRectsLine.format(display: displayRect, chrome: chromeBounds, filmLayout: committedFilmFrame?["layout"], filmInstances: committedFilmFrame?["instances"], rects: cameraWireView.drawRects ?? [], aspect: 16.0 / 9.0, face: PoseTraceRing.shared.currentFaceBox(), wire: cameraWireView.drawnPoseBounds, ui: spineChromeBounds, zoom: (Double(chromeBounds.width / max(1, ChromeGeometry.launchFit(chromeBounds, in: bounds).width)), Double(chromeBounds.height / max(1, ChromeGeometry.launchFit(chromeBounds, in: bounds).height))), uiClip: ChromeGeometry.clipOverflow(spineChromeBounds, in: bounds))) { print(wireLine) }

        // v2: force the final geometry/layout NOW, then trace the ACTUAL
        // committed state - real child-layer unions INTERSECTED with the
        // actual clip rects, the replicators' committed translations, and
        // child counts - never recomputed stand-ins or stale pre-layout
        // frames. Replica frames are a pure function of these.
        layoutSubtreeIfNeeded()
        spineUI.layoutSubtreeIfNeeded()
        subtitleView.layoutSubtreeIfNeeded()
        CATransaction.flush()
        func rectJSON(_ r: CGRect?) -> String {
            guard let r, !r.isNull else { return "null" }
            return String(format: "[%.1f,%.1f,%.1f,%.1f]", r.minX, r.minY, r.width, r.height)
        }
        func contentUnion(_ container: CALayer, clip: CGRect?) -> (CGRect?, Int) {
            var u: CGRect? = nil
            let kids = container.sublayers ?? []
            for k in kids { u = u.map { $0.union(k.frame) } ?? k.frame }
            if let c = clip, let r = u { let i = r.intersection(c); u = i.isNull ? nil : i }
            return (u, kids.count)
        }
        let hudClip: CGRect? = vrReplicating ? chromeBounds : nil
        let hud = contentUnion(vrChromeContainer, clip: hudClip)
        let hudTx = vrChromeReplicator.instanceTransform.m41
        let spineState = spineUI.vrChromeTraceState()
        let subState = subtitleView.vrReplicaTraceState()
        let spineContent = spineState.content?.offsetBy(dx: spineUI.frame.minX, dy: spineUI.frame.minY)
        let spineClip = spineState.clip?.offsetBy(dx: spineUI.frame.minX, dy: spineUI.frame.minY)
        let subContent = subState.content?.offsetBy(dx: subtitleView.frame.minX, dy: subtitleView.frame.minY)
        let subRaw = subState.raw?.offsetBy(dx: subtitleView.frame.minX, dy: subtitleView.frame.minY)
        let subClip = subState.clip?.offsetBy(dx: subtitleView.frame.minX, dy: subtitleView.frame.minY)
        let gapV = vrGap?.value ?? 0
        let gapS = vrModeEnabled ? vrGapSourceLabel : "off"
        let hg2 = gapV * 0.25
        let eyeLRect = CGRect(x: displayRect.minX, y: displayRect.minY,
                              width: (0.5 - hg2) * displayRect.width, height: displayRect.height)
        let eyeRRect = eyeLRect.offsetBy(dx: (0.5 + hg2) * displayRect.width, dy: 0)
        let allClipped = !vrReplicating || (hudClip != nil && spineClip != nil && subClip != nil)
        GeomTrace.logChanged("vrChrome", String(format: #"{"k":"vrChrome","on":%d,"rep":%d,"gap":%.5f,"gsrc":"%@","clip":%d,"hud":%@,"hudN":%ld,"hudClip":%@,"hudTx":%.1f,"spine":%@,"spineN":%ld,"spineClip":%@,"spineTx":%.1f,"sub":%@,"subRaw":%@,"subN":%ld,"subClip":%@,"subTx":%.1f,"eyeL":%@,"eyeR":%@,"disp":%@}"#,
            vrModeEnabled ? 1 : 0, vrReplicating ? 1 : 0,
            gapV, gapS, allClipped ? 1 : 0,
            rectJSON(hud.0), hud.1, rectJSON(hudClip), hudTx,
            rectJSON(spineContent), spineState.children, rectJSON(spineClip), spineState.tx,
            rectJSON(subContent), rectJSON(subRaw), subState.children, rectJSON(subClip), subState.tx,
            rectJSON(eyeLRect), rectJSON(eyeRRect), rectJSON(displayRect)))


        // Frames above are final now. Snapshot actual NSView controls, not title-layer counts.
        spineUI.layoutSubtreeIfNeeded()
        sidebarUI.layoutSubtreeIfNeeded()
        if !videoFramePanels.isEmpty {
            videoFramePanels.removeAll { $0.view == nil }
            for entry in videoFramePanels {
                guard let view = entry.view else { continue }
                reflowVideoFramePanel(view, padL: entry.padL, padR: entry.padR, padT: entry.padT, base: visiblePictureBounds)
            }
        }
        musicModeController?.relayout()
        iptvModeController?.relayout()
        refreshVRControlMirrors()
        return true
    }

    // MARK: - OSD

    static func cleanMPVOSD(_ raw: String) -> String {
        var s = raw
        while let r = s.range(of: #"\{[^}]*\}"#, options: .regularExpression) { s.removeSubrange(r) }
        let strips = ["○", "●", "─", "━", "▶", "⏸", "⏹", "\u{25CF}", "\u{25CB}"]
        for p in strips { s = s.replacingOccurrences(of: p, with: "") }
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Native mpv and custom subtitles share the same canonical mpv properties.
    /// Read back before reflow/OSD: a successful menu click must not silently edit
    /// a renderer that is currently hidden, nor announce an unconfirmed value.
    @discardableResult
    func adjustSubtitleProperty(_ property:String,delta:Double=0,reset:Bool=false) -> Bool {
        guard ["sub-scale","sub-delay","sub-pos","audio-delay"].contains(property) else{return false}
        if embeddedBackend {return adjustEmbeddedSubtitleProperty(property,delta:delta,reset:reset)}
        if refuseEmbedded("subtitle/audio property "+property) {return false}
        let command=reset ? MPVCommand.make(["set_property",property,property == "sub-scale" ? 1 : property == "sub-pos" ? 100 : 0]) : MPVCommand.make(["add",property,delta])
        let payload=command+"\n"+MPVCommand.make(["get_property",property])
        let reply=queryMenuPayload(payload,requiringWriteSuccess:true)
        guard let value=reply["data"] as? Double,value.isFinite else{
            spineUI.showMPVOSD("subtitle control unavailable",duration:1.5,force:true);return false
        }
        if property == "sub-scale" {
            pendingSubtitleModeScale=nil
            subtitleModeScale.accept(value)
            SubtitleSizePreference.save(value,pictureInPicture:subtitleModeScale.pictureInPicture)
            if reset {subtitleView.resetSubtitleFontSize()}
            else {subtitleView.setSubtitleFontScale(value)}
        }
        if property == "sub-delay" {subtitleView.setSubtitleDelay(value)}
        if property == "sub-pos" {pendingSubtitleModePosition=nil;subtitleView.setSubtitlePosition(value,force:true)}
        let label=property == "audio-delay" ? "audio delay" : property == "sub-scale" ? "subtitle font size" : property == "sub-delay" ? "subtitle delay" : "subtitle position"
        let amount=property.hasSuffix("delay") ? String(format:"%+.1fs",value) : property == "sub-scale" ? String(format:"%.0f%%",value*100) : String(format:"%.0f%%",value)
        spineUI.showMPVOSD(label+": "+amount,duration:1.5,force:true)
        return true
    }
    // gorav: the embedded session draws subtitles in its own presenter. sub-scale is accepted
    // through that real cue presenter; sub-pos uses measured bounded cue placement.
    // Delays, position and scale are committed and
    // announced only after the session accepted them. Values are session-only.
    func acceptEmbeddedSubtitlePosition(_ percent:Double) {
        guard percent.isFinite,(0...100).contains(percent) else{return}
        embeddedSubPosition=percent
    }
    @discardableResult
    func applyEmbeddedSubtitlePosition(_ percent:Double)->Bool {
        guard percent.isFinite,(0...100).contains(percent),let apply=embeddedSubtitlePosition else{return false}
        if let reason=apply(percent) {
            spineUI.showMPVOSD("gorav unavailable: "+reason,duration:1.5,force:true);return false
        }
        embeddedSubPosition=percent
        spineUI.showMPVOSD("subtitle position: "+String(format:"%.0f%%",percent),duration:1.5,force:true)
        return true
    }
    func adjustEmbeddedSubtitleProperty(_ property:String,delta:Double,reset:Bool)->Bool {
        if property == "sub-pos" {return applyEmbeddedSubtitlePosition(reset ? 100:embeddedSubPosition+delta)}
        if property == "sub-scale" {
            let target=reset ? 1.0 : embeddedSubScale+delta
            guard target.isFinite, let apply=embeddedSubtitleScale else {
                _=refuseEmbedded("subtitle font size")
                return false
            }
            if let reason=apply(target) {
                spineUI.showMPVOSD("gorav unavailable: "+reason,duration:1.5,force:true)
                return false
            }
            embeddedSubScale=target
            spineUI.showMPVOSD("subtitle font size: "+String(format:"%.0f%%",target*100),duration:1.5,force:true)
            return true
        }
        guard property == "sub-delay" || property == "audio-delay" else {
            _=refuseEmbedded("subtitle position")
            return false
        }
        let current=property == "sub-delay" ? embeddedSubDelay : embeddedAudioDelay
        let target=reset ? 0 : current+delta
        guard let apply=embeddedDelay else {_=refuseEmbedded(property);return false}
        if let reason=apply(property,target) {
            spineUI.showMPVOSD("gorav unavailable: "+reason,duration:1.5,force:true)
            return false
        }
        if property == "sub-delay" {embeddedSubDelay=target} else {embeddedAudioDelay=target}
        spineUI.showMPVOSD((property == "sub-delay" ? "subtitle delay: " : "audio delay: ")+String(format:"%+.1fs",target),duration:1.5,force:true)
        return true
    }
    func resetSubtitles() {
        let scale=adjustSubtitleProperty("sub-scale",reset:true)
        let delay=adjustSubtitleProperty("sub-delay",reset:true)
        let position=adjustSubtitleProperty("sub-pos",reset:true)
        if scale && delay && position {spineUI.showMPVOSD("subtitles reset",duration:1.5,force:true)}
    }

    // MARK: - Track list

    /// Fresh on every native menu opening. Do not reuse the legacy dropdown cache.
    var windowMenuVideoSize:CGSize {
        let aspect:Double
        // Set fit-hold (log 19:24: PiP in 3D was shaped 3.2307 while the 3D window was 2.4465 (1003x409): black bands in PiP). The
        // 3D window is fit to the viewport of the plan with the detected crop (refreshStereoMenuGeometry); the PiP shape takes the same.
        if vrModeEnabled,let p=StereoMenuGeometry.plan(sourceAspect:d3CroppedEyeAspect(vr180Controller?.flatUIEyeAspect ?? stereoProjectionBaseAspect ?? 1) ?? 1,aspectOverride:stereoManualAspect,cropAspect:stereoMenuCropAspect,gap:effectiveVrGap?.value ?? 0) {let v=StereoMenuGeometry.viewport(p,detected:visualCropRect,menuOwns:cropMenuOwnsPresentation);aspect=Int(videoLayoutRotation) % 180 == 0 ? v.windowAspect : 1/v.windowAspect}
        else {aspect=stereoManualAspect ?? manualMenuCropAspect ?? appliedSourceCropAspect ?? cropMPV.displayedFilter.map { GorCropPlan.effectiveAspect($0) } ?? videoLayoutAspect ?? nativeVideoAspect ?? (videoDisplayH>0 ? videoDisplayW/videoDisplayH : 16.0/9.0)}
        let height=max(1,videoDisplayH)
        return CGSize(width:height*aspect,height:height)
    }

    func nativeOnTopState()->Bool? {
        if embeddedBackend {return window?.level == .floating}
        return menuQueryOperations.onTop()
    }

    func nativeTrackSnapshot() -> (path:String,tracks:[[String:Any]]) {
        if refuseEmbedded("audio/subtitle track snapshot") {return (currentFilePath,[])}
        return menuQueryOperations.tracks()
    }

    func fetchTrackList(type: String, completion: @escaping ([(id: Int, title: String)]) -> Void) {
        if embeddedBackend, let rows = embeddedTrackList?(type == "sub" ? "sub" : "audio") { completion(rows); return }
        if refuseEmbedded(type == "sub" ? "embedded subtitle track selection":"audio track selection") {completion([]);return}
        print("[fetchTrackList] type: \(type), ipcPath exists: \(FileManager.default.fileExists(atPath: ipcPath))")

        let requestedPath=currentFilePath
        guard FileManager.default.fileExists(atPath: ipcPath) else { completion([]); return }

        let json     = "{\"command\":[\"get_property\",\"track-list\"]}"
        let ipcLocal = ipcClient

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            let lines = ipcLocal.queryBatch(json)
            let obj   = IPCClient.parseFirst(lines)
            guard let list = obj["data"] as? [[String: Any]] else {
                DispatchQueue.main.async { completion([]) }
                return
            }
            let targetType = type == "sub" ? "sub" : "audio"
            let tracks: [(id: Int, title: String)] = list.compactMap { track in
                guard let tid   = track["id"]   as? Int,
                      let ttype = track["type"] as? String,
                      ttype == targetType
                else { return nil }
                let title = (track["title"] as? String)
                          ?? (track["lang"]  as? String)
                          ?? "Track \(tid)"
                return (id: tid, title: title)
            }
            DispatchQueue.main.async {
                guard self.currentFilePath==requestedPath else {completion([]);return}
                completion(tracks)
            }
        }
    }

    // MARK: - Commands

    /// gor 514 v5: geometry write through the persistent connection so mpv's reply (request_id) reaches
    /// onLine. Returns false when the connection is down (caller falls back to the untracked write).
    var persistentConnectionUp: Bool { persistentConnection.isConnected }

    /// True only when gor-fit.lua is installed in the seeded scripts folder (set at mpv launch).
    static var gorFitScriptActive = false

    /// Every gor-initiated window frame goes through here. With gor-fit.lua it is an eased 140 ms move
    /// (script-message "animate"); without it, the old direct geometry write.
    static func geometryCommandJSON(_ geom: String, requestId: Int?) -> String {
        let rid = requestId.map { ",\"request_id\":\($0)" } ?? ""
        if gorFitScriptActive {
            return "{\"command\":[\"script-message-to\",\"gor_fit\",\"animate\",\"\(geom)\"]\(rid)}"
        }
        return "{\"command\":[\"set_property\",\"geometry\",\"\(geom)\"]\(rid)}"
    }

    /// The accepted active load identity (PollEngine's LoadIdentityGate), or nil when none is current.
    func activeLoadIdentity() -> (session: String, opening: UInt64, path: String)? { pollEngine.activeLoadIdentity() }
    /// Fired on main when an identity becomes active; listeners re-read activeLoadIdentity() and revalidate.
    func onActiveLoadIdentity(_ handler: @escaping () -> Void) { pollEngine.onActiveIdentity = handler }
    /// B7: the ONE atomic source snapshot, backed ONLY by the PollEngine LoadIdentityGate identity.
    /// pending == true means no accepted identity: refuse. Equality of (session, opening, path)
    /// across the send is the stale-reply check.
    struct SourceSnapshot {
        let pending: Bool
        let session: String?
        let opening: UInt64?
        let path: String?
    }
    func sourceSnapshot() -> SourceSnapshot {
        guard let id = pollEngine.activeLoadIdentity() else {
            return SourceSnapshot(pending: true, session: nil, opening: nil, path: nil)
        }
        return SourceSnapshot(pending: false, session: id.session, opening: id.opening, path: id.path)
    }
    /// The accepted load identity and the producer's published load receipt (v12m) in one queue-coherent read
    /// (PollEngine owns the queue): the consumer latch's input for the look capture's caller fence. A nil receipt
    /// means no v12m peer or nothing published for this load: explicit unknown, never a freshness claim.
    func acceptedLoadAndReceipt() -> (identity: SourceSnapshot, receipt: PhotonProducerReceipt?)? {
        guard let p = pollEngine.acceptedLoadAndReceipt() else { return nil }
        return (SourceSnapshot(pending: false, session: p.session, opening: p.opening, path: p.path), p.receipt)
    }
    /// The accepted load state with the connection epoch, read inline when already on the owner queue, sync otherwise. Callers label their own events with it at the moment they ask.
    func exportOwnerSnapshot() -> ExportOwnerSnapshot? { pollEngine.exportOwnerSnapshot() }
    /// Hands a verified look pin to the lease on the connection queue. The label was captured by the caller BEFORE the hop and is carried unchanged: if the owner moved meanwhile, the lease rejects it.
    func exportNotePin(_ pin: String, runId: String, capturedAt s: ExportOwnerSnapshot) {
        persistentConnection.workQueue.async { [weak self] in self?.exportWire.notePin(pin, runId: runId, capturedAt: s) }
    }
    /// The export panel's encoder state for a planned job: the typed provider/plan mapping lives in Picture
    /// (ExportRunConstruction.encoderState); this adapter only answers the provider's availability for THIS
    /// job's route without handing the caller a backend or its factory. The Start-time construction recheck stays.
    func exportEncoderState(for job: ExportJob) -> ExportEncoderState {
        ExportRunConstruction.encoderState(for: job, providerAvailability: { Self.exportProviderAvailability(for: job) })
    }
    /// The panel's typed capability read (Lane E seam, ruling 2026-11-26 + Lane A amendment): I/O-free and
    /// non-blocking. The composition root's bound source answers from its off-main-computed cached snapshot;
    /// before the root installs one, the unbound default built from live cell state (a lock-protected bool, no I/O).
    func exportCapabilitySnapshot() -> ExportCapability {
        exportCapabilitySource?.cachedSnapshot ?? UnboundExportCapability(providerAssigned: exportStartProviderCell.value != nil).cachedSnapshot
    }
#if canImport(gorencode)
    /// The provider availability read: the backend is created by the typed factory for this job's plan, queried
    /// and dropped here (never opened, so nothing to close); it is never handed out.
    static func exportProviderAvailability(for job: ExportJob) -> ExportBackendAvailability? {
        ExportRunConstruction.libavBackend(for: job).availability
    }
#else
    /// No provider module compiled in: the typed mapping's .notConnected leg.
    static func exportProviderAvailability(for job: ExportJob) -> ExportBackendAvailability? { nil }
#endif
    func cancelFitAnimation() {
        interruptCropMotion()
        guard !embeddedBackend,Self.gorFitScriptActive else { return }
        ipcCommand(MPVCommand.make(["script-message-to", "gor_fit", "cancel"]))
    }

    func sendGeometryUntracked(_ geom: String) {
        ipcCommand(Self.geometryCommandJSON(geom, requestId: nil))
    }

    /// Screen metrics for gor-fit.lua (usable size, backing scale, window chrome), pushed as mpv user-data so the
    /// next file is sized from the screen the window is on. Same inputs the old opening fit used.
    /// Per player: another player's last push is never this player's fallback.
    func pushFitMetrics() {
        guard Self.gorFitScriptActive, let value = GorOpeningFit.fitMetricsString(screen: window?.screen ?? NSScreen.main, separator: ",") else { return }
        fitInputs.setMetrics(value)
        if let win=window,let screen=win.screen ?? NSScreen.main,
           let anchor=GorOpeningFit.clampGeometry(frame:win.frame,screen:screen) {
            fitInputs.setAnchor(anchor)
            playbackOperations.fitAnchor(anchor)
        }
        ipcCommand(MPVCommand.make(["set_property", "user-data/gor/fit", value]))
    }

    func sendTrackedGeometry(_ geom: String, requestId: Int) -> Bool {
        guard persistentConnection.isConnected else { return false }
        // true = the tracked line provably entered the wire (an ACK can come); false = fall back now.
        return persistentConnection.writeAdmitted(Self.geometryCommandJSON(geom, requestId: requestId))
    }

    /// r before playback (owner order 2026-11-15): jump to a random playlist
    /// entry so the selection starts playing; a no-op without a playlist.
    /// playlist-count is queried synchronously (0.3 s cap, same pattern as
    /// refreshEffectiveGap); the draw uses the shared crypto source.
    func randomPlaylistEntry() {
        let lines = ipcClient.queryBatch(#"{"command":["get_property","playlist-count"]}"#, timeout: 0.3)
        for line in lines {
            guard let data = line.data(using: .utf8),
                  let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  reply["error"] as? String == "success",
                  let n = reply["data"] as? Int, n > 1,
                  let index = ArchiveRandom.shared.chooseIndex(count: n) else { continue }
            ipcCommand(#"{"command":["set_property","playlist-pos",\#(index)]}"#)
            return
        }
    }

    func ipcCommand(_ json: String) {
        if embeddedBackend {embeddedCommand?(json);return}
        var continuousPose=false,continuousLids=false
        if let data=json.data(using:.utf8),let object=try? JSONSerialization.jsonObject(with:data) as? [String:Any],
           let command=object["command"] as? [Any],let name=command.first as? String {
            if name == "stop" {beginMediaTransition()}
            if name == "loadfile",command.count>1,let path=command[1] as? String,
               Self.isReplacingLoadfile(command),
               !ThreeDRecognitionBridge.internalMedia(path),
               !(ThreeDRecognitionBridge.internalMedia(currentFilePath) && path==sourceFilmPath) {
                // An appended file must not fence the one playing now; only a replacing loadfile transitions.
                beginMediaTransition()
                pushLiveFitAnchor()
            }
            if ["stop","loadfile","quit","quit-watch-later"].contains(name) {
                // Only a replacing loadfile retires the file that is playing; an appended one leaves the
                // active file's camera/dimming/WT/pose state alone (start-file handles it when it begins).
                let retiresActive = name != "loadfile" || Self.isReplacingLoadfile(command)
                if retiresActive {
                    if name == "quit" || name == "quit-watch-later" {ipcClient.closeLatestPose()}
                    else {ipcClient.cancelLatestPose()}
                    sendWTPlaybackEvent(name)
                    cameraFileGeneration &+= 1
                    ambientPlaybackFileEnded = true
                    setCameraPlaybackActive(false)
                }
            }
            if name == "script-message-to",command.count>2,command[1] as? String == "vr180_look" {
                continuousPose = command[2] as? String == "vr180-look-set-orientation" && object["request_id"] == nil
                continuousLids = command[2] as? String == "vr180-look-set-lids"
                let poseBarrier = command[2] as? String == "vr180-look-full-fit" || (command[2] as? String == "vr180-look-set-orientation" && object["request_id"] != nil)
                if poseBarrier || (command[2] as? String == "vr180-look-set-enabled" && command.count>3 && command[3] as? String == "false") {ipcClient.cancelLatestPose()}
            }
        }
        // Pause intent wins even before the first playing poll is delivered.
        // Both the local key monitor and the view fallback use this path.
        if let data = json.data(using: .utf8),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let command = object["command"] as? [Any], command.count >= 2,
           let name = command[0] as? String, let target = command[1] as? String {
            if (["cycle","set","set_property"].contains(name) && target=="pause") ||
               (name=="keypress" && ["SPACE","PLAYPAUSE"].contains(target)) {
                // Any explicit pause-state command wins over the automatic closed-eyes pause,
                // including a repeated manual pause=true that generates no property change.
                persistentConnection.write(#"{"command":["script-message-to","vr180_look","vr180-look-manual-playback"]}"#)
            }
            if (name == "cycle" && target == "pause" && !isPlaying) ||
               ((name == "set" || name == "set_property") && target == "pause" &&
                command.count > 2 && (command[2] as? Bool == false || command[2] as? String == "no")) {
                cameraPauseIntentPending = false
            }
            if (name == "cycle" && target == "pause" && isPlaying) ||
               ((name == "set" || name == "set_property") && target == "pause" &&
                command.count > 2 && (command[2] as? Bool == true || command[2] as? String == "yes")) {
                cameraPauseIntentPending = true
                vr180Controller?.playbackActive = false
            }
            if name == "seek" {
                if !embeddedBackend,!vrModeEnabled,!surfaceToolsEnabled,Self.gorFitScriptActive {
                    playbackOperations.fenceCropSeek()
                }
                fenceCropMeasurementForSeek()
                wtPlaybackEnded = false
                sendWTPlaybackEvent("seek-intent")
            }
            if (name == "cycle" && target == "pause") ||
               (name == "keypress" && (target == "SPACE" || target == "PLAYPAUSE")) {
                wtUserPauseIntent = isPlaying
                if wtUserPauseIntent { sendWTPlaybackEvent("user-pause") }
            } else if (name == "set" || name == "set_property") && target == "pause" && command.count > 2 {
                wtUserPauseIntent = command[2] as? Bool == true || command[2] as? String == "yes"
                if wtUserPauseIntent { sendWTPlaybackEvent("user-pause") }
            }
            if target == "fullscreen" {
                (NSApp.delegate as? AppDelegate)?.prepareMPVFullscreenTransition()
                (NSApp.delegate as? AppDelegate)?.cancelPendingMPVMinimize()
            }
            if (name == "cycle" && target == "pause") ||
               (name == "keypress" && (target == "SPACE" || target == "PLAYPAUSE")) ||
               ((name == "set" || name == "set_property") && target == "pause") {
                autoPlayTried = true
            }
        }
        if continuousLids {ipcClient.sendLatestLids(json)}
        else if continuousPose {ipcClient.sendLatestPose(json)}
        else {ipcClient.send(json)}
    }

    /// Only a replacing loadfile (mode absent or "replace") swaps the active file; append/append-play queue
    /// behind it, so they must neither start the media-transition fence nor push a live fit anchor. Structural
    /// parse of the command array, never a substring match: a filename containing "append" is not a mode.
    static func isReplacingLoadfile(_ command: [Any]) -> Bool {
        guard (command.first as? String) == "loadfile", command.count > 1 else { return false }
        if command.count > 2, let mode = command[2] as? String { return mode == "replace" }
        return true
    }

    /// Live anchor for a replacing loadfile sent on the single-command channel (music-mode video open, drag
    /// replace): the same numbers batchWithFitMetrics computes, pushed ahead of the loadfile so gor-fit.lua
    /// never has to fall back to a stale pushed anchor on this path either.
    func pushLiveFitAnchor() {
        guard Self.gorFitScriptActive else { return }
        if Thread.isMainThread, let win=window, let screen=win.screen ?? NSScreen.main,
           let anchor=GorOpeningFit.clampGeometry(frame:win.frame,screen:screen) {
            fitInputs.setAnchor(anchor)
        }
        if let anchor=fitInputs.anchor {
            playbackOperations.fitAnchor(anchor)
        }
    }

    /// A replacing loadfile carries the screen metrics of the screen the window is on NOW, ahead of it in the same
    /// ordered batch, so gor-fit.lua sizes the first frame from fresh numbers (not the previous open's screen).
    /// Main thread: computed live. Other threads: the last value pushed (screen-change observers keep it current).
    /// Each batch line is parsed structurally; only a replacing loadfile arms metrics+anchor, so an appended
    /// file (or a filename containing "append") no longer decides the active file's fit inputs.
    func batchWithFitMetrics(_ payload: String) -> String {
        guard Self.gorFitScriptActive else { return payload }
        var replacing = false
        for line in payload.split(separator: "\n") {
            guard let data = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let command = object["command"] as? [Any] else { continue }
            if Self.isReplacingLoadfile(command) { replacing = true; break }
        }
        guard replacing else { return payload }
        var value = fitInputs.metrics
        if Thread.isMainThread,
           let live = GorOpeningFit.fitMetricsString(screen: window?.screen ?? NSScreen.main, separator: ",") {
            value = live; fitInputs.setMetrics(live)
            if let win=window,let screen=win.screen ?? NSScreen.main {
                fitInputs.setAnchor(GorOpeningFit.clampGeometry(frame:win.frame,screen:screen))
            }
        }
        guard let v = value else { return payload }
        return PlayerFitProtocol.fitBatch(payload,metrics:v,anchor:fitInputs.anchor)
    }

    func batchIPC(_ rawPayload: String, timeout: TimeInterval = 5.0) {
        if embeddedBackend {for line in rawPayload.split(separator:"\n") {embeddedCommand?(String(line))};return}
        let payload = batchWithFitMetrics(rawPayload)
        let client = ipcClient
        IPCClient.cmdQueue.async {
            let diagnosticOldThreadName = Thread.current.name
            Thread.current.name = "ipc.cmd"
            defer { Thread.current.name = diagnosticOldThreadName }
            _ = client.queryBatch(payload, timeout: timeout)
        }
    }

    // I11 / TRAP-04: drag file routing must agree with DragDropHandler (PPController_Features.swift).
    // Coupled: DragDropHandler.start() (PPController_Features.swift); edit both drag paths together.
    func openMediaFile(_ path: String) {
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in self?.openMediaFile(path) }
            return
        }
        // SCRIPT-02 (P29 block_fonts.lua -> gor Swift; I11/TRAP-04): a font
        // file must never reach mpv loadfile. PhotonFont-loadable extensions
        // route to the font loader exactly as in DragDropHandler.start(); the
        // other blocked extensions are rejected before session open. Only an
        // absolute file path reaches the font loader: an http(s) or other
        // URL-shaped string with a loadable extension is rejected and logged
        // (URL(fileURLWithPath:) would turn it into a bogus relative file URL).
        // Coupled: DragDropHandler.start() (Input.swift); edit both drag paths together.
        if let fontExt = FontDropGuard.blockedExtension(of: path) {
            if FontDropGuard.loadableExtensions.contains(fontExt) {
                if path.hasPrefix("/") {
                    let url = URL(fileURLWithPath: path)
                    _ = PhotonFont.loadFromURL(url)
                    if PhotonFont.needsAxisMapping {
                        PhotonFont.presentAxisMapping()
                    }
                } else {
                    NSLog("[block_fonts] rejected non-file font path: %@", path)
                }
            } else {
                NSLog("[block_fonts] rejected font drop: %@", path)
            }
            return
        }
        // Owner 2026-12-07: a PDF has no decoder in the player; its pages are drawn to pictures and played as a page-by-page playlist.
        // Drag and drop (DragDropHandler's last branch) and the file browser both end here.
        if PdfPages.isPDF(path) { openPDF(path); return }
        // Every local entrypoint goes through the selected engine, including
        // menu and drag opens on an already-created mpv controller.
        if let app=NSApp.delegate as? AppDelegate,app.routeLocalOpen(path:path) {return}
        openMediaFileOnMPV(path)
    }
    /// First page replaces the playlist, the others are appended in order; pictures stay until a key turns the page (no 2 s auto advance).
    func openPDF(_ path: String) {
        var first = true
        PdfPages.open(path, onPage: { [weak self] index, file in
            guard let self else { return }
            if first {
                first = false
                PlayerPDFPageCommands(transport: self).holdPageIndefinitely()
                self.openMediaFile(file)
                print("[pdf] opened \(path) page 1")
            } else {
                PlayerPDFPageCommands(transport: self).appendPage(file)
            }
        }, onDone: { count in print("[pdf] \(count) page(s) loaded from \(path)") },
        onFailure: { reason in print("[pdf] refused \(path): \(reason)") })
    }
    func openMediaFileOnMPV(_ path:String) {
        // Invalidate queued YouTube recovery before a local/archive load is sent.
        (NSApp.delegate as? AppDelegate)?.invalidateYoutubeRecovery()
        // An audio open keeps (and the file-loaded arm below enters) music mode; any other local file leaves it.
        let audioOpen = Self.audioOpenFileExtensions.contains(URL(fileURLWithPath: path).pathExtension.lowercased())
        if !audioOpen, musicModeController?.isMusicMode == true { musicModeController?.toggleMusicMode() }
        if iptvModeController?.isIptvMode == true { iptvModeController?.toggleIptvMode() }
        // A local file is not an IPTV channel: the poll prefers iptvChannelTitle whenever it is set.
        iptvChannelTitle = ""
        (NSApp.delegate as? AppDelegate)?.stopTorrent()
        TunnelForBlockedHosts.shared.willLoad(path)
        // Per-file baseline before the open (pass-5 #7).
        (NSApp.delegate as? AppDelegate)?.restoreDefaultProfile()
        let photonEnabled = (NSApp.delegate as? AppDelegate)?.photonEnabled ?? false
        let batch = [
            #"{"command":["script-message-to","photon","set-user-enabled","\#(photonEnabled ? "true" : "false")"]}"#,
            // force-media-title set by a stream/archive/magnet load stays set in mpv; clear it so a
            // local file shows its own title instead of the previous source's.
            MPVCommand.make(["set_property", "force-media-title", ""]),
            // the vendor mpv.conf value is 2
            PlayerPDFPageCommands.imageDisplayDuration(PdfPages.isPage(path) ? "inf" : "2"),
            MPVCommand.make(["loadfile", path]),
        ].joined(separator: "\n")
        batchIPC(batch)
        isTorrentStopped = false
    }

    // Set camera-live (Camera/CameraLive.swift): the camera stream opened like a local file. mpv listens for the helper's
    // connection and reads raw BGRA frames of the helper's size with its rawvideo demuxer: no cache, untimed (each frame is
    // shown as it arrives), no watch-later resume, mirrored by a labelled hflip that belongs to this file only.
    func openCameraStreamOnMPV(_ url: String, width: Int, height: Int, mirrored: Bool) {
        (NSApp.delegate as? AppDelegate)?.invalidateYoutubeRecovery()
        if musicModeController?.isMusicMode == true { musicModeController?.toggleMusicMode() }
        if iptvModeController?.isIptvMode == true { iptvModeController?.toggleIptvMode() }
        iptvChannelTitle = ""
        (NSApp.delegate as? AppDelegate)?.stopTorrent()
        TunnelForBlockedHosts.shared.willLoad(url)
        (NSApp.delegate as? AppDelegate)?.restoreDefaultProfile()
        let photonEnabled: Bool = (NSApp.delegate as? AppDelegate)?.photonEnabled ?? false
        let frameBytes: Int = max(1, width * height * 4)
        var options: [String] = [
            "demuxer=rawvideo",
            "demuxer-rawvideo-w=\(width)",
            "demuxer-rawvideo-h=\(height)",
            "demuxer-rawvideo-mp-format=bgra",
            "demuxer-rawvideo-fps=30",
            "cache=no",
            "demuxer-readahead-secs=0",
            "demuxer-max-bytes=\(frameBytes * 4)",
            "untimed=yes",
            "pause=no",
            "resume-playback=no",
            "force-media-title=camera",
        ]
        if mirrored { options.append("vf=@gorcammirror:hflip") }
        let joined: String = options.joined(separator: ",")
        let batch = [
            #"{"command":["script-message-to","photon","set-user-enabled","\#(photonEnabled ? "true" : "false")"]}"#,
            MPVCommand.make(["set_property", "force-media-title", ""]),
            MPVCommand.make(["loadfile", url, "replace", "-1", joined]),
        ].joined(separator: "\n")
        print("[camera] player load \(width)x\(height) bgra mirrored=\(mirrored) options=\(joined)")
        batchIPC(batch)
        isTorrentStopped = false
    }

    /// Set camera-live: the camera's own mirror (a labelled per-file filter, so a film never inherits it).
    func toggleCameraMirror() { ipcCommand(#"{"command":["vf","toggle","@gorcammirror:hflip"]}"#) }
    /// Set camera-live: the camera menu turns the camera off; the player goes idle.
    /// Set camera-record (owner 2026-12-06 02:28: "when I close the camera from the menu the spine title still says camera and
    /// the sidebar shows the timecodes; it must reset when I close the camera"): the same readout reset as stopStream and the
    /// music-mode exit (title, time, OSD, stream controls), the live flag off, and the readout held until mpv reports another
    /// file, so a poll reply gathered before the stop cannot write the camera back.
    func stopCameraStream() {
        ipcCommand(#"{"command":["stop"]}"#)
        currentTime = 0; duration = 0
        spineUI.setTitle("")
        sidebarUI.update(currentTime: 0, duration: 0, progress: 0, volume: volume)
        spineUI.clearMPVOSD(animated: true)
        spineUI.hideStreamControls()
        readoutHold = currentFilePath
        if isLive {
            isLive = false
            ipcCommand(#"{"command":["script-message-to","photon","set-live","false"]}"#)
        }
        sidebarUI.isLiveStream = false
        print("[camera] player stopped; title, time, OSD and live flag cleared (readout held until the next file)")
        // The hold releases on a reply that still carries the camera's path (no media transition is pending here), so a
        // reply gathered before the stop could write the title back; the clear runs again while nothing else was opened.
        let cameraPath: String = currentFilePath
        for delay in [0.6, 1.5] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, !CameraLive.shared.active, self.currentFilePath == cameraPath || self.currentFilePath.isEmpty else { return }
                self.currentTime = 0; self.duration = 0
                self.spineUI.setTitle("")
                self.sidebarUI.update(currentTime: 0, duration: 0, progress: 0, volume: self.volume)
                self.sidebarUI.isLiveStream = false
                print("[camera] readout cleared again \(delay) s after the stop")
            }
        }
    }
    /// Set camera-record (owner 02:28: "gor-cam-20261206-015720-1.png would be better"; "when I say photo from the menu it must save
    /// 2d as 2d and 3d as 3d"): the camera picture written by mpv to the exact path gor names. mode is mpv's: window in 3D (what
    /// the window shows), video or subtitles in 2D. Log 02:21-02:23: mpv's own name was relative and went to its working folder
    /// ("Read-only file system"); the path is absolute now.
    func saveCameraPhoto(to path: String, mode: String) {
        print("[camera] photo \(mode) -> \(path)")
        ipcCommand(MPVCommand.make(["screenshot-to-file", path, mode]))
    }
    /// Set camera-record (owner 02:28: "in 3d camera mode, when I turn the camera menu item off it stays wide, a double UI; it does
    /// not go to the default player"). Log 02:26:54: the camera's stop closed 3D inside vr180_look only; the store kept 3D on
    /// until the owner turned it off 52 s later. The camera's off now turns 3D off through the store like the menu's Off,
    /// first, while the camera still plays; CameraLive stops the player once 3D reports off.
    func leaveStereoForCameraOff() {
        guard vrModeEnabled else { return }
        print("[camera] 3D on at camera off: output off first")
        ThreeDStore.shared.dispatch(.setOutput(.off))
    }

    func togglePlay()              { ipcCommand(#"{"command":["cycle","pause"]}"#) }
    func seekRelative(_ s: Double) {
        ipcCommand("{\"command\":[\"seek\",\"\(String(format:"%.1f",s))\",\"relative\"]}")
        pollEngine.kick()
    }
    func seek(to p: Double) {
        ipcCommand("{\"command\":[\"seek\",\"\(String(format:"%.2f",p*duration))\",\"absolute\"]}")
        pollEngine.kick()
    }
    

    /// One transport for every wt_server control POST; only path/body differ.
    func postToWTServer(path: String, body: Data, contentType: String? = nil, token:String?=nil) {
        PlayerTorrentEndpoint.withControlURL(for:currentFilePath,token:token,path:path) { url in
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            if let contentType { req.setValue(contentType, forHTTPHeaderField: "Content-Type") }
            req.httpBody = body
            URLSession.shared.dataTask(with: req).resume()
        }
    }


    static func wtPlaybackToken(_ path: String) -> String? {
        PlayerTorrentEndpoint.playbackToken(path)
    }

    func sendWTPlaybackEvent(_ event: String) {
        guard let token = wtObservedToken,Self.wtPlaybackToken(currentFilePath)==token else { return }
        wtEventSequence += 1
        var payload: [String: Any] = ["event": event, "token": token, "sequence": wtEventSequence,
                                      "userPaused": wtUserPauseIntent]
        if let position = wtLastPosition { payload["playhead"] = position }
        if let sampledAt = wtLastPositionAt {
            payload["positionAge"] = max(0, ProcessInfo.processInfo.systemUptime - sampledAt)
        }
        if let duration = wtLastDuration { payload["duration"] = duration }
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        postToWTServer(path: "/playback", body: data, contentType: "application/json",token:token)
    }

    func sendPlayheadToWTServer(_ time: Double, duration dur: Double = 0, mediaPath: String? = nil) {
        guard !wtPlaybackEnded, let mediaPath, let token = Self.wtPlaybackToken(mediaPath) else { return }
        let now      = Date()
        let timeDiff = abs(time - lastSentPlayhead)
        let ageSec   = now.timeIntervalSince(lastSentPlayheadAt)
        guard timeDiff > 1.0 || ageSec > 3.0 else { return }
        lastSentPlayhead   = time
        lastSentPlayheadAt = now

        wtEventSequence += 1
        let body: [String: Any] = ["playhead": time, "duration": dur, "token": token, "sequence": wtEventSequence]
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        postToWTServer(path: "/pos", body: data, contentType: "application/json",token:token)
    }


    func recoverFrozenWTStream(token: String) {
        guard token == wtObservedToken, !wtUserPauseIntent, !cameraPlaybackShutDown,
              !wtRecoveryInFlight, Date().timeIntervalSince(wtLastRecoveryAt) >= 30 else { return }
        // A validated final EOF must keep its countdown, not restart the episode.
        if wtPlaybackEnded, let position = wtLastPosition, let duration = wtLastDuration,
           abs(duration - position) <= 2 { return }
        wtRecoveryInFlight = true
        wtLastRecoveryAt = Date()
        let client = ipcClient
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let lines = client.queryBatch(#"{"command":["get_property","path"],"request_id":9101}"#)
            let path = IPCClient.parseFirst(lines)["data"] as? String
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.wtRecoveryInFlight = false
                guard !self.wtUserPauseIntent, !self.cameraPlaybackShutDown,
                      token == self.wtObservedToken, let path,
                      Self.wtPlaybackToken(path) == token,
                      (NSApp.delegate as? AppDelegate)?.currentTorrentURL == path else { return }
                let position = self.wtLastPosition ?? 0
                self.sendWTPlaybackEvent("recover")
                self.wtPlaybackEnded = false
                (NSApp.delegate as? AppDelegate)?.playMedia(
                    url: path, title: (NSApp.delegate as? AppDelegate)?.torrentTitle ?? "Torrent", startPos: position)
                print("[wt] same-file recovery token=\(token) position=\(position)")
            }
        }
    }

    func reloadStream() {
        postToWTServer(path: "/cmd", body: Data("SKIP\n".utf8))
    }

    // WT /cmd derivation, import-free and pure so the sender policy compiles
    // into the swiftc test harness without a server. A resume is never gated:
    // a pause-to-playing edge proves playback is running again, so a stale
    // keep-open EOF latch must clear on the resume edge or every later user
    // pause is swallowed as well (owner log via Main 2026-11-19: the pause
    // reached WT, the resume never did, and the position kept advancing).
    static func wtPauseCommand(isPlaying: Bool, playbackEnded: Bool) -> String? {
        if isPlaying { return "RESUME" }
        // keep-open's automatic EOF pause is not a user pause or a countdown cancel.
        return playbackEnded ? nil : "PAUSE"
    }

    func sendPauseStateToWTServer(isPlaying: Bool) {
        guard let command = Self.wtPauseCommand(isPlaying: isPlaying, playbackEnded: wtPlaybackEnded) else { return }
        if isPlaying {
            // Playback verifiably runs again; the EOF latch is stale.
            wtPlaybackEnded = false
        } else {
            sendWTPlaybackEvent("pause")
        }
        postToWTServer(path: "/cmd", body: Data((command + "\n").utf8))
    }

    func resumeStream() {
        postToWTServer(path: "/cmd", body: Data("REWINDOW\n".utf8))
    }

    func rewindowStream() {
        pendingStreamStartPos = nil
        isTorrentStopped = false
        resumeStream()
    }

    func stopStream() {
        isTorrentStopped = true
        ipcCommand(#"{"command":["stop"]}"#)
        TunnelForBlockedHosts.shared.stopOrQuit()
        (NSApp.delegate as? AppDelegate)?.stopTorrent()
        iptvChannelTitle = ""
        spineUI.setTitle("")
        sidebarUI.update(currentTime: 0, duration: 0, progress: 0, volume: volume)
        spineUI.clearMPVOSD(animated: true)
        spineUI.hideStreamControls()
    }
    
    func setVolume(_ v: Float) {
        volume = max(0, min(1, v))
        ipcCommand("{\"command\":[\"set_property\",\"volume\",\(Int(volume*100))]}")
    }
    func currentProgress() -> Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }
    func osdString() -> String {
        String(format: "pos %05.1f\ndur %05.1f\nvol %03d\n%03d%%",
               currentTime, duration, Int(volume*100), Int(currentProgress()*100))
    }

    // MARK: - Drag and drop

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        (NSApp.delegate as? AppDelegate)?.isDragging = true
        window?.ignoresMouseEvents = false
        return .copy
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        (NSApp.delegate as? AppDelegate)?.isDragging = false
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        (NSApp.delegate as? AppDelegate)?.isDragging = false
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        (NSApp.delegate as? AppDelegate)?.isDragging = false
        return true
    }

    // MARK: - Subtitle menu

    func showSubtitleMenu(from v: NSView) {
        let menu = NSMenu()
        let c    = NSMenuItem(title: "Next Channel", action: #selector(cycleSubtitle), keyEquivalent: "")
        c.target = self; menu.addItem(c)
        let l    = NSMenuItem(title: "Load SRT…", action: #selector(loadSRT), keyEquivalent: "")
        l.target = self; menu.addItem(l)
        NSMenu.popUpContextMenu(menu, with: NSApp.currentEvent ?? NSEvent(), for: v)
    }
    @objc func cycleSubtitle() { subtitleMenuCommands.nextChannel() }
    @objc func loadSRT() {
        let panel = NSOpenPanel()
        panel.begin { [weak self] r in
            guard r == .OK, let url = panel.url else { return }
            self?.subtitleMenuCommands.loadFile(url.path)
        }
    }

    func recordSubtitleProbe(results: [String:Any], nativeReported: Bool) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now-lastSubtitleProbeAt >= 1 else { return }
        lastSubtitleProbeAt = now
        let geometry = subtitleView.vrReplicaTraceState()
        func rect(_ r: CGRect?) -> Any {
            guard let r else { return NSNull() }
            return [Double(r.minX),Double(r.minY),Double(r.width),Double(r.height)]
        }
        var row: [String:Any] = ["timestamp":Date().timeIntervalSince1970,"pid":ProcessInfo.processInfo.processIdentifier,
            "build":BuildID.value(),"liveCaptionActive":LiveCaptionController.shared.isActive,
            "subtitleOwner":nativeReported ? "native":"custom", "viewHidden":subtitleView.isHidden,
            "subRaw":rect(geometry.raw),"subClip":rect(geometry.clip),"subContent":rect(geometry.content)]
        row.merge(subtitleView.typographyProbe){_,new in new}
        for key in ["current-tracks/sub/id","secondary-sid","current-tracks/sub/codec","sub-text","sub-start","sub-end",
                    "sub-visibility","secondary-sub-visibility","sub-scale","sub-delay","sub-pos","audio-delay","path"] {
            if let value=results[key] { row[key]=value }
        }
        guard JSONSerialization.isValidJSONObject(row),let data=try? JSONSerialization.data(withJSONObject:row,options:.sortedKeys) else{return}
        // Latest state receipt, not a log. Bounded overwrite does not touch append-only logs.
        try? data.write(to:URL(fileURLWithPath:NSTemporaryDirectory()+"gor-subtitle-state.json"),options:.atomic)
    }

    // MARK: - Live caption
    func toggleLiveCaption(languageCode: String? = nil) -> Bool {
        if refuseEmbedded("live caption") {return false}
        let caption = LiveCaptionController.shared
        if caption.isActive {
            caption.stop()
            SubtitleView.Config.liveCaptionActive = false
            subtitleView.show(text: "", duration: 0.2, at: currentTime)
            return false
        }
        caption.preferredLanguage = languageCode
        caption.start()
        // start() can refuse missing assets/model or fail to launch synchronously.
        // Never report ON or suppress mpv cues unless a process actually started.
        let active = caption.isActive
        SubtitleView.Config.liveCaptionActive = active
        guard active else { return false }
        subtitleView.isHidden = false
        subtitleView.show(text: "", duration: 0.2, at: currentTime)
        subtitleView.moveToDefaultPosition(2)
        return true
    }

    // MARK: - mpv event dispatch

    func handleMPVEvent(_ name: String, _ obj: [String: Any]) {
        switch name {
        case "audio-reconfig":
            ScreenCaptureEngine.shared.signalAudioReconfig()
        case "start-file":
            DispatchQueue.main.async { [weak self] in
                self?.beginMediaTransition(suspendRender:false)
                self?.beginFilmIdentity()
                self?.resetCropForOpening()
                self?.cameraFileGeneration &+= 1
                self?.sendWTPlaybackEvent("start-file")
                self?.wtObservedToken = nil
                self?.wtLastPosition = nil
                self?.wtLastDuration = nil
                self?.wtLastPositionAt = nil
                self?.ambientPlaybackFileEnded = true
                self?.setCameraPlaybackActive(false)
                self?.cropDetector.cancel()
                self?.cropDetector.resetLastFile()
                self?.cropDetector.resetMainPlayback(active: false)
            }
        case "file-loaded":
            // Bump before primeDims so observers of the generation always
            // see it ahead of any dimension-driven work for the new file.
            fileLoadedGeneration += 1
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.mediaTransitionLoaded=true
                self.requestFilmIdentity()
                self.ambientPlaybackFileEnded = false
                // Audio opens enter music mode on their own, whatever route loaded the file (Finder, open
                // dialog, drag-drop, fresh-launch argv, playlist advance; owner 2026-12-09). Local files only:
                // streams and URLs carry no leading slash, so IPTV/camera/remote loads never match.
                if self.musicModeController?.isMusicMode == false,
                   self.currentFilePath.hasPrefix("/"),
                   Self.audioOpenFileExtensions.contains(URL(fileURLWithPath: self.currentFilePath).pathExtension.lowercased()) {
                    self.musicModeController?.toggleMusicMode()
                }
                // gor 514 E1/v5: the FIRST file-loaded of the current
                // opening keeps the open identity minted at the path
                // change (dims may already have applied; the consumed arm
                // makes this a no-op, so a user resize is safe). A
                // file-loaded after an intervening end-file is a
                // structural same-path reopen and mints the next identity
                // (E1) without touching currentFilePath. A file-loaded
                // with NO intervening end-file is a duplicate of the
                // current opening: no re-mint, no possible re-apply.
                if self.openingFitAwaitingFirstLoad {
                    self.openingFitAwaitingFirstLoad = false
                } else if self.openingFitSawEndFile {
                    self.openingFitSawEndFile = false
                    // gor 514 v6: a live NON-baseline arm (music-exit
                    // resume, 0.38) OWNS the load that follows its own
                    // stop end-file - keep its identity and fraction
                    // instead of re-minting to baseline (order end-file
                    // -> file-loaded -> dims). The same hold applies when
                    // the resume fit already fired before this file-loaded
                    // (order end-file -> dims -> file-loaded): the load
                    // belongs to the same resume, and a fresh baseline arm
                    // here would allow a second refit overriding the
                    // resumed size (or a user resize after it).
                    let musicExitOwnsThisLoad =
                        (self.openingFitArmedOpen != nil
                         && self.openingFitPendingFraction != GorVideoFit.openBaselineFraction)
                        || self.openingFitNonBaselineApplied
                    self.openingFitNonBaselineApplied = false
                    if !musicExitOwnsThisLoad {
                        self.mintOpeningFitOpen(fraction: GorVideoFit.openBaselineFraction)
                    }
                }
                if self.lastDisplayDimsValid,
                   self.lastDisplayDimsPath == self.currentFilePath {
                    self.applyOpeningFitIfArmed(videoW: self.videoDisplayW,
                                                videoH: self.videoDisplayH)
                }
                self.cameraPauseIntentPending = false
                self.cropDetector.cancel()
                self.cropDetector.resetLastFile()
                self.cropDetector.resetMainPlayback(active: true)
                self.wtInitialCacheHoldSeen = false
                self.synchronizeLoadedVideoCamera()
            }
            TunnelForBlockedHosts.shared.fileLoaded()
            onFileLoaded?(fileLoadedGeneration)
            pollEngine.primeDims()
            pollEngine.kick()
        case "end-file":
            let reason = obj["reason"] as? String ?? "unknown"
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                let alreadyEnded = self.wtPlaybackEnded
                self.wtPlaybackEnded = true
                if reason != "eof" || !alreadyEnded {
                    self.sendWTPlaybackEvent(reason == "eof" ? "eof" : "end-\(reason)")
                }
                self.cameraFileGeneration &+= 1
                self.ambientPlaybackFileEnded = true
                self.setCameraPlaybackActive(false)
                self.cropDetector.resetMainPlayback(active: false)
                self.wtInitialCacheHoldSeen = false
                // gor 514 F3: consume a stale BASELINE arm at the terminal
                // (audio-only file, empty-path end) so it cannot fire on an
                // unrelated later dimension change. A music-exit arm (0.38)
                // is deliberately NOT consumed here: the exit's own stop
                // end-file always arrives after that arm is minted.
                // v5: the end-file is also the structural marker that makes
                // the NEXT file-loaded of the same path a reopen (E1).
                // Known gap (peer-noted, accepted, conservative): a LATE
                // end-file of the previous file arriving after the new
                // path's arm is minted consumes that fresh arm here - a
                // MISSED opening fit (mpv default size stands), never a
                // wrong resize. end-file carries no path, so the consume
                // cannot be path-matched without new state.
                self.beginMediaTransition(suspendRender:false)
                self.openingFitSawEndFile = true
                if self.openingFitPendingFraction == GorVideoFit.openBaselineFraction {
                    self.openingFitArmedOpen = nil
                }
            }
            TunnelForBlockedHosts.shared.fileEnded(reason: obj["reason"] as? String ?? "unknown")
        case "shutdown":
            DispatchQueue.main.async { [weak self] in
                self?.cameraFileGeneration &+= 1
                self?.ambientPlaybackFileEnded = true
                self?.setCameraPlaybackActive(false)
            }
        case "video-reconfig":
            pollEngine.primeDims()
            pollEngine.kick()
        case "seek":
            DispatchQueue.main.async { [weak self] in
                self?.fenceCropMeasurementForSeek()
                self?.rejectedCropRetryAvailable=true
                self?.sendWTPlaybackEvent("seek")
                self?.cropDetector.setMainPlaybackReady(false)
                // 199az: a seek restarts a pending search at once, and the reset is real: the retry
                // entry is dropped, any in-flight scan is cancelled (a delayed old-scan completion
                // dies on the retry-token guard, isPending clears, and the playback-restart trigger
                // scans afresh instead of bouncing off the old scan) and the last-file latch is cleared.
                if let self = self, !self.cropSearchOwnsSelection,
                   self.wtCropRetry[self.currentFilePath] != nil || self.cropDetector.isPending {
                    self.wtCropRetry[self.currentFilePath] = nil
                    self.cropDetector.cancel(); self.cropDetector.resetLastFile(); self.cropDetector.resetAutomaticWidenCursor()
                    print("[cropdetect] seek - crop search restarts with a fresh cadence up=\(ppCropUptime())")
                }
            }
            pollEngine.kick()
        case "playback-restart":
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.cropSeekFenceActive=false
                self.wtPlaybackEnded = false
                self.sendWTPlaybackEvent("playback-restart")
                self.cropDetector.setMainPlaybackReady(true)
                self.startAutomaticCropDetection(needsRedetect:self.cropFreshMeasurementRequired)
                if Diag.mediaTelemetryEnabled, let playback = self.cropDetector.currentMainPlayback(),
                   playback != self.lastPlaybackFilenameGeneration {
                    self.lastPlaybackFilenameGeneration = playback
                    self.logPlaybackFilename(playback: playback)
                }
            }
            // Doubles as SCE's playback-start signal: re-runs a tap setup
            // whose retry budget expired before mpv had any audio to tap
            // (tapSetupArmedForPlayback). Cheap no-op when not armed.
            ScreenCaptureEngine.shared.signalPlaybackStart()
            pollEngine.kick()
            let generation = fileLoadedGeneration
            if generation > 0, generation != lastPlaybackDiagnosticGeneration {
                lastPlaybackDiagnosticGeneration = generation
                schedulePlaybackDiagnostic(generation: generation)
            }
        default:
            break
        }
    }

    // One bounded basename record at playback start. Shares the readiness identity.
    func logPlaybackFilename(playback: Int) {
        guard Diag.mediaTelemetryEnabled else { return }
        let socket = ipcPath
        playbackDiagnosticQueue.async { [weak self] in
            guard let self, self.cropDetector.isMainPlaybackCurrent(playback) else { return }
            let lines = IPCClient(path: socket).queryBatch(
                #"{"command":["get_property","filename"]}"#, timeout: 0.6)
            guard let raw = IPCClient.parseFirst(lines)["data"] as? String else { return }
            let name: String
            if let url = URL(string: raw), url.scheme != nil {
                name = url.lastPathComponent
            } else {
                name = (raw.components(separatedBy: "?").first ?? "")
                    .components(separatedBy: "#").first ?? ""
            }
            let basename = (name as NSString).lastPathComponent
            let clean = basename.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) }
            let filename = String(String.UnicodeScalarView(clean).prefix(300))
            guard !filename.isEmpty,
                  let data = try? JSONSerialization.data(withJSONObject: ["filename": filename], options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8),
                  self.cropDetector.isMainPlaybackCurrent(playback) else { return }
            Diag.mediaRecord("[playback-file] \(text)")
        }
    }

    // One bounded playback diagnostic per confirmed file generation.
    // IPCClient.queryBatch is synchronous: never run it on the event queue,
    // the 200ms poll, the UI thread, or IPCClient's shared command queue.
    func schedulePlaybackDiagnostic(generation: Int) {
        let socket = ipcPath
        playbackDiagnosticQueue.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }
            let stillCurrent = self.persistentConnection.workQueue.sync {
                self.fileLoadedGeneration == generation
            }
            guard stillCurrent else { return }
            let client = IPCClient(path: socket)
            func property(_ name: String) -> Any? {
                let request = ["command": ["get_property", name]]
                guard let bytes = try? JSONSerialization.data(withJSONObject: request),
                      let command = String(data: bytes, encoding: .utf8) else { return nil }
                let lines = client.queryBatch(command, timeout: 0.6)
                if lines.isEmpty { return "timeout-or-disconnected" }
                for line in lines {
                    guard let data = line.data(using: .utf8),
                          let response = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          response["error"] as? String == "success" else { continue }
                    return response["data"]
                }
                return "unavailable"
            }
            func scalar(_ value: Any?) -> String {
                guard let value else { return "unavailable" }
                if let text = value as? String {
                    // Never log a path, stream URL, or token from an mpv field.
                    if text.contains("://") || text.contains("/") || text.contains("?") { return "redacted" }
                    let allowed = CharacterSet.alphanumerics
                        .union(CharacterSet(charactersIn: "-_.+"))
                    guard text.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return "redacted" }
                    return String(text.prefix(48))
                }
                if let number = value as? NSNumber { return String(describing: number) }
                return "unavailable"
            }
            // The mpv process is owned by AppDelegate. Read its PID on the
            // main queue; IPC's "pid" property is not guaranteed to exist.
            let pid = DispatchQueue.main.sync { () -> String in
                guard let process = (NSApp.delegate as? AppDelegate)?.mpvProcess,
                      process.isRunning else { return "unavailable" }
                return String(process.processIdentifier)
            }
            let hwdec = scalar(property("hwdec"))
            let current = scalar(property("hwdec-current"))
            let vfValue = property("vf")
            // A filter entry can contain a URL or user path in its arguments.
            let vf: String
            if let filters = vfValue as? [[String: Any]] {
                let knownNames: Set<String> = ["signalstats", "scale", "crop", "format", "lavfi"]
                let names = filters.prefix(5).map { entry -> String in
                    guard let name = entry["name"] as? String else { return "unnamed" }
                    return knownNames.contains(name) ? name : "other"
                }
                vf = names.isEmpty ? "none" : names.joined(separator: ",")
            } else {
                vf = scalar(vfValue)
            }
            func videoSummary(_ value: Any?) -> String {
                guard let dict = value as? [String: Any] else { return scalar(value) }
                let width = scalar(dict["w"] ?? dict["dw"])
                let height = scalar(dict["h"] ?? dict["dh"])
                return "\(width)x\(height)"
            }
            let video = videoSummary(property("video-params"))
            let decoder = videoSummary(property("video-dec-params"))
            let dropped = scalar(property("frame-drop-count"))
            let delayed = scalar(property("vo-delayed-frame-count"))
            let mistimed = scalar(property("mistimed-frame-count"))
            let avsync = scalar(property("avsync"))
            let currentBeforeLog = self.persistentConnection.workQueue.sync {
                self.fileLoadedGeneration == generation
            }
            guard currentBeforeLog else { return }
            let sameProcess = DispatchQueue.main.sync { () -> Bool in
                guard let process = (NSApp.delegate as? AppDelegate)?.mpvProcess,
                      process.isRunning else { return false }
                return String(process.processIdentifier) == pid
            }
            guard sameProcess else { return }
            // No file path or full property JSON appears.
            ThreadCpuDiag.recordPlaybackDecode("[thermal-diag] mpvPID=\(pid) generation=\(generation) hwdec=\(hwdec) hwdec-current=\(current) vf=\(vf) video=\(video) decode=\(decoder) drop=\(dropped) delayed=\(delayed) mistimed=\(mistimed) avsync=\(avsync)")
        }
    }
}

extension PPController: PlayerCommandTransport {}

// One bounded wall-clock stamp for every cropdetect boundary line (199ec logging split).
func ppCropUptime() -> String { String(format: "%.3f", ProcessInfo.processInfo.systemUptime) }

// MARK: - PlayerViewStub.swift
// ================================================================
//  PlayerViewStub - player protocol adapter
// ================================================================
final class PlayerViewStub: NSView, PlayerProtocol {
    weak var controller: PPController?
    let spineUI: SpineUI

    init(controller: PPController) {
        self.controller = controller
        self.spineUI  = controller.spineUI
        super.init(frame: .zero)
    }
    required init?(coder: NSCoder) { fatalError() }

    var isPlaying: Bool  { controller?.isPlaying ?? false }
    var volume: Float {
        get { controller?.volume ?? PPController.defaultVolume }
        set { controller?.setVolume(newValue) }
    }

    func togglePlay()              { controller?.togglePlay() }
    func seekRelative(_ s: Double) { controller?.seekRelative(s) }
    func seek(to p: Double)        { controller?.seek(to: p) }
    func currentTime() -> Double   { controller?.currentTime ?? 0 }
    func currentProgress() -> Double { controller?.currentProgress() ?? 0 }
    func osdString() -> String     { controller?.osdString() ?? "" }
    func showSubtitleMenu(from v: NSView) { controller?.showSubtitleMenu(from: v) }
    func closeWindow()       { NSApp.terminate(nil) }
    func miniaturizeWindow() {if let app=NSApp.delegate as? AppDelegate,app.activePlayerEngine == .gorav {app.menuWindowMinimize();return};(NSApp.delegate as? AppDelegate)?.requestMPVMinimize() }
    func toggleFullScreen()  { controller?.ipcCommand(#"{"command":["cycle","fullscreen"]}"#) }
    
    func reloadStream()    { controller?.reloadStream() }
    func resumeStream()    { controller?.resumeStream() }
    func rewindowStream()  { controller?.rewindowStream() }
    func stopStream()      { controller?.stopStream() }
}

import Foundation

// MARK: - PPControllerEngineRefusalHUD.swift

extension PPController {
    func setEngineRefusalHUD(_ line:String?) {spineUI.setEngineRefusalHUD(line)}
}

// MARK: - PPControllerMenuQueries.swift

// Menu-driven mpv queries that used to sit in PPController (kept out so PPController stays at its line ceiling).
extension PPController {
    func queryMenuPayload(_ payload:String,requiringWriteSuccess:Bool=false) -> [String:Any] {
        menuQueryOperations.payload(payload, requiringWriteSuccess: requiringWriteSuccess)
    }
    func surfaceDrawableReceipt() -> (Double,Double)? {
        // Accepted persistent-feed dimensions only. Never block the main thread on a socket read.
        surfaceDrawableSnapshot
    }
    /// Absolute sub-pos preset (subtitles > position, the shift+1..9 rows).
    /// Same set-then-read plumbing and OSD as adjustSubtitleProperty.
    @discardableResult
    func setSubtitlePositionPreset(_ pos:Int) -> Bool {
        if let accepted=applyEmbeddedSubtitlePositionPreset(pos) {return accepted}
        let reply=menuQueryOperations.subtitlePositionPresetReply(pos)
        guard let value=reply["data"] as? Double,value.isFinite else{
            spineUI.showMPVOSD("subtitle control unavailable",duration:1.5,force:true);return false
        }
        pendingSubtitleModePosition=nil;subtitleView.setSubtitlePosition(value,force:true)
        spineUI.showMPVOSD("subtitle position: "+String(format:"%.0f%%",value),duration:1.5,force:true)
        return true
    }
    /// Output devices mpv itself reports (audio-device-list), with the current
    /// pick. Same one-shot queryBatch pattern as nativeTrackSnapshot.
    func nativeAudioDeviceSnapshot() -> (current:String,devices:[(name:String,label:String)]) {
        menuQueryOperations.audioDevices()
    }
}

/// Applied-crop invariant (owner): an applied crop may ONLY be changed by the reset menu, an explicit
/// Detect, a manual crop menu choice, or opening a new file. Every automatic path (dims change, aspect or
/// format cycle, pip / fullscreen / resize / screen move, rendition hop, auto re-detect, abandon) keeps it.
enum CropInvariant {
    static func mayChange(manual: Bool) -> Bool { manual }
    static func keptLine(_ cause: String) -> String { "[crop-guard] kept applied crop: \(cause)" }
    static func transitionLine(_ event: String, crop: CGRect?, display: (w: Double, h: Double)) -> String {
        let c = crop.map { String(format: "%.4f,%.4f %.4fx%.4f", $0.minX, $0.minY, $0.width, $0.height) } ?? "none"
        return "[crop-guard] \(event) crop=\(c) disp=\(Int(display.w))x\(Int(display.h))"
    }
    /// Rendition hop: a stored rect that falls outside the new source dims is kept as state but not applied
    /// (never silently dropped); only Detect, reset, a manual choice or a new file resolves it.
    static func fits(x: Int, y: Int, w: Int, h: Int, srcW: Int, srcH: Int) -> Bool {
        let ok = x >= 0 && y >= 0 && x + w <= srcW + 1 && y + h <= srcH + 1
        if !ok { print(keptLine("stored rect \(w)x\(h)+\(x)+\(y) outside new source \(srcW)x\(srcH), not applied; waiting for Detect")) }
        return ok
    }
}

extension PPController {
    /// Aspect of the crop that mpv is showing through `video-crop` (our applied crop). The player window,
    /// pip shaping and every window-size proposal must follow it: pip used to shape the window from the
    /// FULL frame (videoDisplayW/H stay uncropped while video-crop is active), so the cropped picture sat
    /// in a window of the wrong aspect and the crop looked broken the moment pip shrank the window.
    var appliedSourceCropAspect: Double? {
        if let aspect=nativePresentedCropAspect {return aspect}
        guard cropRect != nil, sourceCropPropertyActive, let c = SBSGeometry.parseCrop(lastSourceCropValue), c.1 > 0 else { return nil }
        return c.0 / c.1
    }
    /// [pip-crop] line: our applied rect, mpv's own video-crop and dwidth/dheight read back, window frame.
    func logPipCrop(_ event: String, frame: NSRect) {
        let r = menuQueryOperations.cropDiagnosticValues()
        let applied = cropRect.map { String(format: "%.4f,%.4f %.4fx%.4f", $0.minX, $0.minY, $0.width, $0.height) } ?? "none"
        print("[pip-crop] \(event) applied=\(applied) video-crop=\(r.first ?? "?") dwidth/dheight=\(r.dropFirst().joined(separator: "x")) cropAspect=\(appliedSourceCropAspect.map { String(format: "%.4f", $0) } ?? "none") disp=\(Int(videoDisplayW))x\(Int(videoDisplayH)) window=\(frame)")
    }
}

// MARK: - FlatControlRefreshGate.swift

struct FlatControlRefreshGate<Key: Equatable> {
    var applied: Key?
    func needsRefresh(_ current: Key) -> Bool { applied != current }
    mutating func recordApplied(_ current: Key) { applied = current }
    mutating func invalidate() { applied = nil }
}

// MARK: - FontDropGuard.swift
// ================================================================
//  FontDropGuard.swift - pre-load font extension guard
//  Owns: blocked font extension set and Lua-faithful path matching
//  Answers: TRAP-04 (with DragDropHandler + PPController.openMediaFile)
//  Port: SCRIPT-02, P29 block_fonts.lua -> gor Swift (LEDGER SCRIPT-02)
// ================================================================
import Foundation

/// Pre-load font-extension guard, ported from mpv's block_fonts.lua
/// (on_load hook, priority 50). The Lua's blocked set is preserved
/// exactly: ttf, otf, woff, woff2, pfb, pfa, fon. The Lua rejects every
/// blocked drop; gor's TRAP-04 routing sends the four PhotonFont-loadable
/// extensions to the font loader and rejects the remaining three - a font
/// file never reaches mpv loadfile on either drag path.
enum FontDropGuard {

    /// Extensions PhotonFont.loadFromURL accepts (matches the historical
    /// DragDropHandler font set).
    static let loadableExtensions: Set<String> = ["ttf", "otf", "woff", "woff2"]

    /// Blocked extensions with no font-loader route: rejected before
    /// session open.
    static let rejectedExtensions: Set<String> = ["pfb", "pfa", "fon"]

    /// The Lua's exact blocked set (union of the two routes).
    static let blockedExtensions: Set<String> = loadableExtensions.union(rejectedExtensions)

    /// Lua-faithful extension extraction: the Lua matches
    /// `path:match("%.([^%.]+)$")` on the WHOLE path string - the text
    /// after the last ".", lowercased, with no path-component awareness.
    /// Returns the lowercased blocked extension, or nil when the path has
    /// no blocked font extension. "file." has no extension (the Lua
    /// requires at least one character after the dot).
    static func blockedExtension(of path: String) -> String? {
        guard let dot = path.lastIndex(of: ".") else { return nil }
        let ext = path[path.index(after: dot)...].lowercased()
        guard !ext.isEmpty, blockedExtensions.contains(ext) else { return nil }
        return ext
    }
}

// MARK: - ScriptMessageHub.swift

/// PPController calls `deliver` from its connection queue for every client-message event. Listeners and observers run on that queue and must not block.
/// The single listener slot (setListener) keeps its exact behaviour, including setListener(nil) clearing only that slot. Observers are separate, keyed
/// by token: removing one never touches the listener or another observer. Delivery snapshots the callbacks outside the lock, so removal cannot retract a call already in flight; each observer therefore checks an active flag at call time, and a removed observer's later snapshotted call is a no-op.
public enum ScriptMessageHub {
    public struct ObserverToken: Hashable { fileprivate let id: UInt64 }
    static let lock = NSLock()
    static var listener: (([String]) -> Void)?
    final class Observer { let f: ([String]) -> Void; private let l = NSLock(); private var active = true; init(_ f: @escaping ([String]) -> Void) { self.f = f }
        func call(_ a: [String]) { l.lock(); let on = active; l.unlock(); if on { f(a) } }
        func stop() { l.lock(); active = false; l.unlock() } }
    static var observers = [UInt64: Observer]()
    static var nextId: UInt64 = 1
    public static func setListener(_ f: (([String]) -> Void)?) { lock.lock(); listener = f; lock.unlock() }
    public static func addObserver(_ f: @escaping ([String]) -> Void) -> ObserverToken {
        lock.lock(); defer { lock.unlock() }
        let t = ObserverToken(id: nextId); nextId += 1; observers[t.id] = Observer(f); return t
    }
    public static func removeObserver(_ t: ObserverToken) { lock.lock(); let o = observers.removeValue(forKey: t.id); lock.unlock(); o?.stop() }
    public static func deliver(_ obj: [String: Any]) {
        guard obj["event"] as? String == "client-message", let args = obj["args"] as? [String] else { return }
        lock.lock(); let f = listener; let obs = observers.keys.sorted().compactMap { observers[$0] }; lock.unlock()
        f?(args)
        for o in obs { o.call(args) }
    }
}

// MARK: - OwnedPlayerSocket.swift

struct OwnedSocketIdentity: Equatable {
    let device: UInt64, inode: UInt64
    /// Creation time (seconds, nanoseconds). nil only where the platform reports none; two identities compare equal then only if device and inode match AND both are nil.
    let birth: (sec: Int64, nsec: Int64)?
    static func == (l: OwnedSocketIdentity, r: OwnedSocketIdentity) -> Bool {
        l.device == r.device && l.inode == r.inode && l.birth?.sec == r.birth?.sec && l.birth?.nsec == r.birth?.nsec
    }
}

final class OwnedPlayerSocket {
    /// What lstat says about a path: the identity plus the two facts the guard needs (it is a socket, owned by this user). nil = no such path.
    struct Probe { let identity: OwnedSocketIdentity; let isSocket: Bool; let ownedByCurrentUser: Bool }
    typealias Prober = (String) -> Probe?

    let path: String
    let lock = NSLock()
    var identity: OwnedSocketIdentity?
    let eligible: Bool
    let probe: Prober

    init(path: String, probe: @escaping Prober = OwnedPlayerSocket.lstatProbe) {
        self.path = path
        self.probe = probe
        eligible = probe(path) == nil && Self.absent(path)
    }
    func observe() {
        guard eligible else { return } // never claim a path that predates this launch
        guard let p = probe(path), p.isSocket, p.ownedByCurrentUser else { return }
        lock.lock(); defer { lock.unlock() }
        if identity == nil { identity = p.identity }
    }
    func childExited() {
        lock.lock(); defer { lock.unlock() }
        guard let owned = identity else { return }
        guard let p = probe(path), p.identity == owned, p.isSocket, p.ownedByCurrentUser else { return }
        // Pin the observed inode with a hard link, then re-check the path before unlinking: a
        // replacement player that binds the same path between the probe and the unlink keeps its
        // live socket - we only ever remove an entry that still names the inode this process claimed.
        let trash = path + ".exiting-\(getpid())"
        _ = unlink(trash)
        guard link(path, trash) == 0 else { return }
        let pinned = probe(trash).map { $0.identity == owned && $0.isSocket } ?? false
        let pathStillOwned = probe(path).map { $0.identity == owned } ?? false
        if pinned && pathStillOwned { _ = unlink(path) }
        _ = unlink(trash)
        identity = nil
    }

    /// ENOENT specifically: any other lstat failure leaves the path unclaimed.
    static func absent(_ path: String) -> Bool {
        var st = stat()
        return lstat(path, &st) != 0 && errno == ENOENT
    }
    static let lstatProbe: Prober = { path in
        var st = stat()
        guard lstat(path, &st) == 0 else { return nil }
        #if canImport(Darwin)
        let birth: (sec: Int64, nsec: Int64)? = (Int64(st.st_birthtimespec.tv_sec), Int64(st.st_birthtimespec.tv_nsec))
        #else
        let birth: (sec: Int64, nsec: Int64)? = nil   // no creation time in stat on this platform; the product runs on Darwin
        #endif
        return Probe(identity: OwnedSocketIdentity(device: UInt64(bitPattern: Int64(st.st_dev)), inode: UInt64(st.st_ino), birth: birth),
                     isSocket: (st.st_mode & mode_t(S_IFMT)) == mode_t(S_IFSOCK), ownedByCurrentUser: st.st_uid == getuid())
    }
}

