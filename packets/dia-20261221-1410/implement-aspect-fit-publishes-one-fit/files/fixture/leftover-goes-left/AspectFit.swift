// L2 presenter (block 78d): aspect-fit viewport math. Pure Swift, no AppKit
// or Metal, so it is verifiable off-Mac against an independent oracle.
// AUTHORED NEW 2026-10-25, L2 lane.
import Foundation

/// Letterbox fit of a frame into a drawable, preserving aspect.
/// The v1.4 CGImage sink used CALayer default contentsGravity (.resize),
/// which DISTORTS aspect on any non-matching window size (the v1.4 window
/// is 640x480 while the fixture is 640x360). The Metal presenter letterboxes
/// instead; the change is deliberate and measured by the check executable.
/// Typed pixel rect (review point 6: a tuple member cannot synthesize
/// Equatable; this type can).
public struct PixelRect: Equatable, Sendable {
    public let x: Int, y: Int, w: Int, h: Int
    public init(x: Int, y: Int, w: Int, h: Int) { self.x = x; self.y = y; self.w = w; self.h = h }
}

/// Why a fit could not be computed. The field and the value it received are
/// both carried, so a caller can say which input was bad instead of the process
/// dying on a precondition with no explanation.
public enum AspectFitRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    public enum Field: String, Equatable, Sendable {
        case drawableWidth, drawableHeight, frameWidth, frameHeight
    }
    case nonPositiveDimension(field: Field, value: Int)
    public var description: String {
        switch self {
        case .nonPositiveDimension(let field, let value):
            return "nonPositiveDimension(\(field.rawValue): \(value))"
        }
    }
}

public struct AspectFit: Equatable, Sendable {
    /// NDC half-extents of the fitted quad (1.0 = full drawable).
    public let scaleX: Double
    public let scaleY: Double
    /// Pixel rect of the fitted image inside the drawable, in readback row
    /// space (row 0 = first row returned by MetalRenderer.readbackNative);
    /// everything outside is letterbox black. The rect is the one rounded
    /// answer this type publishes, and `scaleX`/`scaleY` are its own fraction
    /// of the drawable, so the two descriptions cannot disagree. A drawable
    /// whose leftover border is an odd number of pixels puts the extra pixel
    /// on the right and the bottom edge.
    public let pixelRect: PixelRect

    public static func fit(drawableW: Int, drawableH: Int, frameW: Int, frameH: Int) -> Result<AspectFit, AspectFitRefusal> {
        guard drawableW > 0 else { return .failure(.nonPositiveDimension(field: .drawableWidth, value: drawableW)) }
        guard drawableH > 0 else { return .failure(.nonPositiveDimension(field: .drawableHeight, value: drawableH)) }
        guard frameW > 0 else { return .failure(.nonPositiveDimension(field: .frameWidth, value: frameW)) }
        guard frameH > 0 else { return .failure(.nonPositiveDimension(field: .frameHeight, value: frameH)) }
        let s = min(Double(drawableW) / Double(frameW), Double(drawableH) / Double(frameH))
        // One rounding, and both published descriptions come from it. The clamp runs in the Double domain BEFORE the
        // conversion: a product that rounds to or past the drawable takes the drawable's own integer instead, so no
        // input the four guards admit can trap in the conversion. The leftover border splits evenly, odd pixel right
        // and bottom.
        let fitW = max(1, (Double(frameW) * s).rounded())
        let fitH = max(1, (Double(frameH) * s).rounded())
        let w = fitW >= Double(drawableW) ? drawableW : Int(fitW)
        let h = fitH >= Double(drawableH) ? drawableH : Int(fitH)
        let x = (drawableW - w + 1) / 2
        let y = (drawableH - h + 1) / 2
        return .success(AspectFit(scaleX: Double(w) / Double(drawableW),
                                  scaleY: Double(h) / Double(drawableH),
                                  pixelRect: PixelRect(x: x, y: y, w: w, h: h)))
    }

    /// True when the drawable pixel belongs to the letterbox border.
    public static func isLetterbox(px: Int, py: Int, fit: AspectFit) -> Bool {
        px < fit.pixelRect.x || py < fit.pixelRect.y ||
        px >= fit.pixelRect.x + fit.pixelRect.w || py >= fit.pixelRect.y + fit.pixelRect.h
    }
}
