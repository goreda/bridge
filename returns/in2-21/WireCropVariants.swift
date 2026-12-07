// WireCropVariants.swift (in2-17). Pure, Foundation only (own Rect, no
// CoreGraphics). The two crop models for the film-frame camera picture, as
// functions of the same input, so the owner can compare them:
//   centreCover: WireGeometry.cover restated (smallest rectangle of the
//     aspect that covers `rect`, centred). The shipped behaviour, pinned by
//     in2-11 WireFitFixtures.
//   trackedCover: same picture size, but the visible window is centred on a
//     tracked point (cx, cy) of the PICTURE, each 0...1, cx 0 = left,
//     cy 0 = top (picture units, y down, as WireShape points). The window
//     centre is clamped so the window stays inside the picture, so the
//     crop never leaves the frame. NOT a restatement of the shader's
//     crop-fit target_x/y: those semantics are not in the packet, so the
//     tracked centre is defined here, not read from the shader.
// Output rect = the picture's rectangle in view coordinates (origin
// bottom-left, as viewPoint uses). `rect` is the visible window.
// Non-finite centre components fall back to 0.5 on that axis; out-of-range
// components clamp to 0...1 before the window clamp. Degenerate input
// (aspect <= 0, rect without area) returns `rect`, like cover.
// On an axis where the picture is no larger than `rect` the clamp leaves one
// position, so the two variants can only differ on the overflow axis.
import Foundation

enum WireCropVariants {
    struct Rect: Equatable {
        let x: Double, y: Double, width: Double, height: Double
        var midX: Double { x + width / 2 }
        var midY: Double { y + height / 2 }
        var maxX: Double { x + width }
        var maxY: Double { y + height }
    }

    /// Picture size that covers `rect` at `aspect`.
    private static func pictureSize(aspect: Double, in rect: Rect) -> (w: Double, h: Double) {
        if rect.width / rect.height > aspect { return (rect.width, rect.width / aspect) }
        return (rect.height * aspect, rect.height)
    }

    static func centreCover(aspect: Double, in rect: Rect) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let height = rect.width / aspect
            return Rect(x: rect.x, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        let width = rect.height * aspect
        return Rect(x: rect.midX - width / 2, y: rect.y, width: width, height: rect.height)
    }

    static func trackedCover(aspect: Double, in rect: Rect, centreX: Double, centreY: Double) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        let p = pictureSize(aspect: aspect, in: rect)
        func unit(_ v: Double) -> Double { v.isFinite ? min(1, max(0, v)) : 0.5 }
        // Window centre in picture points, kept inside the picture.
        let cx = min(max(unit(centreX) * p.w, rect.width / 2), p.w - rect.width / 2)
        let cy = min(max(unit(centreY) * p.h, rect.height / 2), p.h - rect.height / 2)
        // The window centre sits on the rect centre; picture y runs down, view y runs up.
        return Rect(x: rect.midX - cx, y: rect.midY + cy - p.h, width: p.w, height: p.h)
    }

    /// True when the picture covers the window on both axes (eps tolerance).
    static func covers(_ picture: Rect, _ window: Rect, eps: Double = 1e-9) -> Bool {
        picture.x <= window.x + eps && picture.y <= window.y + eps
            && picture.maxX >= window.maxX - eps && picture.maxY >= window.maxY - eps
    }
}
