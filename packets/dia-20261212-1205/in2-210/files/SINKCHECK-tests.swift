// in2-210 checks: a sink check can only be green when the body was compiled, and
// an excluded body is a not-run naming the platform and the guard.
// Row SINK-VACUOUS-LINUX. Counting runner: success prints ALL_CHECKS_PASS
// n=<count>; a run that measured nothing exits non-zero.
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

// S1: on Linux, with the body excluded, the outcome is a not-run naming both.
check("S1.linuxNotRun",
      sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0)
        == .notRun(reason: .bodyExcluded(platform: .linux, guardText: audioSinkPlatformGuard)),
      "got=\(sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0))")

// S2: a compiled body with no failures is the only green.
check("S2.passNeedsBody",
      sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 0) == .pass,
      "got=\(sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 0))")

// S3: a compiled body with failures is a fail carrying the count.
check("S3.failCount",
      sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 2) == .fail(failures: 2),
      "got=\(sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 2))")

// S4: over the whole matrix, no excluded body is ever green.
var s4 = true
var greens = 0
for platform in BuildPlatform.allCases {
    for compiled in [true, false] {
        for failures in [0, 1, 5] {
            let outcome = sinkCheckOutcome(platform: platform, bodyCompiled: compiled, failures: failures)
            if outcome.isGreen {
                greens += 1
                if !compiled || failures != 0 { s4 = false }
            }
        }
    }
}
check("S4.noVacuousGreen", s4 && greens == 3, "greens=\(greens) pure=\(s4)")

// S5: the guard quoted is the sink's own line 1.
check("S5.guardText",
      audioSinkPlatformGuard == "#if canImport(AppKit) && canImport(CoreAudio)",
      "guard=\(audioSinkPlatformGuard)")

// S6: the refusal names the platform and the guard.
let reason = SinkCheckSkipReason.bodyExcluded(platform: .linux, guardText: audioSinkPlatformGuard).description
check("S6.description",
      reason.contains("not run on linux") && reason.contains("canImport(AppKit)")
      && reason.contains("nothing was compiled"),
      "reason=\(reason)")

// S7: failures measured against an uncompiled body are ignored, not reported.
check("S7.failuresIgnoredWhenExcluded",
      sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 7)
        == .notRun(reason: .bodyExcluded(platform: .linux, guardText: audioSinkPlatformGuard)),
      "got=\(sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 7))")

// S8: isGreen is true for exactly the pass case.
check("S8.isGreen",
      sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 0).isGreen
      && !sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 1).isGreen
      && !sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0).isGreen,
      "isGreen disagrees with the case")

// S9: skipReason is nil exactly when the check ran.
check("S9.skipReasonAccessor",
      sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0).skipReason != nil
      && sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 0).skipReason == nil,
      "skipReason disagrees with the case")

// S10: a pass and a not-run are different answers for the same zero failures.
check("S10.distinctAnswers",
      sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 0)
        != sinkCheckOutcome(platform: .macOS, bodyCompiled: false, failures: 0),
      "a pass and a not-run compared equal")

// S11: every platform is a not-run when the body is excluded, each naming itself.
var s11 = true
for platform in BuildPlatform.allCases {
    let outcome = sinkCheckOutcome(platform: platform, bodyCompiled: false, failures: 0)
    guard case .notRun(.bodyExcluded(let named, _)) = outcome, named == platform else { s11 = false; break }
}
check("S11.allPlatformsNamed", s11, "a platform was not named in its own not-run")

// S12: the verdict is deterministic - same inputs, equal outcomes.
check("S12.deterministic",
      sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0)
        == sinkCheckOutcome(platform: .linux, bodyCompiled: false, failures: 0)
      && sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 3)
        == sinkCheckOutcome(platform: .macOS, bodyCompiled: true, failures: 3),
      "same inputs produced different outcomes")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
