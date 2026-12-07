// TriangleShade.swift (in2-22). Pure, Foundation only. Per-triangle brightness
// 0...1 from the triangle normal and a light direction, plus a back-to-front
// draw order by mean z. Builds on MeshTriangles (in2-9 r2): the triangle table
// supplies the faces, this file supplies the shading and the order.
// Conventions (all PROPOSAL, goreda and the owner pick; none read from the product):
//   - Normal = (p1 - p0) x (p2 - p0) in the axes given, so winding sets the sign.
//   - The viewer looks down -z: +z points at the viewer, larger z is nearer.
//   - Light direction = the vector from the surface TOWARD the light. It need not
//     be unit length; it is normalised here. Default (0, 0, 1): light at the viewer.
//   - Brightness = max(0, n.L) for a unit normal n (Lambert, no ambient term).
//   - Back-facing (normal z < 0) gives 0.0. Edge-on (normal z == 0) counts as front.
//   - Missing z on any vertex: constant `missingZValue`, default 1.0 (PROPOSAL).
//   - Degenerate (area below `minArea`) or non-finite input or unusable light:
//     a fixed value with a reason, never NaN, never a crash.
import Foundation

struct TriangleShade {
    struct Point: Equatable {
        var x: Double, y: Double, z: Double?
        init(_ x: Double, _ y: Double, _ z: Double? = nil) { self.x = x; self.y = y; self.z = z }
    }
    struct Vector: Equatable { var x: Double, y: Double, z: Double }

    enum Reason: String {
        case lit = "lit"                          // front-facing, n.L > 0
        case unlit = "front-facing, turned away from the light"   // n.L <= 0, brightness 0
        case backFacing = "back-facing"
        case missingZ = "missing z on a vertex: constant"
        case degenerate = "degenerate triangle (area below minArea)"
        case nonFinite = "non-finite vertex"
        case badLight = "light direction zero or non-finite"
    }
    struct Result: Equatable { let brightness: Double; let reason: Reason }

    /// Value for a triangle with any vertex z missing. PROPOSAL 1.0.
    let missingZValue: Double
    /// Value for degenerate, non-finite and bad-light cases. PROPOSAL 0.0 (nothing drawable to light).
    let fallbackValue: Double
    /// Twice-area threshold below which a triangle is degenerate (cross-product length).
    let minArea: Double
    let light: Vector

    init(light: Vector = Vector(x: 0, y: 0, z: 1), missingZValue: Double = 1.0, fallbackValue: Double = 0.0, minArea: Double = 1e-12) {
        self.light = light; self.missingZValue = missingZValue; self.fallbackValue = fallbackValue; self.minArea = minArea
    }

    private func clamp01(_ v: Double) -> Double { v.isFinite ? min(1, max(0, v)) : 0 }

    func shade(_ p0: Point, _ p1: Point, _ p2: Point) -> Result {
        let xy = [p0.x, p0.y, p1.x, p1.y, p2.x, p2.y]
        guard xy.allSatisfy({ $0.isFinite }) else { return Result(brightness: clamp01(fallbackValue), reason: .nonFinite) }
        guard let z0 = p0.z, let z1 = p1.z, let z2 = p2.z else { return Result(brightness: clamp01(missingZValue), reason: .missingZ) }
        guard [z0, z1, z2].allSatisfy({ $0.isFinite }) else { return Result(brightness: clamp01(fallbackValue), reason: .nonFinite) }
        let ux = p1.x - p0.x, uy = p1.y - p0.y, uz = z1 - z0
        let vx = p2.x - p0.x, vy = p2.y - p0.y, vz = z2 - z0
        let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx
        let len = (nx * nx + ny * ny + nz * nz).squareRoot()
        guard len.isFinite, len > minArea else { return Result(brightness: clamp01(fallbackValue), reason: .degenerate) }
        let ll = (light.x * light.x + light.y * light.y + light.z * light.z).squareRoot()
        guard ll.isFinite, ll > 0 else { return Result(brightness: clamp01(fallbackValue), reason: .badLight) }
        if nz < 0 { return Result(brightness: 0, reason: .backFacing) }
        let d = (nx * light.x + ny * light.y + nz * light.z) / (len * ll)
        return d > 0 ? Result(brightness: clamp01(d), reason: .lit) : Result(brightness: 0, reason: .unlit)
    }

    /// Indices into `zs`, back to front: ascending mean z (larger z is nearer, drawn last).
    /// Equal mean z keep their input order (stable). Entries with no usable mean z
    /// (a nil or non-finite z) have no depth: they go first, in input order. PROPOSAL.
    static func drawOrder(meanZ: [Double?]) -> [Int] {
        let keyed = meanZ.enumerated().map { (i, z) -> (Int, Double?) in (i, (z?.isFinite == true) ? z : nil) }
        let none = keyed.filter { $0.1 == nil }.map { $0.0 }
        let some = keyed.filter { $0.1 != nil }.sorted { a, b in a.1! != b.1! ? a.1! < b.1! : a.0 < b.0 }.map { $0.0 }
        return none + some
    }

    /// Mean z of three vertices, nil when any z is missing or non-finite.
    static func meanZ(_ p0: Point, _ p1: Point, _ p2: Point) -> Double? {
        guard let a = p0.z, let b = p1.z, let c = p2.z, a.isFinite, b.isFinite, c.isFinite else { return nil }
        return (a + b + c) / 3
    }
}
