// MeshTriangles.swift
// Pure audit: derive the triangle faces of the fixed face-mesh edge table and
// check the table's invariants. Foundation only. No product edit: the edge
// table is restated verbatim from Wireframe.swift (meshEdgeNames, line 345)
// as data; violations are reported, the table is never edited.
// Packet: in2-9 (dia-20261207-1415). Lab: in2.
import Foundation

struct MeshTriangles {
    /// A triangle face as three role names, sorted for stable comparison.
    struct Triangle: Equatable, Hashable {
        let a: String, b: String, c: String
        init(_ x: String, _ y: String, _ z: String) {
            let s = [x, y, z].sorted()
            a = s[0]; b = s[1]; c = s[2]
        }
        var roles: [String] { [a, b, c] }
    }

    /// The fixed edge table, verbatim from Wireframe.swift meshEdgeNames.
    static let edgeNames: [(String, String)] = [
        ("C0", "C1"), ("C1", "C2"), ("C1", "LB0"), ("C1", "NL"), ("C1", "LEl"), ("C1", "LEb"),
        ("C2", "C3"), ("C2", "CL"), ("C2", "OD0"), ("C3", "C4"), ("C3", "OD1"), ("C3", "OD2"),
        ("C4", "C5"), ("C4", "CR"), ("C4", "OD3"), ("C5", "C6"), ("C5", "RB3"), ("C5", "NR"),
        ("C5", "REr"), ("C5", "REb"), ("LB0", "LB1"), ("LB0", "LEl"), ("LB1", "LB2"), ("LB1", "LEt"),
        ("LB2", "LB3"), ("LB3", "RB0"), ("LB3", "NT"), ("LB3", "LEr"), ("RB0", "RB1"), ("RB0", "NT"),
        ("RB0", "REl"), ("RB1", "RB2"), ("RB2", "RB3"), ("RB2", "REt"), ("RB3", "REr"), ("NL", "NT"),
        ("NL", "LEr"), ("NR", "NT"), ("NR", "REl"), ("CR", "OU3"), ("CR", "OD3"), ("CR", "IR"),
        ("OU3", "OU2"), ("OU2", "OU1"), ("OU2", "IU1"), ("OU1", "OU0"), ("OU1", "IU0"), ("OU0", "CL"),
        ("CL", "OD0"), ("CL", "IL"), ("OD0", "OD1"), ("OD1", "OD2"), ("OD1", "ID0"), ("OD2", "OD3"),
        ("OD2", "ID1"), ("IR", "IU1"), ("IR", "ID1"), ("IU1", "IU0"), ("IU0", "IL"), ("IL", "ID0"),
        ("ID0", "ID1"), ("LEr", "LEt"), ("LEr", "LEb"), ("LEt", "LEl"), ("LEl", "LEb"), ("REr", "REt"),
        ("REr", "REb"), ("REt", "REl"), ("REl", "REb"),
    ]

    /// Mirror map (desk, packet in2-9r2): C q <-> C (6-q); LBk <-> RB (3-k);
    /// LEr <-> REl; LEl <-> REr; LEt <-> REt; LEb <-> REb; NL <-> NR; NT fixed;
    /// CL <-> CR; IL <-> IR; OUk and ODk <-> (3-k); IUk and IDk <-> (1-k).
    static func mirror(_ role: String) -> String {
        switch role {
        case "NL": return "NR"
        case "NR": return "NL"
        case "CL": return "CR"
        case "CR": return "CL"
        case "IL": return "IR"
        case "IR": return "IL"
        case "LEr": return "REl"
        case "REl": return "LEr"
        case "LEl": return "REr"
        case "REr": return "LEl"
        case "LEt": return "REt"
        case "REt": return "LEt"
        case "LEb": return "REb"
        case "REb": return "LEb"
        default: break
        }
        if role.count == 2, role.hasPrefix("C"), let q = Int(role.suffix(1)) { return "C\(6 - q)" }
        if role.hasPrefix("LB"), let k = Int(role.suffix(1)) { return "RB\(3 - k)" }
        if role.hasPrefix("RB"), let k = Int(role.suffix(1)) { return "LB\(3 - k)" }
        for prefix in ["OU", "OD"] where role.hasPrefix(prefix) {
            if let q = Int(role.suffix(1)) { return "\(prefix)\(3 - q)" }
        }
        for prefix in ["IU", "ID"] where role.hasPrefix(prefix) {
            if let q = Int(role.suffix(1)) { return "\(prefix)\(1 - q)" }
        }
        return role
    }

    /// Adjacency of the edge graph.
    static var adjacency: [String: Set<String>] {
        var adj: [String: Set<String>] = [:]
        for (x, y) in edgeNames {
            adj[x, default: []].insert(y)
            adj[y, default: []].insert(x)
        }
        return adj
    }

    /// Every 3-cycle of the edge graph, sorted for stable output.
    static var triangles: [Triangle] {
        let adj = adjacency
        var found = Set<Triangle>()
        for (x, y) in edgeNames {
            for z in adj[x, default: []].intersection(adj[y, default: []]) {
                found.insert(Triangle(x, y, z))
            }
        }
        return found.sorted { ($0.a, $0.b, $0.c) < ($1.a, $1.b, $1.c) }
    }

    /// Degree (edge count) per role, sorted by role name.
    static var degrees: [(String, Int)] {
        adjacency.map { ($0.key, $0.value.count) }.sorted { $0.0 < $1.0 }
    }

    /// Edges that appear in more than two triangles (a surface edge borders at
    /// most two faces). Empty means the invariant holds.
    static var overusedEdges: [((String, String), Int)] {
        var count: [[String]: Int] = [:]
        for t in triangles {
            for e in [[t.a, t.b], [t.a, t.c], [t.b, t.c]] {
                count[e.sorted(), default: 0] += 1
            }
        }
        return count.filter { $0.value > 2 }
            .map { (($0.key[0], $0.key[1]), $0.value) }
            .sorted { $0.0 < $1.0 }
    }

    /// Nose roles and mouth roles: no edge may connect the two groups.
    static let noseRoles: Set<String> = ["NL", "NR", "NT"]
    static let mouthRoles: Set<String> = ["OU0", "OU1", "OU2", "OU3", "OD0", "OD1", "OD2", "OD3",
                                          "IU0", "IU1", "ID0", "ID1", "IL", "IR", "CL", "CR"]
    static var noseMouthEdges: [(String, String)] {
        edgeNames.filter {
            (noseRoles.contains($0.0) && mouthRoles.contains($0.1))
                || (mouthRoles.contains($0.0) && noseRoles.contains($0.1))
        }
    }

    /// Triangles whose mirror image is not itself a triangle (asymmetry data).
    static var asymmetricTriangles: [(Triangle, Triangle)] {
        let all = Set(triangles)
        return triangles.compactMap { t in
            let m = Triangle(mirror(t.a), mirror(t.b), mirror(t.c))
            return all.contains(m) ? nil : (t, m)
        }.sorted { ($0.0.a, $0.0.b, $0.0.c) < ($1.0.a, $1.0.b, $1.0.c) }
    }

    /// Edges whose mirror image is not itself an edge (asymmetry data).
    static var asymmetricEdges: [(String, String)] {
        let all = Set(edgeNames.map { [$0.0, $0.1].sorted() })
        return edgeNames.filter {
            !all.contains([mirror($0.0), mirror($0.1)].sorted())
        }.map { ($0.0, $0.1) }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }
    }
}
