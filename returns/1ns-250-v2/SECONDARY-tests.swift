import Foundation
import GorAVSubtitles

enum SECONDARYRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let srt = SubtitleSidecarCandidate(path: "/m/movie.srt", tag: nil, format: "srt")!
        let en = SubtitleSidecarCandidate(path: "/m/movie.en.srt", tag: "en", format: "srt")!
        let ass = SubtitleSidecarCandidate(path: "/m/movie.ass", tag: nil, format: "ass")!
        let set = [srt, en]

        // S1 the primary slot is carried in the result, not assumed
        check(SubtitleSidecarPlan.selectForSlot(.primary, .auto, from: set).map { $0.slot == .primary && $0.candidate.path == "/m/movie.srt" } == .success(true), "S1 primary slot carried")

        // S2 the secondary slot is its own reading of the same set
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .auto, from: set).map { $0.slot == .secondary && $0.candidate.path == "/m/movie.srt" } == .success(true), "S2 secondary slot carried")

        // S3 an empty set refuses with the existing noSidecars, never a silent primary fallback
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .auto, from: []) == .failure(.noSidecars), "S3 empty set refuses, no fallback")

        // S4 an ASS-only set refuses on the secondary slot too, rather than picking it
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .auto, from: [ass]) == .failure(.unsupportedASS), "S4 ASS-only refused, not picked")

        // S5 the selector that produced the pick is carried
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .tag("en"), from: set).map { $0.selector == .tag("en") && $0.candidate.tag == "en" } == .success(true), "S5 selector carried")

        // S6 an explicit path discovery never produced refuses by name
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .path("/m/nope.srt"), from: set) == .failure(.notDiscovered("/m/nope.srt")), "S6 undiscovered path refused")

        // S7 the secondary reading never reports the primary slot
        check(SubtitleSidecarPlan.selectForSlot(.secondary, .auto, from: set).map { $0.slot != .primary } == .success(true), "S7 secondary never reports primary")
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
    static func main() { SECONDARYRunner.main() }
}
