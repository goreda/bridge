import Foundation
enum WireEyeLayoutOrig {
    /// dia-20261206-1830b C4: eyeMargin is the shader's own eye crop per side (PPController.liveD3Margin, the "[3d-crop] eye margin" line, one
    /// source). The eye band shows the picture cropped by that margin on each side, so the full picture spans the band widened by 1 / (1 - 2m)
    /// and shifted left by m of that width; the layers are fitted into that rectangle and the sides the shader cuts fall outside the band.
    /// 0 (2D, film frame, no crop published) keeps the old rectangles.
    static func rects(display: CGRect, chrome: CGRect, eyeShift: CGFloat, replicating: Bool, filmFrame: Bool, eyeMargin: CGFloat = 0) -> [CGRect] {
        var left: CGRect = filmFrame || replicating ? chrome : display
        if replicating, !filmFrame { left = croppedPicture(band: left, margin: eyeMargin) }
        guard replicating, eyeShift != 0 else { return [left] }
        return [left, left.offsetBy(dx: eyeShift, dy: 0)]
    }
    /// The full picture's rectangle for an eye band that shows it cropped by `margin` per side (0 <= margin < 0.25).
    static func croppedPicture(band: CGRect, margin: CGFloat) -> CGRect {
        guard margin > 0, margin < 0.25 else { return band }
        let full: CGFloat = band.width / (1 - 2 * margin)
        return CGRect(x: band.minX - margin * full, y: band.minY, width: full, height: band.height)
    }
}


