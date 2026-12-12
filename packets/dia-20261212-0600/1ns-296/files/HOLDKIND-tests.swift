import Foundation
import GorAVPlaybackCore

// 1ns-296 (a live-control hold is a named kind, not only a sentence).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum HoldRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func config(qualified: Bool = true) -> LiveControlConfig {
        LiveControlConfig(initialGamma: 1, qualified: qualified, rate: 2, staleAge: 1,
                          callbackGap: 0.1, referenceInterval: 1, retention: 0.5,
                          maxSettlementSamples: 3,
                          classifyCut: { _, _ in nil },
                          settled: { _ in true },
                          target: { p, _ in p.pbs },
                          velocity: { _, p, _ in p.pbs })
    }

    static func profile(_ id: Int, _ t: Double) -> LiveControlProfile {
        LiveControlProfile(doc: "d", id: id, t: t, pts: t, pbs: 1)
    }

    static func main() {
        // S1 an invalid profile is its own kind, and the sentence is unchanged
        var a = LiveControlActuator(config: config())
        _ = a.observe(nil)
        check(a.diagnostics().holdKind == .invalidProfile
                && a.diagnostics().reason == "invalid-profile",
              "S1 an invalid profile is its own kind")
        // S2 a document change resets the session and then reads ready in the same call:
        // the document hold is transient by design, and the decision must say so
        var b = LiveControlActuator(config: config())
        _ = b.observe(profile(1, 1))
        check(b.diagnostics().state == .ready && b.diagnostics().holdKind == nil
                && b.diagnostics().reason == nil,
              "S2 a document change resets and reads ready")
        // S3 a repeated profile is its own kind
        var c = LiveControlActuator(config: config())
        _ = c.observe(profile(1, 1))
        _ = c.observe(profile(1, 1))
        check(c.diagnostics().holdKind == .repeatedProfile,
              "S3 a repeated profile is its own kind")
        // S4 an unqualified config is its own kind, and the sentence still names the fault
        var d = LiveControlActuator(config: LiveControlConfig(
            initialGamma: 1, qualified: true, rate: 0, staleAge: 1, callbackGap: 0.1,
            referenceInterval: 1, retention: 0.5, maxSettlementSamples: 3,
            classifyCut: { _, _ in nil }, settled: { _ in true },
            target: { p, _ in p.pbs }, velocity: { _, p, _ in p.pbs }))
        _ = d.observe(profile(1, 1))
        check(d.diagnostics().holdKind == .unqualified
                && (d.diagnostics().reason ?? "").contains("rate"),
              "S4 an unqualified config is its own kind and names its fault")
        // S5 a non-finite clock is its own kind
        var e = LiveControlActuator(config: config())
        _ = e.tick(.nan)
        check(e.diagnostics().holdKind == .invalidClock, "S5 a non-finite clock is its own kind")
        // S6 the decision carries the kind beside the sentence
        let dec = a.diagnostics()
        check(dec.holdKind == .invalidProfile && dec.reason != nil,
              "S6 the decision carries the kind beside the sentence")
        // S7 a fresh actuator holds nothing
        let fresh = LiveControlActuator(config: config()).diagnostics()
        check(fresh.holdKind == nil && fresh.reason == nil, "S7 a fresh actuator holds nothing")
        // S8 the vocabulary is complete
        check(LiveControlHold.allCases.count == 11, "S8 the vocabulary has eleven kinds")
        // S9 each kind's raw value is the word the actuator records
        let words = Set(LiveControlHold.allCases.map { $0.rawValue })
        check(words == Set(["invalid-profile", "document", "repeated-profile", "unqualified",
                            "observation-gap", "invalid-target", "invalid-clock", "callback-gap",
                            "stale", "invalid-actuator", "settlement-unresolved"]),
              "S9 each kind's raw value is a recorded word")
        // S10 the settlement hold has its own word
        check(LiveControlHold.settlementUnresolved.rawValue == "settlement-unresolved",
              "S10 the settlement hold has its own word")
        // S11 the kind is not sticky: a repeated profile holds, the next profile does not
        var f = LiveControlActuator(config: config())
        _ = f.observe(profile(1, 1))
        _ = f.observe(profile(1, 1))
        let held = f.diagnostics().holdKind
        _ = f.observe(profile(2, 2))
        check(held == .repeatedProfile && f.diagnostics().holdKind != .repeatedProfile,
              "S11 the kind moves with the decision, it is not sticky")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { HoldRunner.main() } }
