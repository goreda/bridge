import Foundation

/// Row GORAV-SUBTITLE-TYPOGRAPHY (native80): the ONE user-facing subtitle
/// scale semantic for the embedded cue presenter, mirroring mpv sub-scale
/// (1.0 = 100%). Foundation-only so the decision source compiles and runs
/// off-Mac. Position uses the separate measured bounds helper below; tilt
/// and animation remain outside this surface. Nothing invents ASS override geometry (unsupported override
/// tags keep their typed-refusal route).
public enum SubtitleTypography {
    /// mpv parity: 1.0 is the default scale.
    public static let defaultScale = 1.0
    /// Accepted range. Anything outside (or non-finite) is a typed refusal,
    /// never a silent clamp.
    public static let minScale = 0.1
    public static let maxScale = 10.0

    /// The accepted target for an add/reset adjustment, or nil to refuse.
    /// reset always returns the default; add accumulates on the caller's
    /// session-only current value (same rule as embedded delay state).
    public static func adjustedScale(current: Double, delta: Double, reset: Bool) -> Double? {
        guard current.isFinite, delta.isFinite else { return nil }
        let target = reset ? defaultScale : current + delta
        guard target.isFinite, target >= minScale, target <= maxScale else { return nil }
        return target
    }

    /// Base point size the cue presenter renders at scale 1.0.
    public static let baseCueFontSize = 22.0
    /// Rendered point size for an accepted scale.
    public static func renderedFontSize(scale: Double) -> Double {
        baseCueFontSize * scale
    }

    /// 1ns-B01 (CONF-global-sub-font-size; LEDGER: mpv.conf [global]
    /// sub-font-size=30, gor vendor mpv.conf:65): mpv's own default
    /// sub-font-size. The configured value is a FRACTION of this default,
    /// so mpv 30 is the scale 30/55, never an absolute point size.
    public static let mpvDefaultFontSize = 55.0

    /// Why a configured font size is refused. Zero or negative is refused
    /// typed, never silently clamped (a clamp would show a size the
    /// configuration never asked for); non-finite is refused the same way.
    public enum FontSizeRefusal: Error, Equatable, Sendable {
        case nonFinite
        case nonPositive
    }

    /// The configured font size as a scale of the default: configured /
    /// mpvDefaultFontSize. No clamping; any positive finite value maps.
    public static func configuredFontScale(_ configuredSize: Double) -> Result<Double, FontSizeRefusal> {
        guard configuredSize.isFinite else { return .failure(.nonFinite) }
        guard configuredSize > 0 else { return .failure(.nonPositive) }
        return .success(configuredSize / mpvDefaultFontSize)
    }

    /// The configured font size as the scaled point size the style carries:
    /// the fraction of the mpv default applied to the base cue size. The row's
    /// 30 gives exactly 12.0 (22 * 30/55, both evaluation orders).
    public static func scaledFontSize(configuredSize: Double) -> Result<Double, FontSizeRefusal> {
        configuredFontScale(configuredSize).map { renderedFontSize(scale: $0) }
    }

    /// 1ns-B02 (CONF-global-sub-border-size; LEDGER: mpv.conf [global]
    /// sub-border-size=0.5, gor vendor mpv.conf:70): the border size as one
    /// pure mapping. A configured 0 is NO BORDER, reported as its own case,
    /// never carried as a zero width (a zero width and no border are
    /// different statements to the rasterizer).
    public enum BorderSize: Equatable, Sendable {
        /// Configured 0: no border at all.
        case none
        /// A positive finite configured width.
        case width(Double)
    }

    /// Why a configured border size is refused. Negative is refused typed,
    /// never silently clamped to none or zero; non-finite is refused.
    public enum BorderSizeRefusal: Error, Equatable, Sendable {
        case nonFinite
        case negative
    }

    /// Map the configured border size: 0 -> .none (reported), positive ->
    /// .width(value) unclamped, negative -> refused, non-finite -> refused.
    public static func borderSize(configured: Double) -> Result<BorderSize, BorderSizeRefusal> {
        guard configured.isFinite else { return .failure(.nonFinite) }
        if configured == 0 { return .success(.none) }
        guard configured > 0 else { return .failure(.negative) }
        return .success(.width(configured))
    }

