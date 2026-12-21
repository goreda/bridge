// typecheck-budget.swift — the class the crop controller's [OVERLAY-RECTS] trace line produced.
//
// The Mac build gave up on one expression in that function: "the compiler is unable to type-check
// this expression in reasonable time; try breaking up the expression into distinct sub-expressions".
// The expression was the trace's argument list, which carried the fallback geometry chain whole.
//
// This file keeps the construct and drops everything else: the fallback is written as one chain of
// optionals, so the solver has to try every way the chain can be built before it commits. On the
// pinned toolchain that is minutes of solver time and the compiler gives up with the same sentence.
//
// The fix is the one a lane should make: name each fallback on its own line, so every `??` is a small
// expression with one answer. cases/clean.swift is that version.

import AppKit
import Foundation

final class OverlayBudgetRepro {
    var window: NSWindow?
    var bounds = NSRect(x: 0, y: 0, width: 1280, height: 720)
    var committedFilmFrame: NSRect?

    func windowOriginX() -> CGFloat {
        let visibleMinX: CGFloat? = window?.screen?.visibleFrame.minX
        let screenFrameMinX: CGFloat? = window?.screen?.frame.minX
        let windowFrameMinX: CGFloat? = window?.frame.minX
        let filmFrameMinX: CGFloat? = committedFilmFrame?.minX
        let mainVisibleMinX: CGFloat? = NSScreen.main?.visibleFrame.minX
        let mainFrameMinX: CGFloat? = NSScreen.main?.frame.minX
        let viewMinX: CGFloat? = bounds.minX
        return visibleMinX ?? screenFrameMinX ?? windowFrameMinX ?? filmFrameMinX ?? mainVisibleMinX ?? mainFrameMinX ?? viewMinX
    }
}
