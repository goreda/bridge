import Foundation
import GorAVPlaybackCore

// 1ns-270 (seek-preroll-skipped, product-native) tests. Counting runner.
// Twelve top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=12.

enum PREROLLRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 no decoder is noDecoder, not a skip of zero
        check(seekPrerollSkippedReading(nil) == .success(.noDecoder), "S1 nil is noDecoder")

        // S2 zero skipped frames with a decoder present is a measured value
        check(seekPrerollSkippedReading(0) == .success(.skipped(0)), "S2 zero skipped is a value")

        // S3 a real skip count reads as itself
        check(seekPrerollSkippedReading(120) == .success(.skipped(120)), "S3 120 frames skipped")

        // S4 a negative skip count is impossible and refused
        check(seekPrerollSkippedReading(-1) == .failure(.negative(reported: -1)), "S4 negative refused")

        // S5 a large count is carried without clamping
        check(seekPrerollSkippedReading(Int.max) == .success(.skipped(Int.max)), "S5 large count carried")

        // S6 the product-native property carries mpv-free naming
        check(ProductSurfaceProperty.seekPrerollSkipped.rawValue == "seek-preroll-skipped", "S6 product property name")

        // S7 the product surface starts with exactly this one case
        check(ProductSurfaceProperty.allCases.count == 1, "S7 one product property so far")

        // S8 the two namespaces are disjoint: no product-native name collides with an mpv name
        let mpvNames = Set(ObservationProperty.allCases.map { $0.rawValue })
        check(ProductSurfaceProperty.allCases.allSatisfy { !mpvNames.contains($0.rawValue) },
              "S8 namespaces are disjoint")

        // S9 the mpv surface is unchanged: still twenty cases, this card adds none
        check(ObservationProperty.allCases.count == 20, "S9 mpv surface unchanged at 20")

        // S10 equal inputs give equal readings
        check(seekPrerollSkippedReading(7) == seekPrerollSkippedReading(7), "S10 equal inputs equal readings")

        // S11 absence and a measured zero are different answers
        check(seekPrerollSkippedReading(nil) != seekPrerollSkippedReading(0), "S11 absence differs from zero")

        // S12 the refusal's description names the count
        check(SeekPrerollSkippedRefusal.negative(reported: -42).description.contains("-42"),
              "S12 description names the count")

        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { PREROLLRunner.main() }
}
