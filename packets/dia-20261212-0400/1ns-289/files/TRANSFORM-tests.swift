import Foundation
import GorAVPlaybackCore

// 1ns-289 (the host transform's six-fault nil becomes three named refusals).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum TransformRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 identity is accepted and is the same transform the initialiser builds
        var identityOK = false
        if case .success(let t) = HostTransform.reading(panX: 0, panY: 0, log2Zoom: 0) {
            identityOK = t == HostTransform.identity
        }
        check(identityOK, "S1 identity is accepted")
        // S2 the pan bound itself is inside
        check(HostTransform.reading(panX: HostTransform.maxAbsPan, panY: 0, log2Zoom: 0)
                != .failure(.panOutOfRange(panX: HostTransform.maxAbsPan, panY: 0)),
              "S2 the pan bound is inside")
        // S3 one step past the pan bound is refused, and names both components
        check(HostTransform.reading(panX: 0, panY: 16.5, log2Zoom: 0)
                == .failure(.panOutOfRange(panX: 0, panY: 16.5)),
              "S3 past the pan bound is refused")
        // S4 the zoom bound itself is inside
        check(HostTransform.reading(panX: 0, panY: 0, log2Zoom: HostTransform.maxAbsLog2Zoom)
                != .failure(.zoomOutOfRange(log2Zoom: HostTransform.maxAbsLog2Zoom)),
              "S4 the zoom bound is inside")
        // S5 past the zoom bound is refused
        check(HostTransform.reading(panX: 0, panY: 0, log2Zoom: 9.0)
                == .failure(.zoomOutOfRange(log2Zoom: 9.0)),
              "S5 past the zoom bound is refused")
        // S6 a non-finite pan is its own case, not an out-of-range one
        var nonFinite = false
        if case .failure(.nonFinite) = HostTransform.reading(panX: .infinity, panY: 0, log2Zoom: 0) {
            nonFinite = true
        }
        check(nonFinite, "S6 a non-finite pan is its own case")
        // S7 a NaN zoom is its own case
        var nan = false
        if case .failure(.nonFinite) = HostTransform.reading(panX: 0, panY: 0, log2Zoom: .nan) { nan = true }
        check(nan, "S7 a NaN zoom is its own case")
        // S8 finiteness is checked before the bounds, as the initialiser does
        var ordered = false
        if case .failure(.nonFinite) = HostTransform.reading(panX: .nan, panY: 100, log2Zoom: 0) {
            ordered = true
        }
        check(ordered, "S8 finiteness is reported before the bounds")
        // S9 the refusal describes which bound was crossed
        var says = false
        if case .failure(let r) = HostTransform.reading(panX: 0, panY: 0, log2Zoom: 9.0) {
            says = r.description.contains("log2Zoom")
        }
        check(says, "S9 the refusal names the field")
        // S10 the reading agrees with the initialiser on acceptance, both ways
        let accepts: [(Double, Double, Double)] = [(0, 0, 0), (1.5, -2.5, 1.0), (16, 16, 8)]
        let rejects: [(Double, Double, Double)] = [(16.1, 0, 0), (0, 0, 8.1), (.infinity, 0, 0)]
        var agrees = accepts.allSatisfy { p in
            if case .success(let t) = HostTransform.reading(panX: p.0, panY: p.1, log2Zoom: p.2) {
                return HostTransform(panX: p.0, panY: p.1, log2Zoom: p.2) == t
            }
            return false
        }
        agrees = agrees && rejects.allSatisfy { p in
            HostTransform(panX: p.0, panY: p.1, log2Zoom: p.2) == nil
        }
        check(agrees, "S10 the reading agrees with the initialiser")
        // S11 the accepted transform is the one the quad uses
        var feeds = false
        if case .success(let t) = HostTransform.reading(panX: 0, panY: 0, log2Zoom: 1.0) {
            feeds = t.zoom == 2.0 && hostTransformQuad(scaleX: 1, scaleY: 1, t).count == 16
        }
        check(feeds, "S11 the accepted transform feeds the quad")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { TransformRunner.main() } }
