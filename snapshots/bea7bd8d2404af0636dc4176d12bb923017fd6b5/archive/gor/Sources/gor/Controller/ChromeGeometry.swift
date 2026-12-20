import Foundation
import CoreGraphics

/// Pure chrome geometry: the rect rules the UI chrome is laid out with. It imports no AppKit and
/// touches no view, so a harness can compile this file alone and measure it on any host (owner
/// 2026-12-17 13:41: the extraction that makes the chrome maths testable off the Mac).

/// Landscape: the UI width pins at the pad and the height grows with zoom; once the frame runs past
/// the window the overlay stops inside its own pad. Portrait is the same rule mirrored, so there is
/// no aspect branch: the clamp is per axis and the film's own aspect decides which axis pins first.
///
/// It takes no pad, deliberately. The pad is chromePad *inside* the box (Style.swift:473), so
/// clamping the box to the window already leaves the ink one pad inside the window. Carrying the
/// pad here moved the launch state on all six k=1.0 rows of the 18-state golden (2048 -> 2017.28,
/// 1280 -> 1249.28), which is the one thing the owner forbids; the table is the arbiter and it says
/// k<=1 is identity.
///
/// The growth fades with the rotation (owner 2026-12-16 19:01): the free axis returns to its launch
/// size as the angle opens, and at 90 degrees the rect is the launch fit. The angle is already a
/// parameter of the rule, so the fade adds no type, no parameter and no global; the k<=1 rows and the
/// angle-0 rows keep the values they had.
enum ChromeGeometry {
    /// The k=1 rect: the film's aspect fitted inside the launch box and centred. This is also the rect
    /// chromeLayoutScale reads, so the type and the pad do not move with zoom.
    /// The overlay surface a 3D-zoom UI needs (owner 2026-12-16: the overflowing frame fits first the frame-and-screen
    /// intersection, then the screen area, corners touching the edges; owner 2026-12-14: the UI never leaves the screen).
    /// `needed` and `frame` are in the same space; `screen` is that screen in the same space. Pure: the caller moves the window.
    static func overlaySurface(needed: CGRect, frame: CGRect, screen: CGRect) -> CGRect {
        guard needed.width > 0, needed.height > 0, screen.width > 1, screen.height > 1 else { return frame }
        let inter = frame.intersection(screen)
        if !inter.isNull, inter.contains(needed) { return inter }
        if screen.contains(needed) { return screen }
        return screen
    }
    /// How many points of `rect` fall outside `bounds`; 0 when none do. The 3D-zoom line prints it, so "the overlay is not
    /// clipped" is measured on the run instead of asserted here.
    static func clipOverflow(_ rect: CGRect, in bounds: CGRect) -> CGFloat {
        max(0, max(bounds.minX - rect.minX, rect.maxX - bounds.maxX, bounds.minY - rect.minY, rect.maxY - bounds.maxY))
    }

    static func launchFit(_ film: CGRect, in launch: CGRect) -> CGRect {
        guard film.width > 1, film.height > 1, launch.width > 1, launch.height > 1 else { return film }
        let aspect = film.width / film.height
        var w = launch.width, h = w / aspect
        if h > launch.height { h = launch.height; w = h * aspect }
        return CGRect(x: launch.midX - w / 2, y: launch.midY - h / 2, width: w, height: h)
    }


