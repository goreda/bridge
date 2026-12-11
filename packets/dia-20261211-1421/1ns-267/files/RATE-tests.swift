import Foundation
import GorAVPlaybackCore

// 1ns-267 (PROP-estimated-vf-fps + PROP-decoder-frame-drop-count) tests.
// Counting runner. Fifteen top-level check statements, no loop, so the run
// must print ALL_CHECKS_PASS n=15.

enum RATERunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // ---- the rate side: estimatedVfFpsReading, same rules as the container rate
        // S1 an unpublished rate is unavailable, never a fabricated rate
        check(estimatedVfFpsReading(.none) == .success(.unavailable), "S1 .none is unavailable")

        // S2 a measured rate reads as itself
        check(estimatedVfFpsReading(.double(59.94)) == .success(.rate(59.94)), "S2 double rate reads")

        // S3 a padded string rate is trimmed and parsed
        check(estimatedVfFpsReading(.string(" 60 ")) == .success(.rate(60)), "S3 padded string rate reads")

        // S4 a zero rate is refused: a rate of zero describes no frames
        check(estimatedVfFpsReading(.double(0)) == .failure(.nonPositive(reported: "0.0")), "S4 zero rate refused")

        // S5 an empty string is empty, not unavailable
        check(estimatedVfFpsReading(.string("")) == .failure(.empty), "S5 empty refused as empty")

        // S6 a non-finite rate is its own refusal
        check(estimatedVfFpsReading(.string("nan")) == .failure(.notFinite(reported: "nan")), "S6 nan refused as notFinite")

        // S7 a bool is the wrong shape
        check(estimatedVfFpsReading(.bool(true)) == .failure(.wrongShape(.bool(true))), "S7 bool refused as wrongShape")

        // ---- the count side: decoderFrameDropCountReading, where zero IS a value
        // S8 an unpublished count is unavailable
        check(decoderFrameDropCountReading(.none) == .success(.unavailable), "S8 .none is unavailable")

        // S9 zero is a legitimate count - no frames dropped - and is NOT refused
        check(decoderFrameDropCountReading(.int(0)) == .success(.count(0)), "S9 zero count is a count")

        // S10 a positive count reads as itself
        check(decoderFrameDropCountReading(.int(5)) == .success(.count(5)), "S10 int count reads")

        // S11 a string count parses
        check(decoderFrameDropCountReading(.string("7")) == .success(.count(7)), "S11 string count reads")

        // S12 a negative count is refused: a drop count cannot be below zero
        check(decoderFrameDropCountReading(.int(-1)) == .failure(.negative(reported: "-1")), "S12 negative count refused")

        // S13 an empty string is empty, not a count of zero
        check(decoderFrameDropCountReading(.string("")) == .failure(.empty), "S13 empty refused as empty")

        // S14 a double is the wrong shape for a count, never truncated to an int
        check(decoderFrameDropCountReading(.double(2)) == .failure(.wrongShape(.double(2))), "S14 double refused as wrongShape")

        // S15 the two rate properties cannot drift apart: one shared path, identical answers
        let shapes: [ObservationValue] = [.none, .double(23.976), .double(0), .int(24), .string("25"),
                                          .string(""), .string("nan"), .string("x"), .bool(false),
                                          .stringDict([:])]
        check(shapes.allSatisfy { containerFpsReading($0) == estimatedVfFpsReading($0) },
              "S15 both rate readers agree on every shape")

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
    static func main() { RATERunner.main() }
}
