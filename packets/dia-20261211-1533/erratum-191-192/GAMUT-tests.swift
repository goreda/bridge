import Foundation
import GorAVPlaybackCore

// in2-192 (CONF-hdr-fix-gamut-mapping-mode) tests. Counting runner. Ten
// top-level check statements, no loop, so the run must print ALL_CHECKS_PASS n=10.

enum GAMUTRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 the seeded value maps to the perceptual mode with the table's own wire ID
        check(selectGamutMode(configured: "perceptual") == .success(GamutSelection(mode: .perceptual, wireID: 0)),
              "S1 perceptual maps with ID 0")
        // S2 the second configured spelling
        check(selectGamutMode(configured: "relative") == .success(GamutSelection(mode: .relativeColorimetric, wireID: 1)),
              "S2 relative maps with ID 1")
        // S3 the module's own raw value is accepted too
        check(selectGamutMode(configured: "relativeColorimetric") == .success(GamutSelection(mode: .relativeColorimetric, wireID: 1)),
              "S3 raw value maps with ID 1")
        // S4 whitespace is trimmed before the match
        check(selectGamutMode(configured: " perceptual ") == .success(GamutSelection(mode: .perceptual, wireID: 0)),
              "S4 padded value maps")
        // S5 the wire ID comes from FrameUniforms.gamutID, not from a second table
        check(FrameUniforms.gamutID(.perceptual) == 0 && FrameUniforms.gamutID(.relativeColorimetric) == 1,
              "S5 wire IDs come from FrameUniforms.gamutID")
        // S6 an absent value is empty, and the caller keeps the default
        check(selectGamutMode(configured: nil) == .failure(.empty), "S6 nil is empty")
        // S7 a blank value is empty too
        check(selectGamutMode(configured: "") == .failure(.empty), "S7 blank is empty")
        // S8 auto is the product's own policy value, refused by name
        check(selectGamutMode(configured: "auto") == .failure(.policyDecides(reported: "auto")), "S8 auto refused by name")
        // S9 an unknown mode is refused carrying the string as passed
        check(selectGamutMode(configured: "clip") == .failure(.unknownValue(reported: "clip")), "S9 clip refused as unknown")
        // S10 the match is case-sensitive
        check(selectGamutMode(configured: "Perceptual") == .failure(.unknownValue(reported: "Perceptual")), "S10 case-sensitive")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { GAMUTRunner.main() } }
