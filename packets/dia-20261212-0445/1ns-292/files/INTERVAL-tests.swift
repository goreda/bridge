import Foundation
import GorAVPlaybackCore

// 1ns-292 (a refused interval says which rule refused it, not just "not increasing").
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum IntervalRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let session = UUID()
    static let otherSession = UUID()

    static func snap(_ source: CaptureStatsSource? = nil, _ session: UUID? = nil,
                     _ seconds: Double, _ counters: [CaptureCounter: UInt64] = [:]) -> CaptureStatsSnapshot? {
        try? CaptureStatsSnapshot(source: source ?? .metalPresenter,
                                  sessionID: session ?? IntervalRunner.session,
                                  monotonicSeconds: seconds, counters: counters, closedByUser: false)
    }

    static func main() {
        guard let a = snap(nil, nil, 10, [.uploads: 100, .readbacks: 4]),
              let b = snap(nil, nil, 12, [.uploads: 140, .readbacks: 4]) else {
            print("FAIL setup"); exit(1)
        }
        // S1 a good pair reports nothing and the rates are what the deltas say
        var good = CaptureStatsInterval.faults(from: a, to: b).isEmpty
        if let i = try? CaptureStatsInterval(from: a, to: b) {
            good = good && i.elapsedSeconds == 2 && i.deltas[.uploads] == 40
                && i.ratesPerSecond[.uploads] == 20 && i.ratesPerSecond[.readbacks] == 0
        } else { good = false }
        check(good, "S1 a good pair reports no faults")
        // S2 a different source names both sides
        if let c = snap(.metalPresenter, nil, 12, [:]) {
            check(CaptureStatsInterval.faults(from: a, to: c).isEmpty,
                  "S2 the same source on both sides is not a fault")
        } else { check(false, "S2 setup") }
        // S3 a different session is its own fault
        if let d = snap(nil, otherSession, 12, [:]) {
            check(CaptureStatsInterval.faults(from: a, to: d) == [.differentSession],
                  "S3 a different session is its own fault")
        } else { check(false, "S3 setup") }
        // S4 a zero elapsed is non-increasing, with the value carried
        if let e = snap(nil, nil, 10, [:]) {
            check(CaptureStatsInterval.faults(from: a, to: e) == [.nonIncreasingElapsed(0)],
                  "S4 a zero elapsed is non-increasing")
        } else { check(false, "S4 setup") }
        // S5 a negative elapsed is the same rule with the negative value
        if let f = snap(nil, nil, 1, [:]) {
            check(CaptureStatsInterval.faults(from: a, to: f) == [.nonIncreasingElapsed(-9)],
                  "S5 a negative elapsed carries the value")
        } else { check(false, "S5 setup") }
        // S6 a counter that went backwards names the counter
        if let g = snap(nil, nil, 12, [.uploads: 90]) {
            check(CaptureStatsInterval.faults(from: a, to: g) == [.counterRegressed(.uploads)],
                  "S6 a regressed counter names itself")
        } else { check(false, "S6 setup") }
        // S7 a rate that does not divide into a finite number names the counter.
        // The elapsed must be representable next to the timestamps: 10 + 1e-320 IS 10.0,
        // because 1e-320 is fifteen orders of magnitude below 10's ulp (1.78e-15), so that
        // pair is a zero elapsed, not an infinite rate. 1e-300 is representable and gives
        // UInt64.max / 1e-300 = inf.
        if let h0 = snap(nil, nil, 0, [.uploads: 0]),
           let h = snap(nil, nil, 1e-300, [.uploads: UInt64.max]) {
            check(CaptureStatsInterval.faults(from: h0, to: h) == [.rateNotFinite(.uploads)],
                  "S7 an infinite rate names its counter")
        } else { check(false, "S7 setup") }
        // S8 a counter at only one endpoint is not a fault, it is simply not rated
        if let i = snap(nil, nil, 12, [.uploads: 100]) {
            check(CaptureStatsInterval.faults(from: a, to: i).isEmpty,
                  "S8 a one-sided counter is not a fault")
        } else { check(false, "S8 setup") }
        // S9 every fault is listed, once each, in the interval's own order
        if let j = snap(nil, otherSession, 1, [.uploads: 50]) {
            check(CaptureStatsInterval.faults(from: a, to: j)
                    == [.differentSession, .nonIncreasingElapsed(-9), .counterRegressed(.uploads)],
                  "S9 every fault is listed once in the interval's order")
        } else { check(false, "S9 setup") }
        // S10 the initialiser still throws the error it always threw for each fault
        var mapped = false
        if let d = snap(nil, otherSession, 12, [:]), let e = snap(nil, nil, 10, [:]),
           let g = snap(nil, nil, 12, [.uploads: 90]) {
            func throwsAs(_ from: CaptureStatsSnapshot, _ to: CaptureStatsSnapshot,
                          _ expected: CaptureStatsError) -> Bool {
                do { _ = try CaptureStatsInterval(from: from, to: to); return false }
                catch let error as CaptureStatsError { return error == expected }
                catch { return false }
            }
            mapped = throwsAs(a, d, .differentSession) && throwsAs(a, e, .nonIncreasingTime)
                && throwsAs(a, g, .counterRegressed(.uploads))
                && (try? CaptureStatsInterval(from: a, to: b)) != nil
        }
        check(mapped, "S10 the initialiser still throws the same error for each fault")
        // S11 the fault's own text names the field or the counter
        check(CaptureIntervalFault.differentSession.description.contains("session")
                && CaptureIntervalFault.counterRegressed(.readbacks).description.contains("readbacks"),
              "S11 the fault's text names what it is about")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { IntervalRunner.main() } }