    /// 1ns-B03 (CONF-global-sub-line-spacing; LEDGER: mpv.conf [global]
    /// sub-line-spacing=-15, gor vendor mpv.conf:67): line spacing applied to
    /// the style. UNIT (stated): pixels, not scaled with frame size (libass
    /// ass_set_line_spacing: "line spacing in pixels. Will not be scaled
    /// with frame size"); mpv's own manual names no unit and declares the
    /// option a float in [-1000, 1000] (options.c). The sign is part of the
    /// value and is preserved: -15 stays -15 (tighter lines), never
    /// absolutized.
    public enum LineSpacingRefusal: Error, Equatable, Sendable {
        case nonFinite
        /// The reference line height itself is not positive.
        case nonPositiveLineHeight
        /// lineHeight + spacing <= 0: the lines would overlap. Refused,
        /// never clamped to zero advance.
        case overlap
    }

    /// Validate the configured line spacing against the rendered line
    /// advance and return it with its sign preserved. CALLER CONTRACT:
    /// lineHeight must be in the SAME unit as the spacing (libass pixels,
    /// not scaled with frame size); converting a point size to that unit is
    /// the caller's side, this module does not define it. The value is
    /// refused when the resulting advance (lineHeight + spacing) would not
    /// be positive: that is the overlap case, reported, never silently
    /// repaired.
    public static func lineSpacing(configured: Double, lineHeight: Double) -> Result<Double, LineSpacingRefusal> {
        guard configured.isFinite, lineHeight.isFinite else { return .failure(.nonFinite) }
        guard lineHeight > 0 else { return .failure(.nonPositiveLineHeight) }
        guard lineHeight + configured > 0 else { return .failure(.overlap) }
        return .success(configured)
    }
    /// 1ns-B05 (CONF-global-sub-margin-x and CONF-global-sub-margin-y; LEDGER:
    /// mpv.conf [global] sub-margin-x=100, gor vendor mpv.conf:71, and
    /// sub-margin-y=5, gor vendor mpv.conf:72): one function for the margin
    /// pair, per the C merge rule (two rows landing in the same margin
    /// function are one card).
    ///
    /// UNIT (verified against the mpv manual, DOCS/man/options.rst, master):
    /// both margins are in SCALED PIXELS (the manual's words, see
    /// --sub-font-size for the scale definition), each applying to BOTH
    /// sides of its axis (left and right for x, top and bottom for y);
    /// defaults upstream are 19 and 34. They are never combined with any
    /// point or unscaled pixel value here.
    ///
    /// BOUNDARY (reported, never clamped): a margin consumes the usable
    /// extent of an axis when twice its value reaches the screen extent on
    /// that axis, so the boundary is screen-relative. CALLER CONTRACT: the
    /// screen extents are caller-supplied in the same scaled-pixel unit; a
    /// margin that eats the axis is refused, not clamped.
    public enum MarginRefusal: String, Sendable, Equatable, Error {
        case nonFinite
        case nonPositiveExtent
        case noUsableAreaX
        case noUsableAreaY
    }

    /// The margin pair in mpv scaled pixels per axis.
    public struct SubtitleMargins: Sendable, Equatable {
        public let x: Double
        public let y: Double

        /// Round 215: the memberwise initializer is internal, so a caller outside
        /// this module cannot construct the pair and the runner failed to build.
        public init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }
    }

    /// Validate the configured margin pair against the caller-supplied screen
    /// extents (same scaled-pixel unit) and return the pair unmodified. A
    /// non-finite value is refused as .nonFinite, a non-positive extent as
    /// .nonPositiveExtent, and a margin whose doubled value reaches its axis
    /// extent is refused as the boundary case (.noUsableAreaX /
    /// .noUsableAreaY), reported, never silently clamped. Negative values
    /// carry: mpv accepts them and this module does not reinterpret.
    public static func margins(configuredX: Double, configuredY: Double, screenWidth: Double, screenHeight: Double) -> Result<SubtitleMargins, MarginRefusal> {
        guard configuredX.isFinite, configuredY.isFinite, screenWidth.isFinite, screenHeight.isFinite else { return .failure(.nonFinite) }
        guard screenWidth > 0, screenHeight > 0 else { return .failure(.nonPositiveExtent) }
        guard 2 * configuredX < screenWidth else { return .failure(.noUsableAreaX) }
        guard 2 * configuredY < screenHeight else { return .failure(.noUsableAreaY) }
        return .success(SubtitleMargins(x: configuredX, y: configuredY))
    }
}