    /// The legacy preview path's own fit (owner 18:12, block 2456 item 1; owner 19:07): the smallest
    /// factor that keeps the four corners of a rotated rect inside `target`. Moved here verbatim from
    /// legacyPreviewRotatedFitScale so the tracked path and the preview path cannot drift apart.
    static func containmentScale(_ rect: CGRect, center: CGPoint, angle: Double, offset: CGPoint,
                                 target: CGRect) -> CGFloat {
        let c = CGFloat(cos(angle)), s = CGFloat(sin(angle))
        var scale: CGFloat = 1
        for point in [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                      CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)] {
            let rx = c * (point.x - center.x) - s * (point.y - center.y)
            let ry = s * (point.x - center.x) + c * (point.y - center.y)
            if abs(rx) > 1e-10 {
                let bound = rx > 0 ? (target.maxX - center.x - offset.x) / rx
                                   : (target.minX - center.x - offset.x) / rx
                scale = min(scale, bound)
            }
            if abs(ry) > 1e-10 {
                let bound = ry > 0 ? (target.maxY - center.y - offset.y) / ry
                                   : (target.minY - center.y - offset.y) / ry
                scale = min(scale, bound)
            }
        }
        return max(0.01, min(1, scale.isFinite ? scale : 1))
    }

    /// The zoom overlay (owner 2026-12-16 18:56): the axis the UI sits on the pad STOPS at its launch
    /// size, the other axis follows the frame and is clipped by the screen. Landscape source: the width
    /// stops, the height grows. Portrait source: the height stops, the width grows. Zoom is the clip:
    /// the grown axis does not stop at the pad, it runs past the screen edge and the view cuts it.
    ///
    /// The axis is chosen by the source's own orientation, not by which edge happens to be tight: a
    /// source whose ratio equals the screen's has both edges on the pad at k=1, and the old rule
    /// (min(film, box) on both axes) then froze it completely - the case the owner reported as "no
    /// change at all" on 2026-12-16.
    ///
    /// It takes no pad, deliberately. The pad is chromePad *inside* the box (Style.swift:473), so the
    /// stopping axis is the box the caller handed in and the ink lands one pad inside it.
    ///
    /// The growth fades with the rotation (owner 2026-12-16 19:01: "the height must return to the
    /// current height ratio as the rotation grows, so the overlay stays on the scene"). The fade is cos
    /// of the angle: 1 at angle 0, where the rule is exactly the zoom rule above, and 0 at 90 degrees,
    /// where the rect is the launch fit. The four rotated corners are kept on the pad by the tilt path
    /// (applyTrackedUITilt, the legacy preview path's own fit), not by this function.
    /// `ceiling` (owner 2026-12-14 16:09: "3d zoom'da ui'nin ekran yuksekligi tavanina kadar
    /// yuksekliginin artabilmesi"): in the 3D film-frame layout the film's own height is its axis-aligned
    /// projection, shorter than the picture on a tilted film, so clamping the chrome to it closed the ceiling
    /// early (310.5 in a 564-high window). With this flag the free axis opens to the box - the box IS the
    /// screen and the pad lives inside it. Horizontal alignment and the film attachment are untouched; the 2D
    /// and tilt paths keep the film-height clamp exactly as before (the flag defaults to false).
    /// `ceilingHeight` (owner 2026-12-14, restated 2026-12-18): the 3D ceiling is the SCREEN the player is on, not the
    /// window box the clamp is given. 0 keeps the old behaviour (the box height). The box still owns the pinned axis, the
    /// pad, the launch fit and the horizontal placement, so the pad rule does not move; the ratio stops at the ceiling.
    static func clampedFilm(_ film: CGRect, in box: CGRect, launch: CGRect, rotation: Double, ceiling: Bool = false, ceilingHeight: CGFloat = 0) -> CGRect {
        guard film.width > 1, film.height > 1, box.width > 1, box.height > 1 else { return film }
        let fit = launchFit(film, in: launch)
        // k <= 1 is the launch state: the film itself, unchanged (owner 2026-12-16: the launch gap is fixed).
        guard film.width > fit.width + 1e-9 || film.height > fit.height + 1e-9 else { return film }
        let portrait = film.height > film.width
        // Angle 0 (block 2493 HH3): the growing axis follows the frame and stops at the box, so the
        // frame is clipped by the screen and never runs past it. A source whose ratio equals the
        // screen's has nothing to grow into and does not grow.
        // The overlay grows with zoom up to its own pad and stops there (owner 2026-12-16 04:37:
        // "the UI width pins at the pad and the height grows with zoom; once the frame runs past the
        // window the overlay stops inside its own pad"). So the free axis follows the film until the
        // box and no further. The FILM frame keeps the unclipped growth rule; this rect is the
        // on-screen chrome and stays on the pad at every angle, which is also what keeps the rotated
        // bounding box inside the box. The layout scale never reads this rect (:1360 reads
        // launchFit(chromeBounds)), so the cap cannot move it with zoom.
        // Both axes follow the film up to the pad and neither passes it (architect 2026-12-16: the
        // overlay may fill the whole pad, on both axes, and never passes it). The free axis is the one
        // the film outgrows; the other one is the launch fit until the film passes the pad on it too,
        // which is the case a source wider than the screen reaches at once (4:3 in a 16:10 box).
        let zw = min(film.width, box.width)
        let zh = ceiling && !portrait ? (ceilingHeight > 0 ? ceilingHeight : box.height) : min(film.height, box.height)   // 3D: the ceiling is the screen, not the film
        let zFree = portrait ? zw : zh
        guard abs(rotation) > 1e-10 else {
            // Owner 2026-12-17 01:13: the clamp is the WINDOW box again, the 80d4b4cc0 :2942-2944 form. Holding
            // the overlay inside the FILM rect (film.minX/maxX) is what moved the pad: once the film grew past the
            // window the overlay could no longer sit at the pad and the tip/pad scale moved with the zoom. The
            // growth itself (zw/zh above) is unchanged.
            let x = min(max(film.midX - zw / 2, box.minX), box.maxX - zw)
            let y = min(max(film.midY - zh / 2, box.minY), box.maxY - zh)
            return CGRect(x: x, y: y, width: zw, height: zh)
        }
        // Angle != 0 (block 2493 HH2). L is the launch fit under the tilt path's own rotated fit;
        // M is the free-ratio solution until its aspect reaches the launch fit's, and L after that.
        // T = (1 - g) * L + g * M about the box centre, g the growth share on the free axis.
        let c = CGFloat(abs(cos(rotation))), s = CGFloat(abs(sin(rotation)))
        let d = c * c - s * s
        let oa = box.width / box.height
        let fw = fit.width / box.height, fh = fit.height / box.height
        let published = 1 / max(1, (c * fw + s * fh) / oa, s * fw + c * fh)
        let lw = fit.width * published, lh = fit.height * published
        var mw = lw, mh = lh
        if d > 1e-9 {
            let fW = (box.width * c - box.height * s) / d
            let fH = (box.height * c - box.width * s) / d
            if fW > 0, fH > 0, fW <= box.width + 1e-6, fH <= box.height + 1e-6,
               fW / fH <= fit.width / fit.height + 1e-12 {
                mw = fW; mh = fH
            }
        }
        let tw: CGFloat, th: CGFloat
        if portrait {
            // Portrait: Z fills the box on the pinned axis, so it is outside the box once rotated. The
            // blend therefore runs between Z brought inside the box at this angle (Zc, the same corner
            // fit as the landscape path) and L, with cos of the angle. The bbox is linear in (w, h),
            // so a blend of two contained rects is contained; the ends are Z at 0 and L at 90.
            let lambda = CGFloat(abs(cos(rotation)))
            let zc = containmentScale(CGRect(x: box.midX - zw / 2, y: box.midY - zh / 2,
                                             width: zw, height: zh),
                                      center: CGPoint(x: box.midX, y: box.midY),
                                      angle: rotation, offset: .zero, target: box)
            tw = lambda * zw * zc + (1 - lambda) * lw
            th = lambda * zh * zc + (1 - lambda) * lh
        } else {
            let lFree = fit.height
            let room = box.height - lFree
            let g = abs(room) < 1e-9 ? 0 : max(0, min(1, (zFree - lFree) / room))
            tw = (1 - g) * lw + g * mw
            th = (1 - g) * lh + g * mh
        }
        // The tilt path multiplies the rect by the same fit, so hand it the rect that lands on T.
        let w = tw / published, h = th / published
        return CGRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h)
    }

    /// The containment scale across a transition (AA6, owner 2026-12-15 21:44: "the ui wobbles inside the
    /// window until it finds its place"). The containment box is a max over extents that are themselves
    /// moving, so a solve on every frame chases a piecewise, non-monotonic curve. Across a transition the
    /// scale is therefore ONE value: it walks from A (what was applied when the geometry changed) to B (the
    /// solve against the new geometry, taken once) and is never re-solved while it walks.
    static let containRampSeconds: TimeInterval = 0.20

    /// Smoothstep: monotone on [0,1] and flat at both ends, so the join into and out of a transition has no
    /// step. This is the ramp's only shape assumption, and the unit test measures it rather than trusting it.
    static func containRampEase(_ t: Double) -> Double {
        let x = min(1, max(0, t))
        return x * x * (3 - 2 * x)
    }

    /// The rect the tracked UI is contained to. It used to be one expression inside applyTrackedUITilt, which
    /// made the CHOICE of target unmeasurable: a case could measure the scale and still miss a wrong target,
    /// and that is exactly the shape of the owner's report (the log said inside=yes while the rect was outside
    /// on screen). Taken out here so the target itself is a value a case can read (owner 2026-12-17).
    /// The tracked transform multiplies the chrome by rawFitScale, so the target is the screen divided by it;
    /// at rawFitScale 1 this is the full bounds, which is the fullscreen case.
    static func containTargetRect(bounds: CGRect, rawFitScale: CGFloat) -> CGRect {
        bounds.insetBy(dx: bounds.width * (1 - 1 / rawFitScale) / 2,
                       dy: bounds.height * (1 - 1 / rawFitScale) / 2)
    }

    /// The scale applied `progress` of the way through a transition from A to B.
    static func containBlend(from: CGFloat, to: CGFloat, progress: Double) -> CGFloat {
        from + (to - from) * CGFloat(containRampEase(progress))
    }
}

