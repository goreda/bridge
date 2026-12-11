import Foundation
import GorAVPlaybackCore

// 1ns-279 (hwdec-current is a fact, not an absence) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum HdecRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 mpv's `no` means hardware decoding is off
        let s1 = ObservationStore()
        s1.publish(.hwdecCurrent, .string("no"))
        check(readHardwareDecode(from: s1, property: .hwdecCurrent) == .success(.off), "S1 no reads as off")
        // S2 any other name is the active decoder
        let s2 = ObservationStore()
        s2.publish(.hwdecCurrent, .string("videotoolbox"))
        check(readHardwareDecode(from: s2, property: .hwdecCurrent) == .success(.decoder("videotoolbox")),
              "S2 a decoder name is carried as one")
        // S3 an empty string is neither off nor a decoder
        let s3 = ObservationStore()
        s3.publish(.hwdecCurrent, .string(""))
        check(readHardwareDecode(from: s3, property: .hwdecCurrent) == .failure(.emptyName(property: .hwdecCurrent)),
              "S3 empty name refused")
        // S4 no value yet is unavailable, and that is a different answer from off
        let s4 = ObservationStore()
        check(readHardwareDecode(from: s4, property: .hwdecCurrent) == .failure(.unavailable(property: .hwdecCurrent)),
              "S4 absent is unavailable, not off")
        // S5 off is not a decoder named no
        check(HardwareDecodeState.off != .decoder("no"), "S5 off differs from a decoder named no")
        // S6 a bool is the wrong shape
        let s6 = ObservationStore()
        s6.publish(.hwdecCurrent, .bool(false))
        check(readHardwareDecode(from: s6, property: .hwdecCurrent) == .failure(.wrongShape(property: .hwdecCurrent)),
              "S6 bool refused as the wrong shape")
        // S7 an int is the wrong shape
        let s7 = ObservationStore()
        s7.publish(.hwdecCurrent, .int(0))
        check(readHardwareDecode(from: s7, property: .hwdecCurrent) == .failure(.wrongShape(property: .hwdecCurrent)),
              "S7 int refused as the wrong shape")
        // S8 a dictionary is the wrong shape
        let s8 = ObservationStore()
        s8.publish(.hwdecCurrent, .stringDict(["hwdec": "no"]))
        check(readHardwareDecode(from: s8, property: .hwdecCurrent) == .failure(.wrongShape(property: .hwdecCurrent)),
              "S8 stringDict refused as the wrong shape")
        // S9 the off token is exact: No is a decoder name
        let s9 = ObservationStore()
        s9.publish(.hwdecCurrent, .string("No"))
        check(readHardwareDecode(from: s9, property: .hwdecCurrent) == .success(.decoder("No")),
              "S9 No is a decoder name, not off")
        // S10 the unavailable description says it is not the same as off
        let d10 = HardwareDecodeRefusal.unavailable(property: .hwdecCurrent).description
        check(d10.contains("hwdec-current") && d10.contains("not the same as hardware decoding being off"),
              "S10 unavailable says it differs from off")
        // S11 the off state is a success, never a refusal
        let s11 = ObservationStore()
        s11.publish(.hwdecCurrent, .string("no"))
        let r11 = readHardwareDecode(from: s11, property: .hwdecCurrent)
        var isOffSuccess = false
        if case .success(.off) = r11 { isOffSuccess = true }
        check(isOffSuccess && r11 != .failure(.unavailable(property: .hwdecCurrent)),
              "S11 off is a successful reading")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { HdecRunner.main() } }
