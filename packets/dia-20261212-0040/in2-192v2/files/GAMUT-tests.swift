import Foundation
import GorAVPlaybackCore

// in2-192 v2 (the configured gamut value becomes a GamutMode, and the plan carries
// it). Counting runner: eleven checks executed, no loop, run must print
// ALL_CHECKS_PASS n=11.

enum GamutRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 an absent value keeps the caller's default
        check(GamutMode.select(configured: nil) == .success(nil),
              "S1 absent value keeps the default")
        // S2 an empty value is the same answer as absent
        check(GamutMode.select(configured: "   ") == .success(nil),
              "S2 empty value keeps the default")
        // S3 auto is refused by name, not folded into the default
        check(GamutMode.select(configured: "auto") == .failure(.auto),
              "S3 auto is refused by name")
        // S4 the module's own spelling
        check(GamutMode.select(configured: "perceptual") == .success(.perceptual),
              "S4 perceptual reads as perceptual")
        // S5 the profile's spelling for the second mode
        check(GamutMode.select(configured: "relative") == .success(.relativeColorimetric),
              "S5 relative reads as relativeColorimetric")
        // S6 the module's spelling for the same mode is the same answer
        check(GamutMode.select(configured: "relativeColorimetric") == .success(.relativeColorimetric),
              "S6 relativeColorimetric is the same mode")
        // S7 case matters: the player would not honour Perceptual either
        check(GamutMode.select(configured: "Perceptual") == .failure(.unknownToken("Perceptual")),
              "S7 wrong case is refused as passed")
        // S8 an unknown token is refused and named
        var namesIt = false
        if case .failure(let r) = GamutMode.select(configured: "rec709") {
            namesIt = r == .unknownToken("rec709") && r.description.contains("rec709")
        }
        check(namesIt, "S8 unknown token is named in the refusal")
        // S9 whitespace around the token is trimmed
        check(GamutMode.select(configured: " relative ") == .success(.relativeColorimetric),
              "S9 whitespace is trimmed")
        // S10 the selection reaches the plan the presenter reads
        let target = DisplayTarget(targetTRC: .bt709, peakNits: 100,
                                   gamut: .relativeColorimetric)
        let plan = ColorStage.plan(source: SourceSignal(trc: .bt709),
                                   target: target!, hardwareToneMapper: false)
        check(plan.gamut == .relativeColorimetric, "S10 the mode reaches the plan")
        // S11 auto and "nothing configured" are different answers
        let auto = GamutMode.select(configured: "auto")
        let absent = GamutMode.select(configured: nil)
        check(auto != absent && auto == .failure(.auto) && absent == .success(nil),
              "S11 auto is not the same answer as absent")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { GamutRunner.main() } }