/// 3D SBS zoom hold (owner 2026-12-19 23:33). The overlay's own state before zoom, kept so that
/// zoom changes only the height (rotation 0) and zoom + rotation gives the pre-zoom state back whole.
/// "Zoomed" is measured against this state, never against the window: in SBS the film rect is one
/// eye and the window test read it as unzoomed (block 2500 item 1b).
struct ThreeDZoomHold {
    var key: [Double] = []
    var rect: CGRect = .zero          // controlChromeBounds before zoom (chrome space)
    var film: CGRect = .zero          // chromeBounds before zoom
    var raw: CGFloat = 1              // committedFilmFrame["scale"] before zoom
    var correction: CGPoint = .zero   // applyTrackedUITilt's correction before zoom
    var replica: CGPoint = .zero      // applyTrackedUITilt's replica before zoom
    var zoomed = false

    /// True when the live film rect or film scale has grown past the remembered pre-zoom state.
    func grown(film: CGRect, raw: CGFloat) -> Bool {
        rect != .zero && (film.width > self.film.width + 0.5 || film.height > self.film.height + 0.5
                          || raw > self.raw + 1e-3)
    }

    /// Layout pass (call site). `natural` is today's rect; it is returned unchanged when not zoomed.
    mutating func layoutRect(film: CGRect, natural: CGRect, raw: CGFloat, key: [Double],
                             angle: Double, view: CGRect) -> CGRect {
        if key != self.key { self = ThreeDZoomHold(); self.key = key }
        zoomed = grown(film: film, raw: raw)
        if !zoomed { rect = natural; self.film = film; self.raw = raw; return natural }   // case A
        if abs(angle) > 1e-10 { return rect }                                            // case C
        // Case B: same width and x; height such that height * raw == the view's height on screen.
        let h = view.height / max(self.raw, 1e-6)
        return CGRect(x: rect.minX, y: rect.midY - h / 2, width: rect.width, height: h)
    }

