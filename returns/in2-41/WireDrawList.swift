// WireDrawList.swift (in2-41, A1, WL-8). Pure, Foundation only, no drawing, no clock.
// One ordered draw list from the mesh fill (in2-28/38 WireFrameFill, brightness and back-to-front order per
// triangle) and the glyph-run stamps (in2-23 WireGlyphRun, as quads from in2-31 StampQuads).
// Order: mesh triangles first, in the fill's drawOrder (back to front, equal depth in table order), then stamps in
// the run's order. Nothing is reordered or recounted here.
// Items carry their own local vertices and indices (0-based per item): a triangle has 3 vertices and indices
// [0, 1, 2] in the triangle's role order (MeshTriangles: sorted role names); a stamp has the 4 quad vertices and
// indices [0, 1, 2, 0, 2, 3]. `sourceIndex` is the index into the fill triangles (mesh) or into run.stamps (stamp).
// Dropped, and counted: a mesh triangle with a role that has no finite position (the fill already marks it non-finite),
// and a stamp StampQuads drops (non-finite or unusable). Counts: items = (triangles - droppedTriangles) + (stamps - droppedStamps).
// Back-facing and unlit triangles are KEPT with brightness 0 (what the draw does with brightness 0 is not decided here).
import Foundation

struct WireDrawList {
    enum Kind: String, Equatable { case meshTriangle, stamp }

    struct Item: Equatable {
        let kind: Kind
        let sourceIndex: Int
        let vertices: [StampQuads.Vec2]
        let indices: [UInt32]
        /// meshTriangle: brightness 0...1 from the fill. nil for a stamp.
        let brightness: Double?
        /// stamp: the run weight 0...1 (clamped by the run). nil for a mesh triangle.
        let weight: Double?
        /// meshTriangle: the three role names joined by "-"; stamp: the line role ("hand", "mesh", ...).
        let label: String
    }

    struct Output: Equatable {
        let items: [Item]
        let triangleInput: Int
        let droppedTriangles: Int
        let stampInput: Int
        let droppedStamps: Int
    }

    /// fill nil and run nil give an empty list. `positions` is the mesh role to point table the fill was computed from.
    static func build(fill: WireFrameFill.Output?, positions: [String: WireStroker.Point],
                      run: WireGlyphRun.Output?, glyph: WireStroker.GlyphMetrics) -> Output {
        var items: [Item] = []
        var droppedTri = 0
        let triCount = fill?.triangles.count ?? 0
        if let f = fill {
            // a drawOrder that is not a permutation of the triangles is not trusted: fall back to table order
            let order = Set(f.drawOrder).count == f.triangles.count && f.drawOrder.allSatisfy({ $0 >= 0 && $0 < f.triangles.count }) ? f.drawOrder : Array(0..<f.triangles.count)
            for i in order {
                let t = f.triangles[i]
                var vs: [StampQuads.Vec2] = []
                for r in t.roles {
                    guard let p = positions[r], p.x.isFinite, p.y.isFinite else { break }
                    vs.append(StampQuads.Vec2(x: p.x, y: p.y))
                }
                guard vs.count == 3, t.brightness.isFinite else { droppedTri += 1; continue }
                items.append(Item(kind: .meshTriangle, sourceIndex: i, vertices: vs, indices: [0, 1, 2],
                                  brightness: t.brightness, weight: nil, label: t.roles.joined(separator: "-")))
            }
        }
        var droppedStamps = 0
        let stampCount = run?.stamps.count ?? 0
        if let r = run {
            let q = StampQuads.quads(r, glyph: glyph)
            droppedStamps = q.dropped
            for (k, src) in q.sourceIndex.enumerated() {
                let e = r.stamps[src]
                items.append(Item(kind: .stamp, sourceIndex: src, vertices: Array(q.vertices[(4 * k)..<(4 * k + 4)]),
                                  indices: [0, 1, 2, 0, 2, 3], brightness: nil, weight: e.weight, label: e.role))
            }
        }
        return Output(items: items, triangleInput: triCount, droppedTriangles: droppedTri, stampInput: stampCount, droppedStamps: droppedStamps)
    }
}
