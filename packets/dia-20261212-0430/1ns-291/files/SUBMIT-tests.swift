import Foundation
import GorAVPlaybackCore

// 1ns-291 (a refused submission sample says which end of the interval refused it).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum SubmitRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let session = UUID()
    static let clock = 100.0

    static func sample(_ begin: Double, end: Double?, frame: UInt64 = 1) -> CaptureSubmissionSample {
        CaptureSubmissionSample(sessionID: session, frameID: frame,
                                beginSeconds: begin, commitEndSeconds: end)
    }

    static func presenter() throws -> CaptureHUDFeed {
        let snapshot = try CaptureStatsSnapshot(source: .metalPresenter, sessionID: session,
                                                monotonicSeconds: clock, counters: [:],
                                                closedByUser: false)
        return CaptureHUDFeed(current: snapshot)
    }

    static func main() {
        // S1 a sample inside the clock reports nothing
        check(sample(10, end: 12).faults(clock: clock).isEmpty,
              "S1 a good sample reports no faults")
        // S2 a non-finite begin is non-finite, not negative
        check(sample(.infinity, end: nil).faults(clock: clock) == [.nonFinite(.beginSeconds)],
              "S2 a non-finite begin is not a negative one")
        // S3 a negative begin keeps its own name
        check(sample(-1, end: nil).faults(clock: clock) == [.negativeBegin(-1)],
              "S3 a negative begin is its own fault")
        // S4 a begin after the presenter clock carries both numbers
        check(sample(120, end: nil).faults(clock: clock)
                == [.beginBeyondClock(begin: 120, clock: clock)],
              "S4 a begin past the clock names both numbers")
        // S5 a non-finite end is its own field
        check(sample(10, end: .nan).faults(clock: clock) == [.nonFinite(.commitEndSeconds)],
              "S5 a non-finite end names the end field")
        // S6 an end before the begin is its own fault, with both numbers
        check(sample(10, end: 9).faults(clock: clock) == [.endBeforeBegin(begin: 10, end: 9)],
              "S6 an end before the begin is its own fault")
        // S7 an end past the clock is its own fault
        check(sample(10, end: 130).faults(clock: clock)
                == [.endBeyondClock(end: 130, clock: clock)],
              "S7 an end past the clock names both numbers")
        // S8 a sample with no end has no end faults: it is incomplete, not refused
        check(sample(10, end: nil).faults(clock: clock).isEmpty,
              "S8 an incomplete sample is not a refused one")
        // S9 every fault is listed, once each, in the report's own order
        check(sample(-5, end: 200).faults(clock: clock)
                == [.negativeBegin(-5), .endBeyondClock(end: 200, clock: clock)],
              "S9 every fault is listed once in the report's order")
        // S10 the report still builds a good set and still refuses a bad sample
        var built = false
        if let p = try? presenter(),
           let report = try? CaptureHeatReport(presenter: p,
                                               submissionSamples: [sample(10, end: 12, frame: 1),
                                                                   sample(20, end: nil, frame: 2)]) {
            built = report.completeSubmissionSamples == 1 && report.incompleteSubmissionSamples == 1
                && report.meanSubmissionWallSeconds == 2 && report.maxSubmissionWallSeconds == 2
        }
        var refused = false
        if let p = try? presenter() {
            do { _ = try CaptureHeatReport(presenter: p, submissionSamples: [sample(10, end: 130)]) }
            catch CaptureHeatReportError.invalidSubmissionTime { refused = true } catch { }
        }
        check(built && refused, "S10 a good set builds and a bad sample still throws")
        // S11 the fault's own text names the field it is about
        check(CaptureSubmissionFault.endBeforeBegin(begin: 1, end: 0).description.contains("commitEndSeconds")
                && CaptureSubmissionFault.negativeBegin(-1).description.contains("beginSeconds"),
              "S11 the fault's text names its field")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SubmitRunner.main() } }