    /// Tilt pass (applyTrackedUITilt). Returns the scale, anchor and eye shift to apply, and whether
    /// the zoom state flipped without a layout pass (then the caller must lay the chrome out again).
    mutating func tilt(raw: CGFloat, correction: CGPoint, replica: CGPoint, film: CGRect, angle: Double,
                       chrome: CGRect, view: CGRect)
        -> (raw: CGFloat, correction: CGPoint, replica: CGPoint, relayout: Bool) {
        let flipped = grown(film: film, raw: raw) != zoomed
        guard zoomed else {
            self.correction = correction; self.replica = replica
            return (raw, correction, replica, flipped)
        }
        if abs(angle) > 1e-10 { return (self.raw, self.correction, self.replica, flipped) }  // case C
        // Case B: x stays where it was before zoom; the screen-high rect is centred on the view.
        return (self.raw, CGPoint(x: self.correction.x, y: view.midY - chrome.midY), self.replica, flipped)
    }
}

enum ChromeOverlay {
    /// The k=1 rect: the film's aspect fitted inside the launch box and centred. This is also the rect
    /// chromeLayoutScale reads, so the type and the pad do not move with zoom.
    static func launchFit(_ film: CGRect, in launch: CGRect) -> CGRect {
        guard film.width > 1, film.height > 1, launch.width > 1, launch.height > 1 else { return film }
        let aspect = film.width / film.height
        var w = launch.width, h = w / aspect
        if h > launch.height { h = launch.height; w = h * aspect }
        return CGRect(x: launch.midX - w / 2, y: launch.midY - h / 2, width: w, height: h)
    }


