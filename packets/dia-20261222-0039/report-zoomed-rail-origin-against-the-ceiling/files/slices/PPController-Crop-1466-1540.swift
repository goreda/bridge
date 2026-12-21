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
        // Block 2502h: the ceiling is the SCREEN - visibleFrame in window mode, frame in fullscreen - and never the
        // window; the rail is clamped to it and the window grows only as far as it allows.
        let screenFrame = (window?.screen ?? NSScreen.main)?.frame ?? CGRect(origin: .zero, size: bounds.size)
        let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)
        let railClip = ceilingRect.size
        var spineChromeBounds = PhotonFont.chromeRail(for: chromeBounds, screen: railClip)
        // Block 2502h: the vr180-look fov IS the 3D zoom. manual_fov is a delta in degrees on the look's 135-degree
        // base (vr180-look.lua:46, 48); the magnification is tan(67.5)/tan(fov/2) (PhotonFont.vrFovScale). Only the
        // height is scaled, and only up to the screen ceiling.
        if fovScale > 1.0001 {
            let h = min(spineChromeBounds.height * fovScale, ceilingRect.height)
            spineChromeBounds = CGRect(x: spineChromeBounds.minX, y: spineChromeBounds.midY - h / 2,
                                       width: spineChromeBounds.width, height: h)
        }
        // Owner 2026-12-16 (the overflowing frame): the surface fits the frame-and-screen intersection first, then the screen
        // area, corners touching the edges - a UI that stops at the window edge while the picture is zoomed past it is the
        // complaint. The window grows DOWNWARD, top edge and width untouched, only as far as the screen allows, and only in
        // the 3D case. uiClip on the [wire] line measures whether the rect ended up inside the grown view.
        // A flag that never clears would stop the grow for good, and a window that stops growing reads
        // as a stuck window. The limit makes that visible instead of silent: past it the flag is
        // treated as down, the grow runs once, and the trace names the frame it was forced on.
        let windowGeometryFlagRaw = (NSApp.delegate as? AppDelegate)?.windowGeometryTransitionActive == true
        windowGeometryFlagFrames = windowGeometryFlagRaw ? windowGeometryFlagFrames + 1 : 0
        let windowGeometryFlagForced = windowGeometryFlagFrames > windowGeometryFlagFrameLimit
        if windowGeometryFlagForced {
            GeomTrace.logChanged("windowFlagForced", String(format: "[WINDOW-FLAG] forced down after %d frames seq=%d",
                windowGeometryFlagFrames, applyVideoFrameSeq))
            windowGeometryFlagFrames = 0
        }
        let windowGeometryOwnedElsewhere = windowGeometryFlagRaw && !windowGeometryFlagForced
        if committedFilmFrame != nil, let win = window, !windowGeometryOwnedElsewhere {
            // TARGET-REUSE (K2): the overflow is read against the PICTURE, not against the window ratio. A
            // window-derived need grew the chrome box with the window it was measuring, which is the
            // feedback itself; the picture is the fixed thing the chrome has to stay inside.
            let need = spineChromeBounds.maxY - chromeBounds.maxY
            // Block 2502h: the window grows only as far as the screen allows; the ceiling is a height, the frame
            // already carries the title bar.
            let cap = max(0, ceilingRect.height - win.frame.height)
            let growTotal = min(need, cap)
            let vis = (win.screen ?? NSScreen.main)?.visibleFrame ?? win.frame
            let down = min(growTotal, max(0, win.frame.minY - vis.minY))
            let up = min(growTotal - down, max(0, vis.maxY - win.frame.maxY))
            // The grow is a commit, not a step in a search. It runs once for a settled target, and never on its
            // own echo: the frame written below comes back as new bounds, and treating that as a fresh overflow
            // is what cascaded the height (owner 2026-12-20). The trace names whichever rule held, so a window
            // that stays too short is visible instead of silent.
            let growEcho = win.frame == lastWindowGrowFrame
            let noGain = lastWindowGrowNeed > 0 && need >= lastWindowGrowNeed - 0.5
            if !targetChanged {
                // AA6 (2026-12-21): a walk is not a new geometry event. This frame reached the grow chain only because the
                // chrome scale is still walking, and the window's refit decision belongs to a target change - so it is named
                // and skipped, never silently re-issued.
                if chromeLayoutScaleDriver.isWalking {
                    GeomTrace.logChanged("walkOnly", String(format: "[WALK-ONLY] skipped=grow seq=%d applied=%.6f B=%.6f", applyVideoFrameSeq, Double(chromeLayoutScaleDriver.applied), Double(chromeLayoutScaleDriver.to)))
                }
            } else if videoTransitionStartSeq != 0 {
                if need > 0.5 {
