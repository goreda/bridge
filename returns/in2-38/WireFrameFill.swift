// WireFrameFill.swift (in2-28, r2 in2-38: winding parameter). Pure, Foundation only. The optional mesh-fill output for
// WireFrameStep: for each triangle of the face-mesh table (MeshTriangles.triangles, 8 faces)
// a brightness 0...1 and reason from TriangleShade (in2-22), plus the back-to-front draw order
// by mean z. Separate file so WireFrameStep.swift stays small.
// Vertex order of a triangle is the sorted role order of MeshTriangles.Triangle (a, b, c), so
// winding follows the role names: a mesh whose roles run counter-clockwise in sorted order
// faces the viewer (+z). PROPOSAL / flag: the real product winding is not read from the product.
// r2 (in2-38): `Winding` chooses the vertex order handed to TriangleShade: .sorted (default, the order above) or
// .reversed (c, b, a). Reversed turns every front-facing triangle into a back-facing one and the other way round;
// the triangles keep their sorted role lists and their table order, and the draw order (mean z) does not change.
// Which one the product needs is for goreda and the owner; the default is the r1 behaviour.
// A role with no position counts as a non-finite vertex: brightness is TriangleShade's fallback
// with reason "non-finite vertex" (and that triangle has no mean z, so it draws first).
// A role with a position but no z gives TriangleShade's missing-z constant (default 1.0).
import Foundation

struct WireFrameFill {
    /// Vertex order used for the shade. PROPOSAL default .sorted (r1 behaviour).
    enum Winding: Equatable { case sorted, reversed }

    struct Triangle: Equatable {
        let roles: [String]
        let brightness: Double
        let reason: TriangleShade.Reason
        let meanZ: Double?
    }
    struct Output: Equatable {
        let triangles: [Triangle]
        /// Indices into `triangles`, back to front (ascending mean z, stable for equal z).
        let drawOrder: [Int]
    }

    /// positions: mesh role -> point; z: mesh role -> z (a role may have a position and no z).
    static func compute(positions: [String: WireStroker.Point], z: [String: Double]?, shade: TriangleShade,
                        winding: Winding = .sorted) -> Output {
        var tris: [Triangle] = []
        for t in MeshTriangles.triangles {
            let pts: [TriangleShade.Point] = t.roles.map { role in
                guard let p = positions[role] else { return TriangleShade.Point(.nan, .nan) }
                return TriangleShade.Point(p.x, p.y, z?[role])
            }
            let r = winding == .sorted ? shade.shade(pts[0], pts[1], pts[2]) : shade.shade(pts[2], pts[1], pts[0])
            tris.append(Triangle(roles: t.roles, brightness: r.brightness, reason: r.reason,
                                 meanZ: TriangleShade.meanZ(pts[0], pts[1], pts[2])))
        }
        return Output(triangles: tris, drawOrder: TriangleShade.drawOrder(meanZ: tris.map { $0.meanZ }))
    }
}