// SubtitlePositionBounds (199w row 103 GORAV-SUBTITLE-TYPOGRAPHY, bounded
// vertical placement math) - additive pure translation helper.
//
// SCOPE: given an ALREADY measured subtitle block rectangle, a caller-supplied
// safe rectangle and a requested normalized vertical position, propose a
// translated rectangle or refuse typed. This is never applied-state success:
// the caller's renderer decides what actually lands. No font measurement,
// wrapping, line merging, scale, rotation, tilt, animation, glyph
// rasterization or pixels are generated here; no playhead, cue selection or
// timing changes. This helper introduces NO product default position or
// margin, and adopts none of the historical peer-attributed layout defaults
// recorded as unverified in SubtitlePlan.swift.
//
// COORDINATE CONTRACT (owned by this helper): all rectangles are finite
// Doubles in ONE caller-declared common space, origin at the upper left,
// positive Y downward. The adapter, not this helper, converts AppKit/Metal
// coordinate systems, backing scale, letterbox regions and safe insets; none
// of those are inferred from a viewport size or a source comment.
import Foundation

/// Caller-supplied safe rectangle: nonnegative finite origins, strictly
/// positive finite dimensions, endpoint sums finite and STRICTLY ADVANCING
/// after floating-point addition (a huge origin with sub-ULP dimensions
/// cannot form a misleading empty interval). Reversed rectangles are never
/// silently standardized.
public struct SafeRectangle: Sendable, Equatable {
    public let minX: Double
    public let minY: Double
    public let width: Double
    public let height: Double
    public init?(minX: Double, minY: Double, width: Double, height: Double) {
        guard minX.isFinite, minY.isFinite, width.isFinite, height.isFinite,
              minX >= 0, minY >= 0, width > 0, height > 0 else { return nil }
        let maxX = minX + width
        let maxY = minY + height
        guard maxX.isFinite, maxY.isFinite, maxX > minX, maxY > minY else { return nil }
        self.minX = minX; self.minY = minY; self.width = width; self.height = height
    }
    /// Independently computed endpoints, used by every containment check.
    public var maxX: Double { minX + width }
    public var maxY: Double { minY + height }
}

/// An already measured subtitle block: finite origin (any sign; a block may
/// currently sit outside the safe rectangle vertically), strictly positive
/// finite dimensions, endpoint sums finite and advancing, exactly like
/// SafeRectangle (a finite origin plus a finite dimension must not overflow
/// to an infinite endpoint).
public struct SubtitleBlockRect: Sendable, Equatable {
    public let minX: Double
    public let minY: Double
    public let width: Double
    public let height: Double
    public init?(minX: Double, minY: Double, width: Double, height: Double) {
        guard minX.isFinite, minY.isFinite, width.isFinite, height.isFinite,
              width > 0, height > 0 else { return nil }
        let maxX = minX + width
        let maxY = minY + height
        guard maxX.isFinite, maxY.isFinite, maxX > minX, maxY > minY else { return nil }
        self.minX = minX; self.minY = minY; self.width = width; self.height = height
    }
}

/// A proposed placement: X, width and height preserved BIT-FOR-BIT from the
/// measured block; only Y is computed. The requested position is echoed
/// exactly (including signed zero) so the adapter can separate requested
/// intent from measured/applied geometry.
public struct SubtitlePlacement: Sendable, Equatable {
    public let minX: Double
    public let minY: Double
    public let width: Double
    public let height: Double
    public let requestedPosition: Double
    public var maxY: Double { minY + height }
}

