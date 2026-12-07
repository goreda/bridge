// StampQuads.swift (in2-31, A1, WL-8). Pure, Foundation only, no drawing, no CoreText.
// WireStroker.Stamp (translation, rotation, scaleLength, scaleWidth) to a quad: 4 vertices
// and 6 triangle indices per stamp, in stamp order, in the stamp's own (view) coordinates.
// Geometry: the | glyph box is glyphWidth x glyphHeight, centred on the stamp translation,
// rotated by `rotation` (CCW radians from the glyph's vertical axis to the segment direction,
// as WireStroker defines it), scaled scaleWidth across and scaleLength along. So the half
// sizes are hw = scaleWidth * glyphWidth / 2 (the line width / 2) and hl = scaleLength *
// glyphHeight / 2 (the segment length / 2). With d = (-sin r, cos r) the along axis (the
// segment direction p0 -> p1) and n = (cos r, sin r) the across axis:
//   v0 = c - n*hw - d*hl   v1 = c + n*hw - d*hl     (the p0 end: midpoint of v0 v1 is p0)
//   v2 = c + n*hw + d*hl   v3 = c - n*hw + d*hl     (the p1 end: midpoint of v2 v3 is p1)
// Indices per quad k (base 4k): [0,1,2, 0,2,3] + base, same winding for every quad.
// A stamp with a non-finite field, or a metrics value that is non-finite or <= 0, is dropped and
// counted; kept quads are numbered densely (indices never point at a dropped quad).
// Order, cap and groups come from WireGlyphRun unchanged: this file only maps stamps.
import Foundation

struct StampQuads {
    struct Vec2: Equatable { let x: Double, y: Double }

    struct Output: Equatable {
        let vertices: [Vec2]          // 4 per kept stamp
        let indices: [UInt32]         // 6 per kept stamp
        let sourceIndex: [Int]        // input index of each kept stamp
        let dropped: Int              // non-finite or unusable stamps
    }

    static func quads(_ stamps: [WireStroker.Stamp], glyph: WireStroker.GlyphMetrics) -> Output {
        var v: [Vec2] = [], idx: [UInt32] = [], src: [Int] = [], dropped = 0
        let metricsOK = glyph.glyphWidth.isFinite && glyph.glyphWidth > 0 && glyph.glyphHeight.isFinite && glyph.glyphHeight > 0
        v.reserveCapacity(stamps.count * 4); idx.reserveCapacity(stamps.count * 6)
        for (i, s) in stamps.enumerated() {
            let t = s.translation
            guard metricsOK, t.x.isFinite, t.y.isFinite, s.rotation.isFinite,
                  s.scaleLength.isFinite, s.scaleLength > 0, s.scaleWidth.isFinite, s.scaleWidth > 0 else { dropped += 1; continue }
            let hw = s.scaleWidth * glyph.glyphWidth / 2, hl = s.scaleLength * glyph.glyphHeight / 2
            let nx = cos(s.rotation), ny = sin(s.rotation)        // across
            let dx = -sin(s.rotation), dy = cos(s.rotation)       // along, p0 -> p1
            let c = Vec2(x: t.x, y: t.y)
            let q = [
                Vec2(x: c.x - nx * hw - dx * hl, y: c.y - ny * hw - dy * hl),
                Vec2(x: c.x + nx * hw - dx * hl, y: c.y + ny * hw - dy * hl),
                Vec2(x: c.x + nx * hw + dx * hl, y: c.y + ny * hw + dy * hl),
                Vec2(x: c.x - nx * hw + dx * hl, y: c.y - ny * hw + dy * hl),
            ]
            guard q.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { dropped += 1; continue }   // overflow guard
            let base = UInt32(v.count)
            v.append(contentsOf: q)
            idx.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
            src.append(i)
        }
        return Output(vertices: v, indices: idx, sourceIndex: src, dropped: dropped)
    }

    /// From a WireGlyphRun result: stamps in the run's order, nothing reordered or recounted.
    static func quads(_ run: WireGlyphRun.Output, glyph: WireStroker.GlyphMetrics) -> Output {
        quads(run.stamps.map { $0.stamp }, glyph: glyph)
    }
}
