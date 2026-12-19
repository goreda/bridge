// The window and fullscreen containment cases, compiled together with the real ChromeGeometry.swift.
//
// The owner's report was not "the scale is wrong": the log said inside=yes while the rect was outside on
// screen. So the case measures the TARGET rect the tracked path picks (ChromeGeometry.containTargetRect) and
// the scale it solves against that target (ChromeGeometry.containmentScale), not the scale alone. A case that
// measured only the scale would carry the same blind spot as the report.
//
// One line per case, so the numbers travel with the verdict:
//   CONTAIN_CASE <window|fullscreen> target=<x,y,w,h> scale=<s> overlay=<s> inside=<yes|NO>
import Foundation
import CoreGraphics

let bounds = CGRect(x: 0, y: 0, width: 2048, height: 1280)
let rect = CGRect(x: 300, y: 240, width: 1448, height: 800)
let angle = 0.35                      // 20 degrees: the rotation the owner's report carried
let centre = CGPoint(x: rect.midX, y: rect.midY)
let offset = CGPoint.zero

func corners(_ r: CGRect, _ c: CGPoint, _ a: Double, _ s: CGFloat) -> [CGPoint] {
    let cs = CGFloat(cos(a)), sn = CGFloat(sin(a))
    let base = [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)]
    return base.map { p in
        let dx = (p.x - c.x) * s, dy = (p.y - c.y) * s
        return CGPoint(x: c.x + cs * dx - sn * dy + offset.x, y: c.y + sn * dx + cs * dy + offset.y)
    }
}

// window: the tracked path's own target, the screen divided by the product's chromeSmallRailUplift (1.25).
// fullscreen: rawFitScale 1, so the target is the whole bounds. Both numbers come from the product.
for (name, fit) in [("window", CGFloat(1.25)), ("fullscreen", CGFloat(1.0))] {
    let target = ChromeGeometry.containTargetRect(bounds: bounds, rawFitScale: fit)
    let scale = ChromeGeometry.containmentScale(rect, center: centre, angle: angle, offset: offset, target: target)
    let inside = corners(rect, centre, angle, scale).allSatisfy {
        target.insetBy(dx: -0.0001, dy: -0.0001).contains($0)
    }
    let overlay = ChromeOverlay.containmentScale(rect, center: centre, angle: angle, offset: offset, target: target)
    print(String(format: "CONTAIN_CASE %@ target=%.0f,%.0f,%.0f,%.0f scale=%.6f overlay=%.6f inside=%@",
                 name, target.minX, target.minY, target.width, target.height, scale, overlay,
                 inside ? "yes" : "NO"))
}

// The 3D film-frame branch (chrome ceiling, 41026d313). In the 3D layout the film's own height is its
// axis-aligned projection, shorter than the picture on a tilted film, so the chrome used to stop at the
// film and now may open to the screen. Both readings come from the product's own function: the call with
// no flag is the pre-change behaviour byte for byte (the flag defaults to false), the call with
// ceiling:true is the new 3D branch. The 2D and fullscreen rows above pass no flag, so they keep the old
// clamp and must not move. A case that cannot tell the two apart is a case that cannot see this change,
// so that is a red here rather than a printed curiosity.
let film3D = CGRect(x: 300, y: 240, width: 1448, height: 500)      // a wide film, zoomed in
let launch3D = CGRect(x: 300, y: 240, width: 1200, height: 414)    // the launch fit it grew from
var distinguishable = true
var ceilingIsTheScreen = true
var overlayUnchanged = true
for (label, rot) in [("flat", 0.0), ("tilt", angle)] {
    let old = ChromeGeometry.clampedFilm(film3D, in: bounds, launch: launch3D, rotation: rot)
    let new = ChromeGeometry.clampedFilm(film3D, in: bounds, launch: launch3D, rotation: rot, ceiling: true)
    let ov = ChromeOverlay.clampedFilm(film3D, in: bounds, launch: launch3D, rotation: rot)
    let opens = new.height > old.height + 0.5
    if label == "flat" {
        // The flat 3D row is where the ceiling is unambiguous: the new free axis is the screen height.
        if !opens { distinguishable = false }
        if abs(new.height - bounds.height) > 0.5 { ceilingIsTheScreen = false }
        if abs(ov.height - old.height) > 0.5 { overlayUnchanged = false }
    }
    print(String(format: "CONTAIN_3D %@ old_h=%.0f new_h=%.0f overlay_h=%.0f ceiling_opens=%@",
                 label, old.height, new.height, ov.height, opens ? "yes" : "NO"))
}
print("CONTAIN_3D_VERDICT distinguishable=\(distinguishable ? "yes" : "NO") "
      + "ceiling_is_the_screen=\(ceilingIsTheScreen ? "yes" : "NO") "
      + "overlay_unchanged=\(overlayUnchanged ? "yes" : "NO")")
if !(distinguishable && ceilingIsTheScreen && overlayUnchanged) {
    print("CONTAIN_3D FAIL: the case cannot tell the old and new film-frame behaviour apart, or the "
          + "ceiling is not the screen, or the overlay moved with the flag")
    exit(1)
}
