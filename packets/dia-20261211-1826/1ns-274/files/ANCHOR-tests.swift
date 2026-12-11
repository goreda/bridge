import Foundation
import GorAVPlaybackCore

// 1ns-274 (product-native pace anchor) tests. Counting runner. Eleven
// top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum ANCHORRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 no anchor at all is unavailable, not a zero pair
        check(readPaceAnchor(mediaSeconds: nil, wallSeconds: nil) == .success(.unavailable), "S1 absent is unavailable")
        // S2 a media time with no wall time is not an anchor
        check(readPaceAnchor(mediaSeconds: 5, wallSeconds: nil)
                == .failure(.incompletePair(reported: "wallSeconds absent, mediaSeconds present")),
              "S2 media without wall refused")
        // S3 a wall time with no media time is not an anchor either
        check(readPaceAnchor(mediaSeconds: nil, wallSeconds: 2)
                == .failure(.incompletePair(reported: "mediaSeconds absent, wallSeconds present")),
              "S3 wall without media refused")
        // S4 a complete pair binds
        check(readPaceAnchor(mediaSeconds: 5, wallSeconds: 2) == .success(.bound(PaceAnchor(mediaSeconds: 5, wallSeconds: 2))),
              "S4 complete pair binds")
        // S5 a fractional pair binds exactly
        check(readPaceAnchor(mediaSeconds: 12.5, wallSeconds: 3.25)
                == .success(.bound(PaceAnchor(mediaSeconds: 12.5, wallSeconds: 3.25))),
              "S5 fractional pair binds exactly")
        // S6 a non-finite media time is refused. The payload is checked with
        // isNaN, never compared by equality: NaN is not equal to itself.
        var mediaNaNRefused = false
        if case .failure(.nonFiniteMedia(let reported)) = readPaceAnchor(mediaSeconds: .nan, wallSeconds: 2) {
            mediaNaNRefused = reported.isNaN
        }
        check(mediaNaNRefused, "S6 non-finite media refused, payload checked with isNaN")
        // S7 an infinite wall time is refused
        check(readPaceAnchor(mediaSeconds: 5, wallSeconds: .infinity)
                == .failure(.nonFiniteWall(reported: .infinity)), "S7 infinite wall refused")
        // S8 a negative media time is refused
        check(readPaceAnchor(mediaSeconds: -1, wallSeconds: 2) == .failure(.negativeMedia(reported: -1)),
              "S8 negative media refused")
        // S9 a negative wall time is allowed: wall clocks can start below zero
        check(readPaceAnchor(mediaSeconds: 0, wallSeconds: -3.5) == .success(.bound(PaceAnchor(mediaSeconds: 0, wallSeconds: -3.5))),
              "S9 negative wall binds")
        // S10 unavailable is not a bound anchor
        check(PaceAnchorReading.unavailable != .bound(PaceAnchor(mediaSeconds: 0, wallSeconds: 0)),
              "S10 unavailable is not bound")
        // S11 the refusal names what was refused
        let d = PaceAnchorRefusal.incompletePair(reported: "wallSeconds absent, mediaSeconds present").description
        check(d.contains("wallSeconds"), "S11 refusal names the missing half")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { ANCHORRunner.main() } }
