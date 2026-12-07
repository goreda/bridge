// WireStroker.swift
// Pure geometry for the experimental 'font derived wf': one stamp that
// stretches the vertical | glyph over a segment, plus the wire-weight to
// variable-font axis mapping. Foundation only: no CoreText, no AppKit.
// The macOS drawing step stays with goreda.
// Packet: in2-10 (dia-20261207-1415). Lab: in2.
import Foundation

struct WireStroker {
    struct Point: Equatable {
        let x: Double
        let y: Double
    }

    /// A wire segment and the line width it is stroked at.
    struct Segment: Equatable {
        let p0: Point
        let p1: Point
        let lineWidth: Double
    }

    /// Metrics of the | glyph and its font, in glyph units.
    struct GlyphMetrics: Equatable {
        let advanceWidth: Double
        let glyphHeight: Double   // height of the | glyph box
        let glyphWidth: Double    // width of the | glyph box
        let ascent: Double
        let descent: Double
    }

    /// One stamp: place the | glyph so its box covers the segment end to end.
    /// The glyph box is centered at `translation`, rotated by `rotation`
    /// (radians, CCW, from the glyph's vertical axis to the segment direction),
    /// scaled `scaleLength` along the segment and `scaleWidth` across it.
    struct Stamp: Equatable {
        let translation: Point
        let rotation: Double
        let scaleLength: Double   // segment length / glyph height
        let scaleWidth: Double    // line width / glyph width
    }

    /// The stamp for one segment, or nil for zero-length, non-finite or
    /// non-positive-metric input.
    static func stamp(_ s: Segment, _ g: GlyphMetrics) -> Stamp? {
        let dx = s.p1.x - s.p0.x, dy = s.p1.y - s.p0.y
        let length = (dx * dx + dy * dy).squareRoot()
        guard length.isFinite, length > 0,
              s.lineWidth.isFinite, s.lineWidth > 0,
              g.advanceWidth.isFinite, g.advanceWidth > 0,
              g.glyphHeight.isFinite, g.glyphHeight > 0,
              g.glyphWidth.isFinite, g.glyphWidth > 0,
              g.ascent.isFinite, g.descent.isFinite else { return nil }
        return Stamp(
            translation: Point(x: (s.p0.x + s.p1.x) / 2, y: (s.p0.y + s.p1.y) / 2),
            rotation: atan2(dy, dx) - .pi / 2,   // glyph is vertical; align it to the segment
            scaleLength: length / g.glyphHeight,
            scaleWidth: s.lineWidth / g.glyphWidth
        )
    }

    /// Covered segment length of a stamp (must equal |p1 - p0|).
    static func coveredLength(_ stamp: Stamp, _ g: GlyphMetrics) -> Double {
        stamp.scaleLength * g.glyphHeight
    }

    /// Map a wire weight (0...1, WireWeight in Wireframe.swift line 481) to a
    /// variable-font axis value in [axisMin, axisMax]: clamped, monotonic.
    static func axisValue(weight: Double, axisMin: Double, axisMax: Double) -> Double? {
        guard weight.isFinite, axisMin.isFinite, axisMax.isFinite, axisMax >= axisMin else { return nil }
        let w = min(1, max(0, weight))
        return axisMin + w * (axisMax - axisMin)
    }
}
