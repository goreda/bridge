import Foundation
import GorAVPlaybackCore

// 1ns-294 (a held live-control actuator names the config fault that held it).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum FenceRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func config(qualified: Bool = true, rate: Double = 2, staleAge: Double = 1,
                       callbackGap: Double = 0.1, referenceInterval: Double = 1,
                       retention: Double = 0.5, samples: Int = 3) -> LiveControlConfig {
        LiveControlConfig(initialGamma: 1, qualified: qualified, rate: rate, staleAge: staleAge,
                          callbackGap: callbackGap, referenceInterval: referenceInterval,
                          retention: retention, maxSettlementSamples: samples,
                          classifyCut: { _, _ in nil },
                          settled: { _ in true },
                          target: { p, _ in p.pbs },
                          velocity: { _, p, _ in p.pbs })
    }

    static func profile(_ id: Int, _ t: Double) -> LiveControlProfile {
        LiveControlProfile(doc: "d", id: id, t: t, pts: t, pbs: 1)
    }

    static func main() {
        // S1 a good config reports nothing
        check(LiveControlActuator.configFaults(config()).isEmpty,
              "S1 a good config reports no faults")
        // S2 the caller's own flag is its own fault
        check(LiveControlActuator.configFaults(config(qualified: false)) == [.notQualified],
              "S2 an unqualified flag is its own fault")
        // S3 a non-finite rate is non-finite, not non-positive
        check(LiveControlActuator.configFaults(config(rate: .infinity)) == [.nonFinite(.rate)],
              "S3 a non-finite rate is not a non-positive one")
        // S4 a zero stale age is not positive
        check(LiveControlActuator.configFaults(config(staleAge: 0)) == [.notPositive(.staleAge, 0)],
              "S4 a zero stale age is not positive")
        // S5 a negative callback gap is not positive
        check(LiveControlActuator.configFaults(config(callbackGap: -1))
                == [.notPositive(.callbackGap, -1)],
              "S5 a negative callback gap is not positive")
        // S6 a non-finite reference interval is non-finite
        check(LiveControlActuator.configFaults(config(referenceInterval: .nan))
                == [.nonFinite(.referenceInterval)],
              "S6 a NaN reference interval is non-finite")
        // S7 a retention of one is out of band, not non-positive
        check(LiveControlActuator.configFaults(config(retention: 1)) == [.retentionOutOfBand(1)],
              "S7 a retention of one is out of band")
        // S8 a retention of zero is not positive
        check(LiveControlActuator.configFaults(config(retention: 0))
                == [.notPositive(.retention, 0)],
              "S8 a zero retention is not positive")
        // S9 a sample floor below one is its own fault
        check(LiveControlActuator.configFaults(config(samples: 0))
                == [.tooFewSettlementSamples(0)],
              "S9 a sample floor below one is its own fault")
        // S10 every fault is listed once, in the fence's own order
        check(LiveControlActuator.configFaults(config(qualified: false, rate: 0, retention: 2, samples: 0))
                == [.notQualified, .notPositive(.rate, 0), .retentionOutOfBand(2),
                    .tooFewSettlementSamples(0)],
              "S10 every fault is listed once in the fence's order")
        // S11 the hold records the fault, and two different faults read differently
        var a1 = LiveControlActuator(config: config(rate: 0))
        _ = a1.observe(profile(1, 1))
        var a2 = LiveControlActuator(config: config(retention: 2))
        _ = a2.observe(profile(1, 1))
        let r1 = a1.diagnostics().reason ?? ""
        let r2 = a2.diagnostics().reason ?? ""
        check(a1.diagnostics().state == .unknown && a2.diagnostics().state == .unknown
                && r1.contains("rate") && !r1.contains("retention")
                && r2.contains("retention") && !r2.contains("rate") && r1 != r2,
              "S11 the hold names the fault it refused on")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { FenceRunner.main() } }
