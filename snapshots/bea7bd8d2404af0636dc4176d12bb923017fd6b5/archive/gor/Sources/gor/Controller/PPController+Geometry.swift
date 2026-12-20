// Controller/PPController+Geometry.swift
// The geometry half of the playback controller: 3D/VR projection and film identity, tracked UI tilt, crop and frame publication. Moved verbatim out of PPController.swift; no logic, name or formatting changed, and every stored property stays in the class body.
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

/// AA6 state, at file scope because the class body lives in PPController.swift. One ramp for the one
/// tracked chrome path; it holds the geometry it is transitioning between, so a pose-only change cannot
/// restart it and a new film must.
private var chromeContainRamp = ChromeContainRamp()

/// AA6: the containment scale across a transition. `identity` is the geometry the ramp is between (the
/// film's own box and layout), A is what the chrome was wearing when that geometry changed, B is the solve
/// for the new geometry taken once at that instant. While the ramp walks, nothing is re-solved.
private struct ChromeContainRamp {
    var identity: [Double] = []
    var from: CGFloat = 1
    var to: CGFloat = 1
    var startedAt: TimeInterval = -1
    var applied: CGFloat = 1

    /// The scale for this frame and the phase for the log. At rest this is the live solve, unchanged from
    /// before AA6; across a transition it is one value between A and B.
    mutating func step(solve: CGFloat, identity: [Double], now: TimeInterval) -> (scale: CGFloat, phase: String) {
        if identity != self.identity {
            self.identity = identity
            // A ramp only for a step that could be seen; a solve that did not move is not a transition.
            if startedAt < 0 || abs(applied - solve) > 1e-6 {
                from = applied
                to = solve
                startedAt = now
            }
        }
        guard startedAt >= 0 else { applied = solve; return (solve, "rest") }
        let duration = Double(ChromeGeometry.containRampSeconds)
        let progress = duration > 0 ? (now - startedAt) / duration : 1
        if progress >= 1 {
            startedAt = -1
            // The ramp lands on B, not on a fresh solve: the pose may have moved during the walk, and
            // re-solving at the landing frame would put that movement into one step. The next frame is at
            // rest and follows the pose exactly as it always has.
            applied = to
            return (to, "rest")
        }
        let value = ChromeGeometry.containBlend(from: from, to: to, progress: progress)
        applied = value
        return (value, "blend")
    }
}

// The declarations below are one contiguous block per declaration, moved byte for byte from
// PPController.swift lines 204-1000. One blank line separates them here; no moved line changed.
extension PPController {
    /// Set camera-wire-gestures (owner 2026-12-06 13:43, item 2): the wireframe's automatic hand-gesture switch
    /// reaches the VR controller through here, always remember=false, so the stored 3D preference is never written
    /// from the wireframe side (Camera/Wireframe.swift, WireGestureAuto).
    func setWireframeHandGestures(_ on: Bool) { vr180Controller?.setWireframeHandGestures(on) }

    /// Set camera-wire-gestures: the hand leg's REAL state. The wireframe compares against this, so a request that some other
    /// path dropped is re-asserted instead of being assumed applied.
    var wireframeHandGesturesOn: Bool { vr180Controller?.handGesturesOn ?? false }

    var vrModeEnabled: Bool { vr180Controller?.vrModeEnabled ?? false }

    var isFlatStereoMode: Bool { vr180Controller?.isFlatStereo ?? false }; var isFlat2D3DMode: Bool { vr180Controller?.isFlat2D3D ?? false }; var filmLooksStereo: Bool { vr180Controller?.filmLooksStereo ?? false }; func osdLine(_ t: String) { vr180Controller?.showOSDLine(t) }; func choose3DProjection() -> String { SingleSwitchRoute.projection(for: vr180Controller?.singleSwitchPlan() ?? .convert2D) }

    var sourceFilmPath:String {let p=vr180Controller?.recognitionPath ?? "";return p.isEmpty ? currentFilePath:p}; var detectedSourceLabel:String {vr180Controller?.detectedStereoKind ?? "2d"}; var sourceSuggestion:String {vr180Controller?.sourceSuggestion ?? "unknown"}

    func applySingleSwitch3D() -> (plan: SingleSwitchRoute.Plan, final: Bool) {if refuseEmbedded("single-switch 3D") {return (.convert2D,false)};return vr180Controller?.applySingleSwitch() ?? (.convert2D, true) }

    var headTrackingEnabled: Bool { vr180Controller?.headTrackingEnabled ?? false }

    var surfaceToolsEnabled: Bool { headTrackingEnabled || blinkLogEnabled || (vr180Controller?.softSurroundSurface ?? false) }

