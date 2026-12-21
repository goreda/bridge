// clean.swift — the same crop verdict and overlay trace, placed and split so the frontend accepts them.
//
// This is the shape a lane should ship, and it is the case that proves the pipeline can come back
// green: the verdict sits inside the `if let win = window` that binds the window and below the
// `let railClip` that defines the clamp, and the fallback geometry is named one step at a time.
//
// A clean run here means these declarations and call sites typecheck against the stub surfaces. It is
// not a Mac build.

import AppKit
import Foundation

enum MoveTrace {
    static func line(_ text: String) { _ = text }
}

final class CropVerdictClean {
    var window: NSWindow?
    var bounds = NSRect(x: 0, y: 0, width: 1280, height: 720)
    var chromeBounds = NSRect(x: 0, y: 0, width: 1280, height: 720)
    var committedFilmFrame: NSRect?
    var vrModeEnabled = false
    var isFullscreen = false

    func applyVideoFrame() {
        let screenFrame = (window?.screen ?? NSScreen.main)?.frame ?? NSRect(origin: .zero, size: bounds.size)
        let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)

        // The clamp. The rail is the picture bounded by the screen, and it never leaves the window.
        let railClip = ceilingRect.size
        var spineChromeBounds = chromeBounds.intersection(NSRect(origin: .zero, size: railClip))
        var verdictInside = false

        if committedFilmFrame != nil, let win = window {
            let need = spineChromeBounds.maxY - bounds.maxY
            let cap = max(0, ceilingRect.height - win.frame.height)
            spineChromeBounds.size.height = min(spineChromeBounds.height, ceilingRect.height - min(need, cap))

            // The verdict, read where both the clamp and the window are in scope.
            let verdictRect = spineChromeBounds.intersection(win.frame)
            verdictInside = ceilingRect.contains(verdictRect)
        }

        traceOverlayRects(ceilingRect, spineChromeBounds, verdictInside)
    }

    func traceOverlayRects(_ ceilingRect: NSRect, _ spineChromeBounds: NSRect, _ verdictInside: Bool) {
        // One fallback per line: every `??` below has a single answer the solver can commit to.
        let screenFrame = window?.screen?.frame
        let screenVisible = window?.screen?.visibleFrame
        let windowFrame = window?.frame
        let limit = screenVisible ?? screenFrame ?? windowFrame ?? bounds

        MoveTrace.line(String(format: "[OVERLAY-RECTS] screen=%.0f,%.0f,%.0fx%.0f window=%.0f,%.0f,%.0fx%.0f overlay=%.0f,%.0f,%.0fx%.0f mode=%@ inside=%@",
            ceilingRect.minX, ceilingRect.minY, ceilingRect.width, ceilingRect.height,
            limit.minX, limit.minY, limit.width, limit.height,
            spineChromeBounds.minX, spineChromeBounds.minY, spineChromeBounds.width, spineChromeBounds.height,
            vrModeEnabled ? "3D" : "2D", verdictInside ? "yes" : "no"))
    }
}