    /// The legacy preview path's own fit (owner 18:12, block 2456 item 1; owner 19:07): the smallest
    /// factor that keeps the four corners of a rotated rect inside `target`. Moved here verbatim from
    /// legacyPreviewRotatedFitScale so the tracked path and the preview path cannot drift apart.
    static func containmentScale(_ rect: CGRect, center: CGPoint, angle: Double, offset: CGPoint,
                                 target: CGRect) -> CGFloat {
        let c = CGFloat(cos(angle)), s = CGFloat(sin(angle))
        var scale: CGFloat = 1
        for point in [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY),
                      CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)] {
            let rx = c * (point.x - center.x) - s * (point.y - center.y)
            let ry = s * (point.x - center.x) + c * (point.y - center.y)
            if abs(rx) > 1e-10 {
                let bound = rx > 0 ? (target.maxX - center.x - offset.x) / rx
                                   : (target.minX - center.x - offset.x) / rx
                scale = min(scale, bound)
            }
            if abs(ry) > 1e-10 {
                let bound = ry > 0 ? (target.maxY - center.y - offset.y) / ry
                                   : (target.minY - center.y - offset.y) / ry
                scale = min(scale, bound)
            }
        }
        return max(0.01, min(1, scale.isFinite ? scale : 1))
    }

    /// The zoom overlay (owner 2026-12-16 18:56): the axis the UI sits on the pad STOPS at its launch
    /// size, the other axis follows the frame and is clipped by the screen. Landscape source: the width
    /// stops, the height grows. Portrait source: the height stops, the width grows. Zoom is the clip:
    /// the grown axis does not stop at the pad, it runs past the screen edge and the view cuts it.
    ///
    /// The axis is chosen by the source's own orientation, not by which edge happens to be tight: a
    /// source whose ratio equals the screen's has both edges on the pad at k=1, and the old rule
    /// (min(film, box) on both axes) then froze it completely - the case the owner reported as "no
    /// change at all" on 2026-12-16.
    ///
    /// It takes no pad, deliberately. The pad is chromePad *inside* the box (Style.swift:473), so the
    /// stopping axis is the box the caller handed in and the ink lands one pad inside it.
    ///
    /// The growth fades with the rotation (owner 2026-12-16 19:01: "the height must return to the
    /// current height ratio as the rotation grows, so the overlay stays on the scene"). The fade is cos
    /// of the angle: 1 at angle 0, where the rule is exactly the zoom rule above, and 0 at 90 degrees,
    /// where the rect is the launch fit. The four rotated corners are kept on the pad by the tilt path
    /// (applyTrackedUITilt, the legacy preview path's own fit), not by this function.
    static func clampedFilm(_ film: CGRect, in box: CGRect, launch: CGRect, rotation: Double) -> CGRect {
        guard film.width > 1, film.height > 1, box.width > 1, box.height > 1 else { return film }
        let fit = launchFit(film, in: launch)
        // k <= 1 is the launch state: the film itself, unchanged (owner 2026-12-16: the launch gap is fixed).
        guard film.width > fit.width + 1e-9 || film.height > fit.height + 1e-9 else { return film }
        let portrait = film.height > film.width
        // Angle 0 (block 2493 HH3): the growing axis follows the frame and stops at the box, so the
        // frame is clipped by the screen and never runs past it. A source whose ratio equals the
        // screen's has nothing to grow into and does not grow.
        // The overlay grows with zoom up to its own pad and stops there (owner 2026-12-16 04:37:
        // "the UI width pins at the pad and the height grows with zoom; once the frame runs past the
        // window the overlay stops inside its own pad"). So the free axis follows the film until the
        // box and no further. The FILM frame keeps the unclipped growth rule; this rect is the
        // on-screen chrome and stays on the pad at every angle, which is also what keeps the rotated
        // bounding box inside the box. The layout scale never reads this rect (:1360 reads
        // launchFit(chromeBounds)), so the cap cannot move it with zoom.
        // Both axes follow the film up to the pad and neither passes it (architect 2026-12-16: the
        // overlay may fill the whole pad, on both axes, and never passes it). The free axis is the one
        // the film outgrows; the other one is the launch fit until the film passes the pad on it too,
        // which is the case a source wider than the screen reaches at once (4:3 in a 16:10 box).
        let zw = min(film.width, box.width)
        let zh = min(film.height, box.height)
        let zFree = portrait ? zw : zh
        guard abs(rotation) > 1e-10 else {
            // Owner 2026-12-17 01:13: the clamp is the WINDOW box again, the 80d4b4cc0 :2942-2944 form. Holding
            // the overlay inside the FILM rect (film.minX/maxX) is what moved the pad: once the film grew past the
            // window the overlay could no longer sit at the pad and the tip/pad scale moved with the zoom. The
            // growth itself (zw/zh above) is unchanged.
            let x = min(max(film.midX - zw / 2, box.minX), box.maxX - zw)
            let y = min(max(film.midY - zh / 2, box.minY), box.maxY - zh)
            return CGRect(x: x, y: y, width: zw, height: zh)
        }
        // Angle != 0 (block 2493 HH2). L is the launch fit under the tilt path's own rotated fit;
        // M is the free-ratio solution until its aspect reaches the launch fit's, and L after that.
        // T = (1 - g) * L + g * M about the box centre, g the growth share on the free axis.
        let c = CGFloat(abs(cos(rotation))), s = CGFloat(abs(sin(rotation)))
        let d = c * c - s * s
        let oa = box.width / box.height
        let fw = fit.width / box.height, fh = fit.height / box.height
        let published = 1 / max(1, (c * fw + s * fh) / oa, s * fw + c * fh)
        let lw = fit.width * published, lh = fit.height * published
        var mw = lw, mh = lh
        if d > 1e-9 {
            let fW = (box.width * c - box.height * s) / d
            let fH = (box.height * c - box.width * s) / d
            if fW > 0, fH > 0, fW <= box.width + 1e-6, fH <= box.height + 1e-6,
               fW / fH <= fit.width / fit.height + 1e-12 {
                mw = fW; mh = fH
            }
        }
        let tw: CGFloat, th: CGFloat
        if portrait {
            // Portrait: Z fills the box on the pinned axis, so it is outside the box once rotated. The
            // blend therefore runs between Z brought inside the box at this angle (Zc, the same corner
            // fit as the landscape path) and L, with cos of the angle. The bbox is linear in (w, h),
            // so a blend of two contained rects is contained; the ends are Z at 0 and L at 90.
            let lambda = CGFloat(abs(cos(rotation)))
            let zc = containmentScale(CGRect(x: box.midX - zw / 2, y: box.midY - zh / 2,
                                             width: zw, height: zh),
                                      center: CGPoint(x: box.midX, y: box.midY),
                                      angle: rotation, offset: .zero, target: box)
            tw = lambda * zw * zc + (1 - lambda) * lw
            th = lambda * zh * zc + (1 - lambda) * lh
        } else {
            let lFree = fit.height
            let room = box.height - lFree
            let g = abs(room) < 1e-9 ? 0 : max(0, min(1, (zFree - lFree) / room))
            tw = (1 - g) * lw + g * mw
            th = (1 - g) * lh + g * mh
        }
        // The tilt path multiplies the rect by the same fit, so hand it the rect that lands on T.
        let w = tw / published, h = th / published
        return CGRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h)
    }

}