    func setVRModeEnabled(_ enabled: Bool) {
        if refuseEmbedded("VR output") {return}
        vr180Controller?.setVRModeEnabled(enabled)
        if !enabled {offReset();redetectCropAfter3DOff();return}
        (NSApp.delegate as? AppDelegate)?.currentAspectPreset = .defaultAR
        stereoManualAspect=nil;stereoGeometryKey="";stereoRestorePending=false;stereoProjectionBaseAspect=nil
        sourceCropPropertyActive=false;requestRealCrop(CGRect(x:0,y:0,width:1,height:1),newIntent:true);refreshStereoMenuGeometry(force:true);refreshEffectiveGap()
        appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)
    }

    /// The window must fit what plain 2D shows for this film: one eye of a packed stereo source, not the packed frame.
    /// flatUIEyeAspect is the controller's own measured eye aspect; otherwise the packing the crop detector was last told.
    func singleEyeWindowAspect() -> Double? {
        vr180Controller?.flatUIEyeAspect
            ?? CropSourcePacking.singleEyeAspect(packedAspect: nativeVideoAspect, stereo: cropDetector.stereoSBS, topBottom: cropDetector.stereoTopBottom)
    }

    func offReset() {
        let eyeAspect = singleEyeWindowAspect()
        retireSBSFilmFrame()
        (NSApp.delegate as? AppDelegate)?.currentAspectPreset = .defaultAR
        stereoManualAspect=nil;stereoGeometryKey="";stereoRestorePending=false;stereoProjectionBaseAspect=nil
        ipcCommand(#"{"command":["set","video-aspect-override","no"]}"#)
        sourceCropPropertyActive=false;clearOwnedCropFromMenu()
        requestRealCrop(CGRect(x:0,y:0,width:1,height:1),newIntent:true);clearStereoMenuCrop(refit:false);restoreStereoMenuFrame(eyeAspect: eyeAspect);refreshStereoMenuGeometry(force:true)
        appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)
    }

    /// Leaving 3D back to plain 2D. offReset() clears the crop through the menu path, which
    /// marks the menu as owning the selection and blocks automatic detection until some
    /// unrelated event (dimension change, playback restart) fired. A mode change is not a
    /// user crop choice: release that ownership and measure again now, with the 2D packing.
    func redetectCropAfter3DOff() {
        menuCropOwnsSelection=false;manualMenuCropAspect=nil;stereoRestorePending=false
        cropDetector.cancel();cropDetector.resetLastFile()
        // Set ui-transition-hold (owner 2026-12-05 00:00: "you went to 3D, then came back ... no measuring again and again"):
        // back in 2D with the packing the file was settled in, its settled crop goes straight back on, no new scan. Only when
        // that apply is refused (cooldown or the replace rule) does the old measurement run.
        refreshCropSourcePacking()
        if let s = settledCrop, s.path == currentFilePath, s.key == settledCropKey {
            cropRect = nil; lastCropTransitionAt = .distantPast
            transitionCrop(.apply(s.rect), confidence: 1, manual: false)
            if cropRect == s.rect {
                cropPackingNeedsRedetect = false
                print("[CROP-SETTLED] 3d off: settled crop reapplied \(s.rect.debugDescription), no scan")
                // Set fit-hold: the 3D-off reset's own tail can land after this apply (log 19:24); check what mpv and the window show.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.verifyPhysicalCrop(reason: "3d off", attempt: 1) }
                return
            }
            print("[CROP-SETTLED] 3d off: settled crop not reapplied (cropRect=\(String(describing: cropRect))); measuring")
        }
        startAutomaticCropDetection(needsRedetect:true)
    }

    var settledCropKey: String { "stereo=\(cropDetector.stereoSBS) tb=\(cropDetector.stereoTopBottom)" }

    func refreshCropSourcePacking() {
        let packing=vr180Controller?.cropSourcePacking ?? (stereo:false,topBottom:false)
        let viewportOnly=vrModeEnabled || headTrackingEnabled
        guard packing.stereo != cropDetector.stereoSBS || packing.topBottom != cropDetector.stereoTopBottom || viewportOnly != cropDetector.viewportOnly else {return}
        cropDetector.cancel();cropDetector.resetLastFile()
        cropPackingNeedsRedetect=true
        cropDetector.stereoSBS=packing.stereo;cropDetector.stereoTopBottom=packing.topBottom;cropDetector.viewportOnly=viewportOnly
        print("[cropdetect] source packing stereo=\(packing.stereo) tb=\(packing.topBottom) outputVR=\(vrModeEnabled)")
    }

    func setVRModeManually(_ enabled: Bool) {
        if refuseEmbedded("VR output") {return}
        vr180Controller?.noteManualEnabled(enabled)
        if !enabled {offReset();redetectCropAfter3DOff();return}
        stereoManualAspect=nil;stereoGeometryKey="";stereoRestorePending=false;stereoProjectionBaseAspect=nil
        refreshStereoMenuGeometry(force:true);refreshCropSourcePacking()
        refreshEffectiveGap();appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)
    }

    func select3DOutput(_ mode:String) {if embeddedBackend {guard let output=ThreeDOutput(rawValue:mode) else {nativeStereoRefusal("native entry: unknown output");return};dispatchNativeStereoIntent(.setOutput(output));return};if refuseEmbedded("3D output "+mode) {return};vr180Controller?.applySourceOutput(mode);if mode=="off" {offReset();redetectCropAfter3DOff();return};clearStereoMenuCrop(refit:false);refreshStereoMenuGeometry(force:true);appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)}

    func selectManualSource(_ value:String) {if embeddedBackend {guard ["vr180","vr180:swap","vr180_tb","vr180_tb:swap"].contains(value) else {nativeStereoRefusal("native entry: source choice unavailable");return};dispatchNativeStereoIntent(.setSource(SourceFormatChoice.source(value)));return};if refuseEmbedded("3D source format") {return};vr180Controller?.applyManualSource(value,enable:false);refreshStereoMenuGeometry(force:true)}

    func selectVRProjection(_ kind: String) {
        if embeddedBackend {
            switch kind {
            case "vr180": dispatchNativeStereoIntent(.setSource(ThreeDSource(.vr180SBS)))
            case "vr180-tb": dispatchNativeStereoIntent(.setSource(ThreeDSource(.vr180TB)))
            case "mono": dispatchNativeStereoIntent(.setOutput(.off))
            default: nativeStereoRefusal("native entry: projection choice unavailable")
            }
            return
        }
        if refuseEmbedded("VR projection "+kind) {return}
        (NSApp.delegate as? AppDelegate)?.currentAspectPreset = .defaultAR
        stereoManualAspect = nil; stereoGeometryKey = ""; stereoRestorePending = false; stereoProjectionBaseAspect = nil
        ipcCommand(#"{"command":["set","video-aspect-override","no"]}"#)
        vr180Controller?.selectProjection(kind)
        refreshStereoMenuGeometry(force:true)
        refreshCropSourcePacking()
        cropDetector.cancel();cropDetector.resetLastFile()
        startAutomaticCropDetection(needsRedetect:true)
        refreshEffectiveGap()
        appliedVideoFrame = .zero; appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds:bounds)
    }

    func toggleHeadTracking()          {if refuseEmbedded("camera head tracking") {return}; _ = vr180Controller?.toggleHeadTracking() }

    var swapEyes: Bool { vr180Controller?.swapEyes ?? false }

    func uiDepthPlacement(eyeWidth:CGFloat,scale:CGFloat) -> (CGFloat,CGFloat) {
        let pixels=Double(eyeWidth*scale),factor=ThreeDSubtitleDepth.dial(vr180Controller?.subtitleDepthPoints ?? 1)
        let p=StereoDepth.placeDepth(disparityPX:-pixels*0.008*factor,
            distanceMM:vr180Controller?.depthDistanceMM,mmPerPX:VRDistance.mmPerPx(),swapEyes:swapEyes)
        return (CGFloat(p.left)/max(1,scale),CGFloat(p.right)/max(1,scale))
    }

    func toggleSwapEyes()              {if refuseEmbedded("stereo eye swap") {return}; _ = vr180Controller?.toggleSwapEyes(); applySubtitleDepthOffset() }

    var blinkLogEnabled: Bool { vr180Controller?.blinkLogEnabled ?? false }

    func toggleBlinkLog()              {if refuseEmbedded("camera blink control") {return};_ = vr180Controller?.toggleBlinkLog() }

    func recenterHeadTracking() {
        // Pose/view reset must not discard verified bars or the accepted film frame.
        vr180Controller?.recenterHeadTracking()
    }

    func adjustBaseIPD(by delta: Double) {if refuseEmbedded("stereo IPD") {return}; vr180Controller?.adjustBaseIPD(by: delta) }

    /// Shared shipped value: parsed once from the same bundled vr180-look.lua
    /// the shader runs (via the app's own vendor resolver), so the Swift
    /// eye-band geometry cannot silently diverge from the shader. The traced
    /// value + source are asserted against the selftest's own parse of the
    /// shipped lua. Bands: left_end = 0.5 - gap*0.25, right_start = 0.5 +
    /// gap*0.25 (vr180-look.lua, PURE_LOOK disabled).
    static let vrPhysicalGap: (value: Double, source: String) = {
        if let text = try? String(contentsOfFile: GORResources.vendorPath("mpv/scripts/vr180-look.lua"), encoding: .utf8),
           let m = text.range(of: #"VR_PHYSICAL_GAP_FRAC\s*=\s*([0-9.]+)"#, options: .regularExpression),
           let eq = text[m].lastIndex(of: "="),
           let v = Double(text[m][text[m].index(after: eq)...].trimmingCharacters(in: .whitespaces)) {
            return (v, "lua")
        }
        return (0.0125, "fallback")
    }()

    func setTrackedUITilt(_ roll: Double) {
        guard Thread.isMainThread else {DispatchQueue.main.async { [weak self] in self?.setTrackedUITilt(roll) };return}
        trackedUIRoll=roll.isFinite ? roll:0; applyTrackedUITilt()
    }

    func updateUIChromeClip(hostLayer: CALayer, rect: CGRect, eyeShift: CGFloat, replicating: Bool) {
        lastChromeClip = (rect, replicating ? eyeShift : 0)
        chromeClipHost = hostLayer
        applyUIChromeClip(hostLayer: hostLayer)
    }

    func refreshTilingClipMask() {
        guard Thread.isMainThread else { DispatchQueue.main.async { [weak self] in self?.refreshTilingClipMask() }; return }
        if let host = chromeClipHost { applyUIChromeClip(hostLayer: host) }
    }

    func applyUIChromeClip(hostLayer: CALayer) {
        guard let last = lastChromeClip else { return }
        let clip = tilingContentClip.map { GorFitRect(x: $0.origin.x, y: $0.origin.y, w: $0.width, h: $0.height) }
        // Each eye is translated to its own position FIRST, then intersected separately with the same
        // fixed tiling clip (eyeClips): shifting an already-clipped rect would push the second eye out
        // of the cell or drop its valid in-cell part. replicating=false stored eyeShift 0 -> one eye.
        // != 0, not > 0: a negative eye shift keeps its second eye.
        let rects = GorPlayerTiling.eyeClips(
            rect: GorFitRect(x: last.rect.origin.x, y: last.rect.origin.y, w: last.rect.width, h: last.rect.height),
            eyeShift: last.eyeShift != 0 ? last.eyeShift : nil, tilingClip: clip)
        let path = CGMutablePath()
        for r in rects { path.addRect(CGRect(x: r.x, y: r.y, width: r.w, height: r.h)) }
        uiChromeMask.path = path
        uiChromeMask.fillColor = NSColor.black.cgColor
        uiChromeMask.frame = hostLayer.bounds
        hostLayer.mask = uiChromeMask
    }

    /// The legacy preview path keeps its own target (the film rail). The rule itself lives in
    /// ChromeGeometry.containmentScale so the tracked path and this one cannot drift apart.
    func legacyPreviewRotatedFitScale(rect: CGRect, center: NSPoint, angle: Double, offset: NSPoint, target: CGRect) -> CGFloat {
        ChromeGeometry.containmentScale(rect, center: center, angle: angle, offset: offset, target: target)
    }

    func applyLegacyPreviewUITilt() {
        let shared=subtitleView.trackedOverlayPlacement(in:self)
        let angle=shared?.placement.angle ?? -trackedUIRoll,c=CGFloat(cos(angle)),s=CGFloat(sin(angle))
        let pivot=shared?.center ?? trackedUICenter
        let correction=NSPoint(x:shared.map{CGFloat($0.placement.leftX)-trackedUILeftOffset} ?? 0,
                               y:shared.map{CGFloat($0.placement.leftY)} ?? 0)
        let replica=NSPoint(x:shared.map{CGFloat($0.placement.replicaX)} ?? vrControlMirrorShift,
                            y:shared.map{CGFloat($0.placement.replicaY)} ?? 0)
        let fitScale:CGFloat
        if abs(angle)>1e-10 {
            var scale=legacyPreviewRotatedFitScale(rect:controlChromeBounds,center:NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y),
                                      angle:angle,offset:correction,target:controlChromeBounds)
            for source in vrControlInput.sources {
                let rect=source.convert(source.bounds,to:self)
                scale=min(scale,legacyPreviewRotatedFitScale(rect:rect,center:NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y),
                                                angle:angle,offset:correction,target:controlChromeBounds))
            }
            let rightCenter=NSPoint(x:pivot.x+trackedUILeftOffset+replica.x,y:pivot.y+replica.y)
            let rightTarget=controlChromeBounds.offsetBy(dx:replica.x,dy:replica.y)
            for mirror in vrControlMirrorLayers where vrControlMirrorOn {
                let rect=mirror.frame.offsetBy(dx:vrControlMirrorClip.minX,dy:vrControlMirrorClip.minY)
                scale=min(scale,legacyPreviewRotatedFitScale(rect:rect,center:rightCenter,angle:angle,offset:correction,target:rightTarget))
            }
            fitScale=scale
        } else {
            fitScale=1
        }
        trackedUITiltFitScale=fitScale
        func transform(at point:NSPoint,center:NSPoint)->CGAffineTransform {
            let x=point.x-center.x,y=point.y-center.y
            return CGAffineTransform(a:c*fitScale,b:s*fitScale,c:-s*fitScale,d:c*fitScale,
                                     tx:fitScale*(c*x-s*y)-x+correction.x,ty:fitScale*(s*x+c*y)-y+correction.y)
        }
        CATransaction.begin();CATransaction.setDisableActions(true)
        for source in vrControlInput.sources {
            source.wantsLayer=true; guard let l=source.layer else {continue}
            let anchor=NSPoint(x:source.bounds.minX+l.anchorPoint.x*source.bounds.width,y:source.bounds.minY+l.anchorPoint.y*source.bounds.height)
            l.setAffineTransform(transform(at:source.convert(anchor,to:self),center:NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y)))
        }
        for mirror in vrControlMirrorLayers {
            let p=NSPoint(x:mirror.position.x+vrControlMirrorClip.minX,y:mirror.position.y+vrControlMirrorClip.minY)
            let center=NSPoint(x:pivot.x+trackedUILeftOffset+vrControlMirrorShift,y:pivot.y)
            var t=transform(at:p,center:center)
            t.tx += replica.x-vrControlMirrorShift;t.ty += replica.y
            mirror.setAffineTransform(t)
        }
        var chrome=CATransform3DMakeRotation(CGFloat(angle),0,0,1)
        chrome.m11*=fitScale;chrome.m12*=fitScale;chrome.m21*=fitScale;chrome.m22*=fitScale
        chrome.m41=pivot.x-fitScale*(c*pivot.x-s*pivot.y)+trackedUILeftOffset+correction.x
        chrome.m42=pivot.y-fitScale*(s*pivot.x+c*pivot.y)+correction.y
        vrChromeContainer.sublayerTransform=chrome
        vrChromeReplicator.instanceTransform=CATransform3DMakeTranslation(replica.x,replica.y,0)
        vrChromeContainer.mask=(abs(angle)>1e-10 || vrControlMirrorOn) ? vrChromeMask:nil
        vrControlMirrorRoot.masksToBounds=vrControlMirrorOn
        spineUI.setTrackedUITilt(angle,center:spineUI.convert(pivot,from:self),translation:correction,replica:replica,fitScale:fitScale)
        vrControlInput.eyeShift=replica.x;vrControlInput.eyeShiftY=replica.y;vrControlInput.tiltTranslation=correction
        vrControlInput.roll=angle;vrControlInput.tiltCenter=NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y);vrControlInput.tiltScale=fitScale
        vrControlInput.stereo=vrControlMirrorOn; vrControlInput.active=vrControlMirrorOn || abs(angle)>1e-10
        CATransaction.commit()
    }

    func clipFilmLayer(_ layer:CALayer,anchor:NSPoint,localAnchor:NSPoint,transform:CGAffineTransform,clip:CGRect) {
        let key=ObjectIdentifier(layer)
        let entry=filmBandMasks[key] ?? (layer,layer.mask,CAShapeLayer())
        let mask=entry.2,path=CGMutablePath(),t=transform
        let det=t.a*t.d-t.b*t.c
        guard abs(det)>1e-12 else{return}
        for (index,p) in [NSPoint(x:clip.minX,y:clip.minY),NSPoint(x:clip.maxX,y:clip.minY),NSPoint(x:clip.maxX,y:clip.maxY),NSPoint(x:clip.minX,y:clip.maxY)].enumerated() {
            let x=p.x-anchor.x-t.tx,y=p.y-anchor.y-t.ty
            let q=NSPoint(x:localAnchor.x+(t.d*x-t.c*y)/det,y:localAnchor.y+(-t.b*x+t.a*y)/det)
            if index==0 {path.move(to:q)} else {path.addLine(to:q)}
        }
        path.closeSubpath();mask.path=path;mask.fillColor=NSColor.black.cgColor
        mask.frame=layer.bounds;mask.mask=entry.1;layer.mask=mask;filmBandMasks[key]=entry
    }

    func requestFilmIdentity() {
        filmIdentityQuery+=1;if filmIdentityQuery>=9_195_000 {filmIdentityQuery=9_194_001}
        if let bytes=try? JSONSerialization.data(withJSONObject:["command":["get_property","path"],"request_id":filmIdentityQuery]),let text=String(data:bytes,encoding:.utf8) {persistentConnection.write(text)}
    }

    func acceptFilmIdentityReply(_ id:Int,_ data:Any?) {
        guard id==filmIdentityQuery,let path=data as? String,!path.isEmpty else{return}
        setFilmFrameIdentity(path)
    }

    func setFilmFrameIdentity(_ path:String) {
        guard !path.isEmpty else{return}
        let changed=filmFramePath != path || filmIdentityPending
        guard changed else{return}
        let pending=pendingFilmFrame[path]
        filmFramePath=path;filmIdentityPending=false;filmIdentityAt=Date()
        clearCommittedFilmFrame();pendingFilmFrame.removeAll()
        traceFilmUI("identity:current",receiptPath:path)
        if let pending {noteFilmFrame(pending)}
        // Read/replay the already accepted Lua receipt, never change its geometry.
        persistentConnection.write(#"{"command":["script-message-to","vr180_look","vr180-look-republish-film-frame"]}"#)
        // mpv can suppress an unchanged user-data observation; explicitly read the accepted value.
        persistentConnection.write(#"{"command":["get_property","user-data/vr180-look/film-frame"],"request_id":9195001}"#)
    }

    func clearCommittedFilmFrame() {
        let hadFrame=committedFilmFrame != nil;committedFilmFrame=nil
        if hadFrame {appliedVideoFrame = .zero;appliedVideoFrameWindowSize = .zero;applyVideoFrame(bounds:bounds)}
        applyTrackedUITilt()
    }

    func retireSBSFilmFrame() {
        if committedFilmFrame?["layout"]==3 {clearCommittedFilmFrame()}
        pendingFilmFrame=pendingFilmFrame.filter {($0.value["layout"] as? NSNumber)?.doubleValue != 3}
        traceFilmUI("mode-exit:retired-sbs")
    }

    func noteFilmFrame(_ data:Any?) {
        if filmFirstReceiptAt == .distantPast {filmFirstReceiptAt=Date()}
        guard let value=data as? [String:Any],let path=value["path"] as? String,!path.isEmpty else {
            clearCommittedFilmFrame();traceFilmUI("FILM-FRAME-REJECT missing=path");return
        }
        if path != filmFramePath || filmIdentityPending {
            let sequence=(value["sequence"] as? NSNumber)?.doubleValue ?? -1
            let previous=(pendingFilmFrame[path]?["sequence"] as? NSNumber)?.doubleValue ?? -2
            if sequence>=previous {pendingFilmFrame[path]=value}
            if pendingFilmFrame.count>4 {pendingFilmFrame=pendingFilmFrame.filter {$0.key==path}}
            traceFilmUI("pending:path",receiptPath:path);return
        }
        var fields:[String:Double]=[:]
        for key in ["sequence","scale","angle","leftX","leftY","replicaX","replicaY","width","height","frameW","frameH","baseX","baseY","layout","instances","clipX","clipY","clipW","clipH"] {
            guard let number=value[key] as? NSNumber,number.doubleValue.isFinite else {
                clearCommittedFilmFrame();traceFilmUI("FILM-FRAME-REJECT missing="+key,receiptPath:path);return
            }
            fields[key]=number.doubleValue
        }
        // Block dia-20261207-1545 D2: the per-eye picture rectangles the shader side published (optional; absent on one-instance frames).
        for key in ["eyeLx","eyeLy","eyeLw","eyeLh","eyeRx","eyeRy","eyeRw","eyeRh"] {
            if let number=value[key] as? NSNumber,number.doubleValue.isFinite {fields[key]=number.doubleValue}
        }
        guard fields["scale"]!>0,fields["width"]!>0,fields["height"]!>0 else {
            clearCommittedFilmFrame();traceFilmUI("FILM-FRAME-REJECT missing=positive-geometry",receiptPath:path);return
        }
        if let previous=filmFrameSequenceFloor[path],fields["sequence"]!<previous {
            traceFilmUI("FILM-FRAME-REJECT stale-sequence",receiptPath:path);return
        }
        if fields["layout"]==3,(!vrModeEnabled || vr180Controller?.expectsSBSFilmFrame != true) {
            traceFilmUI("FILM-FRAME-REJECT retired-sbs-mode",receiptPath:path);return
        }
        // Owner 2026-12-17 13:43 item 4: an instance-count change IS a layout change. A receipt whose only difference was
        // instances 2 -> 1 (the 3D picture dropping to a single 2D frame) used to leave the chrome replicating and the wire drawing
        // its two eye bands over one picture, so the right band showed the wire twice while the picture was already 2D. The
        // published per-eye rectangles belong to the same layout and are compared with it.
        let layoutKeys = ["frameW", "frameH", "baseX", "baseY", "layout", "instances",
                          "eyeLx", "eyeLy", "eyeLw", "eyeLh", "eyeRx", "eyeRy", "eyeRw", "eyeRh"]
        let geometryChanged = layoutKeys.contains { committedFilmFrame?[$0] != fields[$0] }
        filmFrameSequenceFloor[path]=fields["sequence"]!
        if filmFrameSequenceFloor.count>64 {filmFrameSequenceFloor=filmFrameSequenceFloor.filter {$0.key==path}}
        committedFilmFrame=fields
        if geometryChanged {appliedVideoFrame = .zero;applyVideoFrame(bounds:bounds)}
        applyTrackedUITilt();traceFilmUI("committed:receipt",receiptPath:path)
    }

    func applyTrackedUITilt() {
        if vr180Controller?.usesLegacyPreviewChrome == true {subtitleView.setCommittedFilmFrame(committedFilmFrame,origin:subtitleView.frame.origin,output:bounds.size);restoreFilmBandMasks();vrControlInput.fixedEyeBand=nil;spineUI.setTrackedUIOutputClip(nil);applyLegacyPreviewUITilt();return}
        // The film publisher is the only flat pose/fit authority. No ink-safety pivot
        // or independent UI fitting may alter the film-relative control geometry.
        let frame=committedFilmFrame
        subtitleView.setCommittedFilmFrame(frame,origin:subtitleView.frame.origin,output:bounds.size)
        let angle=frame?["angle"] ?? 0,c=CGFloat(cos(angle)),s=CGFloat(sin(angle))
        let pivot=NSPoint(x:controlChromeBounds.midX-trackedUILeftOffset,y:controlChromeBounds.midY)
        let liveRawFitScale=CGFloat(frame?["scale"] ?? 1)
        let w=bounds.width,h=bounds.height
        let topBottom=frame?["layout"] == 1
        let band=frame.map {CGRect(x:CGFloat($0["clipX"]!)*w,y:(1-CGFloat($0["clipY"]!)-CGFloat($0["clipH"]!))*h,
                                  width:CGFloat($0["clipW"]!)*w,height:CGFloat($0["clipH"]!)*h)} ?? .zero
        if !topBottom {restoreFilmBandMasks()}
        let liveCorrection=frame.map {NSPoint(x:CGFloat($0["leftX"]!)*w-controlChromeBounds.midX,
                                           y:(1-CGFloat($0["leftY"]!))*h-controlChromeBounds.midY)} ?? .zero
        let liveReplica=frame.map {NSPoint(x:CGFloat($0["replicaX"]!)*w,y:-CGFloat($0["replicaY"]!)*h)} ?? NSPoint(x:vrControlMirrorShift,y:0)
        // Block 2500: in 3D SBS zoom the tilt uses the overlay's pre-zoom scale, anchor and eye shift
        // (ThreeDZoomHold); outside it these are the live values, unchanged.
        var held = (raw: liveRawFitScale, correction: liveCorrection, replica: liveReplica, relayout: false)
        if let f = frame, f["layout"] != 1 {
            held = threeDZoomHold.tilt(raw: liveRawFitScale, correction: liveCorrection, replica: liveReplica,
                                       film: visiblePictureBounds, angle: angle, chrome: controlChromeBounds, view: bounds)
        }
        let rawFitScale = held.raw, correction = held.correction, replica = held.replica
        if held.relayout { needsLayout = true }
        // UI containment (owner 18:12, block 2456 item 1; owner 19:07): the four transformed corners
        // of the chrome rect stay inside the screen at a non-zero rotation. This is the legacy preview
        // path's own fit (legacyPreviewRotatedFitScale, :211) applied to the tracked path - no second
        // mechanism. The tracked transform also multiplies the chrome by rawFitScale, so the target is
        // the screen divided by it: with the plain screen the rect would be shrunk twice. At angle 0
        // the scale stays 1 and the zoom overlay keeps its clipped growth (the owner's 18:56 rule).
        let padTarget=ChromeGeometry.containTargetRect(bounds:bounds,rawFitScale:rawFitScale)
        let containSolve=abs(angle) > 1e-10
            ? ChromeGeometry.containmentScale(controlChromeBounds,
                                             center:NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y),
                                             angle:Double(angle),offset:correction,target:padTarget)
            : 1
        // AA6 (owner 2026-12-15 21:44, via main: "the ui wobbles inside the window until it finds its place"):
        // the solve above is a max over extents that move with the pose, so applying it every frame during a
        // transition chases a piecewise curve. Across a transition one value is applied: A to B, linear in the
        // eased time, with B taken once when the geometry changed. At rest nothing changes.
        let rampStep=chromeContainRamp.step(solve:containSolve,
                                            identity:[frame?["frameW"] ?? 0,frame?["frameH"] ?? 0,
                                                      frame?["baseX"] ?? 0,frame?["baseY"] ?? 0,
                                                      frame?["layout"] ?? 0],
                                            now:ProcessInfo.processInfo.systemUptime)
        let containScale=rampStep.scale
        // The series a run has to show: one line per frame while a transition walks, so the scale is read
        // frame by frame and its monotonicity is measured, not asserted. solve= is the value AA6 deliberately
        // does not apply during the walk.
        if rampStep.phase != "rest" {
            print(String(format: "[UI-CONTAIN-SERIES] t=%.3f phase=%@ scale=%.4f raw=%.4f solve=%.4f angle=%.1f",
                         ProcessInfo.processInfo.systemUptime, rampStep.phase, Double(containScale),
                         Double(rawFitScale), Double(containSolve), angle * 180 / .pi))
        }
        let fitScale=rawFitScale*containScale
        trackedUITiltFitScale=fitScale
        func transform(at point:NSPoint,center:NSPoint)->CGAffineTransform {
            let x=point.x-center.x,y=point.y-center.y
            return CGAffineTransform(a:c*fitScale,b:s*fitScale,c:-s*fitScale,d:c*fitScale,
                                     tx:fitScale*(c*x-s*y)-x+correction.x,ty:fitScale*(s*x+c*y)-y+correction.y)
        }
        CATransaction.begin();CATransaction.setDisableActions(true)
        for source in vrControlInput.sources {
            source.wantsLayer=true; guard let l=source.layer else {continue}
            let anchor=NSPoint(x:source.bounds.minX+l.anchorPoint.x*source.bounds.width,y:source.bounds.minY+l.anchorPoint.y*source.bounds.height)
            let globalAnchor=source.convert(anchor,to:self)
            let t=transform(at:globalAnchor,center:NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y))
            l.setAffineTransform(t)
            if topBottom {clipFilmLayer(l,anchor:globalAnchor,localAnchor:anchor,transform:t,clip:band)}
        }
        for mirror in vrControlMirrorLayers {
            let p=NSPoint(x:mirror.position.x+vrControlMirrorClip.minX,y:mirror.position.y+vrControlMirrorClip.minY)
            let center=NSPoint(x:pivot.x+trackedUILeftOffset+vrControlMirrorShift,y:pivot.y)
            var t=transform(at:p,center:center)
            t.tx += replica.x-vrControlMirrorShift;t.ty += replica.y
            mirror.setAffineTransform(t)
            if topBottom {
                let local=NSPoint(x:mirror.bounds.midX,y:mirror.bounds.midY)
                clipFilmLayer(mirror,anchor:p,localAnchor:local,transform:t,clip:band.offsetBy(dx:replica.x,dy:replica.y))
            }
        }
        var chrome=CATransform3DMakeRotation(CGFloat(angle),0,0,1)
        chrome.m11*=fitScale;chrome.m12*=fitScale;chrome.m21*=fitScale;chrome.m22*=fitScale
        chrome.m41=pivot.x-fitScale*(c*pivot.x-s*pivot.y)+trackedUILeftOffset+correction.x
        chrome.m42=pivot.y-fitScale*(s*pivot.x+c*pivot.y)+correction.y
        vrChromeContainer.sublayerTransform=chrome
        vrChromeReplicator.instanceTransform=CATransform3DMakeTranslation(replica.x,replica.y,0)
        if topBottom {vrChromeMask.frame=band;vrChromeContainer.mask=vrChromeMask}
        else {vrChromeContainer.mask=frame == nil && vrControlMirrorOn ? vrChromeMask:nil}
        vrControlMirrorRoot.masksToBounds=frame == nil && vrControlMirrorOn
        if frame != nil {layer?.mask=nil}
        spineUI.setTrackedUITilt(angle,center:spineUI.convert(pivot,from:self),translation:correction,replica:replica,fitScale:fitScale,clipToBounds:frame == nil)
        spineUI.setTrackedUIOutputClip(topBottom ? spineUI.convert(band,from:self):nil)
        vrControlInput.fixedEyeBand=topBottom ? band:nil
        vrControlInput.eyeShift=replica.x;vrControlInput.eyeShiftY=replica.y;vrControlInput.tiltTranslation=correction
        vrControlInput.roll=angle;vrControlInput.tiltCenter=NSPoint(x:pivot.x+trackedUILeftOffset,y:pivot.y);vrControlInput.tiltScale=fitScale
        vrControlInput.stereo=vrControlMirrorOn; vrControlInput.active=vrControlMirrorOn || frame != nil
        CATransaction.commit()
        traceFilmUI(frame == nil ? (missingFlatFilmBounds(in:bounds) == nil ? "consumer:no-frame":"fallback:current-flat-film-rail-placement-only"):"consumer:applied")
    }

    func suspendPresentationForQuit() {
        guard !presentationIsQuitting else { return }
        presentationIsQuitting = true
        ipcClient.closeLatestPose()
        cancelCropDetection() // terminal detection stop, including queued freshness followthrough
        cursorTimer?.invalidate(); cursorTimer = nil
        testScrollHarnessGeneration &+= 1
        vrControlInput.active = false
    }

    func refreshVRControlMirrors() {
        guard Thread.isMainThread, !presentationIsQuitting, !vrControlMirrorRefreshing else { return }
        vrControlMirrorRefreshing = true
        defer { vrControlMirrorRefreshing = false;applyTrackedUITilt() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Every in-player panel (browsers, menus, music/IPTV, transient overlays) shares the live
        // mirrored input route. Exclude the already-replicated subtitle canvas and core chrome owners.
        let panels = subviews.filter {
            $0 !== spineUI && $0 !== sidebarUI && $0 !== subtitleView && $0 !== vrControlInput && !$0.isHidden
        }
        let sources = spineUI.vrControlViews + [sidebarUI] + panels
        vrControlInput.host = self
        vrControlInput.onInteraction = { [weak self] in self?.vrMirrorThrottle.noteInteraction(now: ProcessInfo.processInfo.systemUptime); self?.claimFocusForClick(); self?.wakeUI() }
        for source in sources {
            let key=ObjectIdentifier(source), target=vrControlMirrorOn ? vrControlSourceOffset : 0
            let previous=vrShiftedFrames[key]
            let priorOffset=(previous?.0 == source.frame) ? (previous?.1 ?? 0) : 0
            if abs(target-priorOffset)>1e-10 {source.frame.origin.x += target-priorOffset}
            vrShiftedFrames[key]=(source.frame,target)
        }
        vrControlInput.sources = sources
        vrControlInput.eyeShift = vrControlMirrorShift; vrControlInput.eyeClip = vrControlMirrorClip
        vrControlInput.active = vrControlMirrorOn
        vrControlInput.frame = bounds
        if vrControlInput.superview !== self { addSubview(vrControlInput, positioned: .above, relativeTo: nil) }
        vrControlMirrorRoot.isHidden = !vrControlMirrorOn
        guard vrControlMirrorOn, let host = layer else {
            vrControlPixelEvidenceSaved = false
            CATransaction.commit()
            return
        }
        vrControlMirrorRoot.frame = vrControlMirrorClip
        vrControlMirrorRoot.masksToBounds = true
        while vrControlMirrorLayers.count < sources.count {
            let mirror = CALayer(); vrControlMirrorRoot.addSublayer(mirror); vrControlMirrorLayers.append(mirror)
        }
        for mirror in vrControlMirrorLayers {mirror.isHidden=true} // Never publish an untilted staging transform.
        var rendered = 0
        vrPipMirrorIndex = sources.firstIndex { $0 is CameraPipView } ?? -1
        for (index, source) in sources.enumerated() {
            let mirror = vrControlMirrorLayers[index]
            var ancestor: NSView? = source
            var visible = true
            var alpha: CGFloat = 1
            while let view = ancestor, view !== self {
                visible = visible && !view.isHidden
                alpha *= view.alphaValue
                ancestor = view.superview
            }
            let sourceRect = source.convert(source.bounds, to: self)
            let placed = sourceRect.offsetBy(dx: vrControlMirrorShift - vrControlMirrorClip.minX, dy: -vrControlMirrorClip.minY)
            if visible, alpha > 0.01, sourceRect.width > 0, sourceRect.height > 0, mirror.contents != nil,
               !vrMirrorThrottle.shouldRender(slot: index, id: ObjectIdentifier(source), stamp: VRMirrorStamp.of(source),
                                              hasContents: true, now: ProcessInfo.processInfo.systemUptime) {
                mirror.bounds=CGRect(origin:.zero,size:placed.size);mirror.position=NSPoint(x:placed.midX,y:placed.midY); mirror.opacity = vrMirrorOpacity(Float(alpha), index: index); mirror.isHidden = false; rendered += 1; continue // unchanged: keep pixels
            }
            guard visible, alpha > 0.01, sourceRect.width > 0, sourceRect.height > 0,
                  let rep = source.bitmapImageRepForCachingDisplay(in: source.bounds) else {
                mirror.isHidden = true
                continue
            }
            source.cacheDisplay(in: source.bounds, to: rep)
            guard let image = rep.cgImage else { mirror.isHidden = true; continue }
            mirror.contents = image
            mirror.contentsScale = window?.backingScaleFactor ?? 2; mirror.contentsGravity = .resize
            mirror.bounds=CGRect(origin:.zero,size:placed.size);mirror.position=NSPoint(x:placed.midX,y:placed.midY); mirror.opacity = vrMirrorOpacity(Float(alpha), index: index); mirror.isHidden = false; rendered += 1
        }
        // Keep above the video and ordinary AppKit overlays, without stealing input.
        if vrControlMirrorRoot.superlayer !== host { host.addSublayer(vrControlMirrorRoot) }
        vrControlMirrorRoot.zPosition = 10_001
        applyTrackedUITilt() // Publish the final transform inside the same transaction as pixel/frame changes.
        CATransaction.commit()
        CATransaction.flush() // Diagnostic reads only the committed rigid placement.
        if GeomTrace.on, rendered > 0, !vrControlPixelEvidenceSaved,
           let evidence = bitmapImageRepForCachingDisplay(in: bounds) {
            cacheDisplay(in: bounds, to: evidence)
            if let png = evidence.representation(using: .png, properties: [:]) {
                let path = NSTemporaryDirectory() + "gor-vr-controls-\(ProcessInfo.processInfo.processIdentifier).png"
                if (try? png.write(to: URL(fileURLWithPath: path), options: .atomic)) != nil {
                    vrControlPixelEvidenceSaved = true
                    GeomTrace.log("vrControlImage", String(format: #"{"k":"vrControlImage","path":"%@","w":%d,"h":%d,"verified":false}"#,
                        path, evidence.pixelsWide, evidence.pixelsHigh))
                }
            }
        }
        GeomTrace.logChanged("vrControlPixels", String(format: #"{"k":"vrControlPixels","sources":%d,"rendered":%d,"right":[%.1f,%.1f,%.1f,%.1f]}"#,
            sources.count, rendered, vrControlMirrorClip.minX, vrControlMirrorClip.minY,
            vrControlMirrorClip.width, vrControlMirrorClip.height))
    }

    /// The eye aspect every stereo window plan uses: in 2D->3D the film's eye aspect x (1 - 2 x margin), otherwise unchanged.
    func d3CroppedEyeAspect(_ a: Double?) -> Double? {
        guard let a else { return nil }
        return isFlat2D3DMode && liveD3Margin > 0 ? a * (1 - 2 * liveD3Margin) : a
    }

    /// Effective gap: the shader's live value when published and positive;
    /// a live 0 (pure-look) or a missing value falls through to the bundled
    /// lua parse ONLY when no publication exists at all; no publication and
    /// no parse = nil (no replication without a sourced value).
    var effectiveVrGap: (value: Double, source: String)? {
        if let v = liveGapFrac { return v > 0 ? (v, "live") : nil }
        if Self.vrPhysicalGap.source == "lua" { return Self.vrPhysicalGap }
        return nil
    }

    /// Trace label for the gap source: live / pure (live 0) / lua / none.
    var vrGapSourceLabel: String {
        if let v = liveGapFrac { return v > 0 ? "live" : "pure" }
        if Self.vrPhysicalGap.source == "lua" { return "lua" }
        return "none"
    }

    /// Live gap publication from vr180-look.lua (init + every tune): the one
    /// effective value. Mid-session tuning refreshes the chrome through the
    /// same geometry path - no stale replicas.
    /// Block 2502g: the vr180-look zoom as the overlay reads it. manual_fov is a delta in degrees on the look's
    /// 135-degree base (vr180-look.lua:46, 48); the magnification is in PhotonFont.vrFovScale. Read-only: this
    /// never writes back to the look and never feeds the window growth.
    func noteManualFov(_ data: Any?) {
        let v: Double
        if let s = data as? String, let d = Double(s) { v = d }
        else if let n = data as? NSNumber { v = n.doubleValue }
        else { return }
        guard v.isFinite, abs(v - vrManualFov) > 0.01 else { return }
        vrManualFov = v
        needsLayout = true
    }

    func noteVrGapPublication(_ data: Any?) {
        let v = Self.parseGapPublication(data)
        guard v != liveGapFrac else { return }
        liveGapFrac = v
        refreshStereoMenuGeometry(force:true)
        guard vrModeEnabled else { return }
        appliedVideoFrame = .zero
        appliedVideoFrameWindowSize = .zero
        applyVideoFrame(bounds: bounds)
    }

    /// Re-read the shader's live gap publication on VR entry (the observed
    /// property feed keeps it live after that).
    func refreshEffectiveGap() {
        liveGapFrac = nil
        let lines = ipcClient.queryBatch(
            #"{"command":["get_property","user-data/vr180-look/physical-gap-frac"]}"#, timeout: 0.3)
        for line in lines {
            guard let data = line.data(using: .utf8),
                  let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  reply["error"] as? String == "success" else { continue }
            if let v = Self.parseGapPublication(reply["data"]) { liveGapFrac = v }
        }
    }
}
