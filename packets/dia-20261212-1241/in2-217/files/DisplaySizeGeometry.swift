import Foundation

/// The geometry call that takes the pixel aspect, so "display size as rendered" stops meaning the coded size.
///
/// `EffectiveVideoGeometry.frameWidth` is documented as "presented frame pixels (display size as rendered)"
/// (`HostTransform.swift:57`), but its builder takes whatever `frameW` the caller passes and the module
/// never scales by the pixel aspect. An anamorphic source therefore reports its coded width as its display
/// width. This overload is additive: the existing builder is untouched, and a caller that has the aspect
/// from the inventory gets the display size computed once, here.
///
/// An absent or broken aspect is `nil` - the same answer the existing builder gives for a degenerate input -
/// and never the coded size standing in for it.
public func effectiveVideoGeometry(
    drawableW: Int,
    drawableH: Int,
    codedWidth: Int,
    codedHeight: Int,
    pixelAspect: Double?,
    _ t: HostTransform
) -> EffectiveVideoGeometry? {
    guard case .success(let size) = displaySize(codedWidth: codedWidth, codedHeight: codedHeight, pixelAspect: pixelAspect) else {
        return nil
    }
    return effectiveVideoGeometry(drawableW: drawableW, drawableH: drawableH,
                                  frameW: size.width, frameH: size.height, t)
}
