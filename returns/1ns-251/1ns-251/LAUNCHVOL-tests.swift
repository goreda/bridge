import Foundation
import GorAVPlaybackCore

enum LAUNCHVOLRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 an unmuted launch reports the requested level as the level in force
        check(EmbeddedVolumeState.launchReading(initialVolume: 0.8, muted: false).map { $0.effectiveAtStart == 0.8 } == .success(true), "S1 unmuted launch carries the level")

        // S2 a muted launch starts at 0 while the request stays visible
        check(EmbeddedVolumeState.launchReading(initialVolume: 0.8, muted: true).map { $0.effectiveAtStart == 0 && $0.initialVolume == 0.8 } == .success(true), "S2 muted launch starts silent, request kept")

        // S3 a zero request is a valid request, not a missing one
        check(EmbeddedVolumeState.launchReading(initialVolume: 0, muted: false).map { $0.effectiveAtStart == 0 } == .success(true), "S3 zero volume is valid")

        // S4 the top of the range is valid
        check(EmbeddedVolumeState.launchReading(initialVolume: 1.0, muted: false).map { $0.effectiveAtStart == 1.0 } == .success(true), "S4 1.0 is valid")

        // S5 a level above the range is refused with the value, never clamped
        check(EmbeddedVolumeState.launchReading(initialVolume: 1.5, muted: false) == .failure(.invalidLevel(1.5)), "S5 above range refused, not clamped")

        // S6 a negative level is refused with the value
        check(EmbeddedVolumeState.launchReading(initialVolume: -0.1, muted: false) == .failure(.invalidLevel(-0.1)), "S6 negative refused")

        // S7 a non-finite level is refused
        check((try? EmbeddedVolumeState.launchReading(initialVolume: .nan, muted: false).get()) == nil, "S7 NaN refused")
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
    static func main() { LAUNCHVOLRunner.main() }
}
