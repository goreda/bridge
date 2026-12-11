import Foundation
import GorAVPlaybackCore

enum MUTERunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        var v = EmbeddedVolumeState(level: 0.8, muted: false)!

        // S1 an unmuted state reports the remembered level as the effective one
        check(v.muteReading.map { $0.muted == false && $0.effectiveLevel == 0.8 } == .success(true), "S1 unmuted reports effective == remembered")

        // S2 a muted state reports effective 0 and keeps the remembered level
        check(v.setMuted(true).map { $0.effectiveLevel == 0 && $0.rememberedLevel == 0.8 } == .success(true), "S2 muted reports effective 0, remembered kept")

        // S3 mute is a state, not a level: the reading carries muted == true
        check(v.muteReading.map { $0.muted } == .success(true), "S3 mute is reported as a state")

        // S4 unmuting restores the remembered level, so mute never destroys it
        check(v.setMuted(false).map { $0.effectiveLevel == 0.8 } == .success(true), "S4 unmute restores the remembered level")

        // S5 a level above 1.0 is refused at construction, by name
        check(EmbeddedVolumeState(level: 1.5, muted: false) == nil, "S5 level above 1.0 refused")

        // S6 a negative level is refused
        check(EmbeddedVolumeState(level: -0.1, muted: false) == nil, "S6 negative level refused")

        // S7 a non-finite level is refused
        check(EmbeddedVolumeState(level: .nan, muted: false) == nil, "S7 NaN level refused")

        // S8 a sealed state refuses the change with .sealed and does not move the level
        check(v.close().flatMap { var s = $0; return s.setMuted(true) } == .failure(.sealed), "S8 sealed state refuses with .sealed")

        // S9 the reading carries the AO mute support case rather than a bool
        check(v.muteReading.map { $0.aoMuteSupport == v.aoMuteSupport } == .success(true), "S9 AO mute support carried as a case")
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
    static func main() { MUTERunner.main() }
}
