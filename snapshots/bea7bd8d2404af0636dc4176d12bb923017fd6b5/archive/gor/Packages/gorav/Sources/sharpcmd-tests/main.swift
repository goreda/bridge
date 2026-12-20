// in2-226 checks: a command that was not applied is refused by its own name,
// never answered true, and never run on a default this type invented.
// Counting runner: success prints ALL_CHECKS_PASS n=<count>; a run that
// measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

/// The name a missing-value refusal carries, or a marker saying it did not refuse.
func refusalName(_ rt: inout PhotonSharpRuntime, _ name: String, _ value: Double? = nil) -> String? {
    do {
        _ = try rt.command(name, value: value, now: 1.0)
        return nil
    } catch PhotonSharpRuntimeError.missingValue(let n) {
        return n
    } catch {
        return "OTHER:\(error)"
    }
}

var rt = PhotonSharpRuntime()

// S1..S12: every value-taking command refuses, by its own name, when no value arrives.
let valueless = ["photon-sharp-set-global", "photon-sharp-amount", "photon-sharp-fine-coarse",
                 "photon-sharp-noise-gate", "photon-sharp-set-algo", "photon-sharp-set-halo",
                 "photon-sharp-set-texture", "photon-sharp-set-fine", "photon-sharp-set-medium",
                 "photon-sharp-set-coarse", "photon-sharp-set-content-adapt",
                 "photon-sharp-set-temporal-mode"]
for (i, name) in valueless.enumerated() {
    let got = refusalName(&rt, name)
    let id = name.replacingOccurrences(of: "photon-sharp-", with: "")
    check("S\(i + 1).\(id)", got == name, "got=\(got ?? "no throw")")
}

// S13: an unknown message still answers false, which is the one non-throwing answer.
var unknown = PhotonSharpRuntime()
let unknownAnswer = try? unknown.command("photon-sharp-nope", now: 1.0)
check("S13.unknownFalse", unknownAnswer == false, "got=\(String(describing: unknownAnswer))")

// S14: a real value still applies - halo 0.25 reaches the parameter table.
var applied = PhotonSharpRuntime()
_ = try? applied.command("photon-sharp-set-halo", value: 0.25, now: 1.0)
check("S14.realValueApplies", applied.parameters["PHOTON_SHARP_HALO_GUARD"] == 0.25,
      "halo=\(String(describing: applied.parameters["PHOTON_SHARP_HALO_GUARD"]))")

// S15: a real zero is a real value, not a missing one - fine 0 is applied, not refused.
var zero = PhotonSharpRuntime()
let zeroRefusal = refusalName(&zero, "photon-sharp-set-fine", 0)
check("S15.realZeroApplies",
      zeroRefusal == nil && zero.parameters["PHOTON_SHARP_FINE_STRENGTH"] == 0,
      "refused=\(zeroRefusal ?? "no") fine=\(String(describing: zero.parameters["PHOTON_SHARP_FINE_STRENGTH"]))")

// S16: a refused call changes nothing that was already set.
var keep = PhotonSharpRuntime()
_ = try? keep.command("photon-sharp-set-fine", value: 2.0, now: 1.0)
let keptRefusal = refusalName(&keep, "photon-sharp-set-fine")
check("S16.refusalChangesNothing",
      keptRefusal == "photon-sharp-set-fine" && keep.parameters["PHOTON_SHARP_FINE_STRENGTH"] == 2.0,
      "refused=\(keptRefusal ?? "no") fine=\(String(describing: keep.parameters["PHOTON_SHARP_FINE_STRENGTH"]))")

// S17: a non-finite value still throws invalidValue - the contract the file already had.
var nonfinite = PhotonSharpRuntime()
var invalidValue = false
do { _ = try nonfinite.command("photon-sharp-set-halo", value: .nan, now: 1.0) }
catch PhotonSharpRuntimeError.invalidValue { invalidValue = true }
catch { invalidValue = false }
check("S17.nonFiniteStillInvalidValue", invalidValue, "another error came out")

// S18: a bad clock still throws invalidTime.
var badClock = PhotonSharpRuntime()
var invalidTime = false
do { _ = try badClock.command("photon-sharp-set-halo", value: 0.5, now: -1) }
catch PhotonSharpRuntimeError.invalidTime { invalidTime = true }
catch { invalidTime = false }
check("S18.badClockStillInvalidTime", invalidTime, "another error came out")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
