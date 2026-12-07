// WireFrameFill.swift (in2-28). Pure, Foundation only. The optional mesh-fill output for
// WireFrameStep: for each triangle of the face-mesh table (MeshTriangles.triangles, 8 faces)
// a brightness 0...1 and reason from TriangleShade (in2-22), plus the back-to-front draw order
// by mean z. Separate file so WireFrameStep.swift stays small.
// Vertex order of a triangle is the sorted role order of MeshTriangles.Triangle (a, b, c), so
// winding follows the role names: a mesh whose roles run counter-clockwise in sorted order
// faces the viewer (+z). PROPOSAL / flag: the real product winding is not read from the product.
// A role with no position counts as a non-finite vertex: brightness is TriangleShade's fallback
// with reason "non-finite vertex" (and that triangle has no mean z, so it draws first).
// A role with a position but no z gives TriangleShade's missing-z constant (default 1.0).
import Foundation

struct WireFrameFill {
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
    static func compute(positions: [String: WireStroker.Point], z: [String: Double]?, shade: TriangleShade) -> Output {
        var tris: [Triangle] = []
        for t in MeshTriangles.triangles {
            let pts: [TriangleShade.Point] = t.roles.map { role in
                guard let p = positions[role] else { return TriangleShade.Point(.nan, .nan) }
                return TriangleShade.Point(p.x, p.y, z?[role])
            }
            let r = shade.shade(pts[0], pts[1], pts[2])
            tris.append(Triangle(roles: t.roles, brightness: r.brightness, reason: r.reason,
                                 meanZ: TriangleShade.meanZ(pts[0], pts[1], pts[2])))
        }
        return Output(triangles: tris, drawOrder: TriangleShade.drawOrder(meanZ: tris.map { $0.meanZ }))
    }
}