public enum PlacementRefusal: Error, Sendable, Equatable {
    /// p not finite or outside [0,1]. Never clamped.
    case invalidPosition
    case blockTooWide
    case blockTooTall
    /// The block's current horizontal interval is not already inside the
    /// safe interval. Never resized or fixed here.
    case horizontalOutsideSafe
    /// No representable Y contains the unchanged block inside the safe
    /// vertical interval. Containment is never relaxed by an epsilon.
    case unrepresentablePlacement
}

public enum SubtitlePositionBounds {

    /// Bound on the representable-step search when rounding pushes a
    /// candidate outside the safe interval. Exceeding it means no
    /// representable placement was found: typed refusal, never a tolerance
    /// pass.
    static let maxAdjustmentSteps = 1024

    /// Propose the vertical placement of `block` inside `safe` at normalized
    /// position `p` (0 = block top at safe top, 1 = block bottom at safe
    /// bottom, 0.5 = centered in the available travel). Pure and stateless:
    /// refusals change nothing and identical inputs always return identical
    /// results (A -> B -> A equals fresh).
    public static func propose(safe: SafeRectangle, block: SubtitleBlockRect,
                               position p: Double) -> Result<SubtitlePlacement, PlacementRefusal> {
        // -0.0 compares equal to 0.0 and is accepted; it is echoed as-is.
        guard p.isFinite, p >= 0, p <= 1 else { return .failure(.invalidPosition) }
        guard block.width <= safe.width else { return .failure(.blockTooWide) }
        guard block.height <= safe.height else { return .failure(.blockTooTall) }
        // Exact horizontal edges are valid; the block is never resized.
        guard block.minX >= safe.minX, block.minX + block.width <= safe.maxX else {
            return .failure(.horizontalOutsideSafe)
        }

        let travel = safe.height - block.height      // >= 0, finite
        let safeBottom = safe.maxY                    // independently computed
        // Endpoint-specific formulas BEFORE any general expression, so p=0/1
        // anchor exactly at the safe edges rather than at a rounded midpoint
        // of a weighted-endpoint interpolation.
        var y: Double
        if p == 0 {
            y = safe.minY
        } else if p == 1 {
            y = safeBottom - block.height
        } else {
            y = safe.minY + p * travel
        }

        // Final containment with independently computed bottoms. Adjust
        // inward by representable steps only; the block never shrinks.
        var steps = 0
        if y < safe.minY {
            y = safe.minY
        }
        while y + block.height > safeBottom {
            let inward = safeBottom - block.height
            if inward >= safe.minY, inward < y {
                y = inward
            } else if y > safe.minY {
                y = y.nextDown
            } else {
                return .failure(.unrepresentablePlacement)
            }
            steps += 1
            if steps > maxAdjustmentSteps { return .failure(.unrepresentablePlacement) }
        }
        // Re-check BOTH bounds after adjustment; no tolerance comparison.
        guard y >= safe.minY, y + block.height <= safeBottom else {
            return .failure(.unrepresentablePlacement)
        }
        return .success(SubtitlePlacement(minX: block.minX, minY: y,
                                          width: block.width, height: block.height,
                                          requestedPosition: p))
    }
    /// 1ns-B04 (CONF-global-sub-spacing; LEDGER: mpv.conf [global]
    /// sub-spacing=-0.25, gor vendor mpv.conf:66): letter spacing is a
    /// SEPARATE seam from line spacing (different axis, different row), with
    /// its own entry point so neither can be fed the other's value. The sign
    /// is part of the value and is preserved: -0.25 stays -0.25 (tighter
    /// letters). Unit: mpv's manual names none and declares the option a
    /// float (mpv options.c); the value is carried uninterpreted, like the
    /// launch rows before it.
    public enum LetterSpacingRefusal: Error, Equatable, Sendable {
        case nonFinite
    }

    /// Validate and carry the configured letter spacing, sign preserved.
    /// Only non-finite is refused: a negative letter spacing is a real
    /// setting (tighter letters), not a defect.
    public static func letterSpacing(configured: Double) -> Result<Double, LetterSpacingRefusal> {
        guard configured.isFinite else { return .failure(.nonFinite) }
        return .success(configured)
    }
}
