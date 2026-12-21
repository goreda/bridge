// crop-scope-red.swift — the red shape of the crop controller's verdict and overlay trace.
//
// One file, three classes, all three from the same Mac build (owner's run, 2026-12-22 01:59, build log
// line PPController-Crop.swift):
//
//   1. use of local variable 'railClip' before its declaration
//   2. cannot find 'win' in scope
//   3. the compiler is unable to type-check this expression in reasonable time
//
// The defect is one placement error, not three: the verdict reads the clamp and the window above the
// `let railClip` that defines the clamp and outside the `if let win = window` that binds the window;
// and the fallback geometry chain is written as one expression, which is what the solver gives up on.
//
// This is a fixture, not product code. The product file lives in the gor tree; this keeps its shape so
// the pipeline has a red case to run on a box with no Mac.

import AppKit
import Foundation

enum MoveTrace {
    static func line(_ text: String) { _ = text }
}

final class CropVerdictRepro {
    var window: NSWindow?
    var bounds = NSRect(x: 0, y: 0, width: 1280, height: 720)
    var chromeBounds = NSRect(x: 0, y: 0, width: 1280, height: 720)
    var committedFilmFrame: NSRect?
    var vrModeEnabled = false
    var isFullscreen = false

    func applyVideoFrame() {
        let screenFrame = (window?.screen ?? NSScreen.main)?.frame ?? NSRect(origin: .zero, size: bounds.size)
        let ceilingRect = isFullscreen ? screenFrame : ((window?.screen ?? NSScreen.main)?.visibleFrame ?? screenFrame)

        // The verdict: does the clamped chrome box still sit inside the window it is drawn in?
        let verdictRect = railClip.intersection(win.frame)
        let verdictInside = ceilingRect.contains(verdictRect)

        // The clamp. The rail is the picture bounded by the screen, and it never leaves the window.
        let railClip = ceilingRect.size
        var spineChromeBounds = chromeBounds.intersection(NSRect(origin: .zero, size: railClip))
        if committedFilmFrame != nil, let win = window {
            let need = spineChromeBounds.maxY - bounds.maxY
            let cap = max(0, ceilingRect.height - win.frame.height)
            spineChromeBounds.size.height = min(spineChromeBounds.height, ceilingRect.height - min(need, cap))
        }

        traceOverlayRects(ceilingRect, spineChromeBounds, verdictInside)
    }

    func traceOverlayRects(_ ceilingRect: NSRect, _ spineChromeBounds: NSRect, _ verdictInside: Bool) {
        // The window origin the trace reports: screen, then window, then the committed frame, then the view.
        let visibleFrame = window?.screen?.visibleFrame
        let screenFrame = window?.screen?.frame
        let windowFrame = window?.frame
        let filmFrame = committedFilmFrame
        let mainVisible = NSScreen.main?.visibleFrame
        let mainFrame = NSScreen.main?.frame
        // The fallback the trace reports: the first frame that exists, in the order the app resolves it.
        let windowOriginX = (visibleFrame ?? screenFrame ?? windowFrame ?? filmFrame ?? mainVisible ?? mainFrame ?? bounds).minX

        MoveTrace.line(String(format: "[OVERLAY-RECTS] screen=%.0f,%.0f,%.0fx%.0f window=%.0f,%.0f,%.0fx%.0f overlay=%.0f,%.0f,%.0fx%.0f mode=%@ inside=%@",
            ceilingRect.minX, ceilingRect.minY, ceilingRect.width, ceilingRect.height,
            windowOriginX, window?.frame.minY ?? ceilingRect.minY,
            window?.frame.width ?? ceilingRect.width, window?.frame.height ?? ceilingRect.height,
            spineChromeBounds.minX, spineChromeBounds.minY, spineChromeBounds.width, spineChromeBounds.height,
            vrModeEnabled ? "3D" : "2D", verdictInside ? "yes" : "no"))
    }
}
