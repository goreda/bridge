// main.swift - in2-9 MeshTriangles: derive, print, assert what holds, list what does not.
import Foundation

var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String) {
    print("\(cond ? "PASS" : "FAIL") | \(name) | \(detail)")
    if !cond { failures += 1 }
}

let tris = MeshTriangles.triangles
print("=== triangle faces (\(tris.count)) ===")
for t in tris { print("  \(t.a) \(t.b) \(t.c)") }

print("=== degree per role ===")
print(MeshTriangles.degrees.map { "\($0.0):\($0.1)" }.joined(separator: " "))

print("=== edges in more than 2 triangles ===")
print(MeshTriangles.overusedEdges.isEmpty ? "  none" : MeshTriangles.overusedEdges.map { "  \($0.0) x\($0.1)" }.joined(separator: "\n"))

print("=== nose-mouth edges ===")
print(MeshTriangles.noseMouthEdges.isEmpty ? "  none" : MeshTriangles.noseMouthEdges.map { "  \($0.0)-\($0.1)" }.joined(separator: "\n"))

print("=== asymmetric triangles (mirror missing) ===")
for (t, m) in MeshTriangles.asymmetricTriangles {
    print("  \(t.a) \(t.b) \(t.c)  -> mirror \(m.a) \(m.b) \(m.c) NOT a triangle")
}

print("=== asymmetric edges (mirror missing) ===")
for e in MeshTriangles.asymmetricEdges {
    print("  \(e.0)-\(e.1) -> mirror \(MeshTriangles.mirror(e.0))-\(MeshTriangles.mirror(e.1)) NOT an edge")
}

// Invariants that hold today, asserted:
check("edge table count", MeshTriangles.edgeNames.count == 69, "69 edges restated verbatim from Wireframe.swift")
check("triangle derivation", tris.count == 8, "8 triangles from 69 edges")
check("each edge in at most 2 triangles", MeshTriangles.overusedEdges.isEmpty, "invariant holds")
check("no nose-mouth edge", MeshTriangles.noseMouthEdges.isEmpty, "invariant holds")
check("mirror map is an involution", MeshTriangles.degrees.allSatisfy { MeshTriangles.mirror(MeshTriangles.mirror($0.0)) == $0.0 }, "mirror(mirror(r)) == r for every role")
check("mirror preserves role set", Set(MeshTriangles.degrees.map { MeshTriangles.mirror($0.0) }) == Set(MeshTriangles.degrees.map { $0.0 }), "mirrored roles exist in the table")

// Invariants that do NOT hold today, listed as data (asserted only as observed counts so a fix changes the test loudly):
check("edge mirror closure", MeshTriangles.asymmetricEdges.isEmpty, "every edge has its mirror under the desk map")
check("triangle mirror closure", MeshTriangles.asymmetricTriangles.isEmpty, "every triangle has its mirror under the desk map")

print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
