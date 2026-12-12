import Foundation
import GorAVPlaybackCore

// 1ns-290 (the comparison's ten-fault `.invalidWorkload` becomes named workload faults).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum HeatRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static let goodHash = String(repeating: "a", count: 64)

    static func work(_ film: String = goodHash, _ settings: String = goodHash,
                     start: Double = 0, end: Double = 1,
                     width: Int = 1920, height: Int = 1080, rate: Double = 1) -> HeatWorkload {
        HeatWorkload(filmSHA256: film, settingsSHA256: settings, startPTS: start, endPTS: end,
                     width: width, height: height, playbackRate: rate)
    }

    static func trial(_ engine: HeatComparisonEngine, _ workload: HeatWorkload,
                      start: Double, end: Double) -> HeatTrial {
        HeatTrial(engine: engine, runID: UUID(), processInstanceID: UUID(), workload: workload,
                  cpuStart: ProcessCPUReading(monotonicSeconds: start, userSeconds: 1, systemSeconds: 1),
                  cpuEnd: ProcessCPUReading(monotonicSeconds: end, userSeconds: 3, systemSeconds: 2))
    }

    static func main() {
        // S1 a good workload reports nothing
        check(HeatWorkload.faults(in: work()).isEmpty, "S1 a good workload reports no faults")
        // S2 a film hash that is not 64 characters names the film field, and nothing else
        check(HeatWorkload.faults(in: work(String(repeating: "a", count: 63)))
                == [.malformedHash(.filmSHA256)],
              "S2 a short film hash names the film field")
        // S3 an uppercase settings hash is not lowercase hex, and names the settings field
        check(HeatWorkload.faults(in: work(goodHash, String(repeating: "A", count: 64)))
                == [.malformedHash(.settingsSHA256)],
              "S3 an uppercase settings hash names the settings field")
        // S4 a non-finite start is non-finite, not negative
        check(HeatWorkload.faults(in: work(start: .nan)) == [.nonFinite(.startPTS)],
              "S4 a non-finite start is not a negative start")
        // S5 a negative start keeps its own name
        check(HeatWorkload.faults(in: work(start: -1)) == [.negativeStart(-1)],
              "S5 a negative start is its own fault")
        // S6 an end that does not advance the range is an empty range, with both numbers
        check(HeatWorkload.faults(in: work(start: 2, end: 2))
                == [.emptyRange(startPTS: 2, endPTS: 2)],
              "S6 an end that does not advance is an empty range")
        // S7 an empty frame names both dimensions
        check(HeatWorkload.faults(in: work(width: 0)) == [.emptyFrame(width: 0, height: 1080)],
              "S7 an empty frame names both dimensions")
        // S8 a rate of zero is its own fault, not a non-finite one
        check(HeatWorkload.faults(in: work(rate: 0)) == [.nonPositiveRate(0)],
              "S8 a zero rate is its own fault")
        // S9 every fault is listed, once each, in the predicate's own order
        check(HeatWorkload.faults(in: work(String(repeating: "z", count: 64), start: -2, rate: -1))
                == [.malformedHash(.filmSHA256), .negativeStart(-2), .nonPositiveRate(-1)],
              "S9 every fault is listed once in declaration order")
        // S10 the comparison still builds a good pair and still refuses a faulty workload
        var built = false
        if let c = try? HeatComparison(gorav: trial(.gorav, work(), start: 10, end: 12),
                                      mpv: trial(.mpv, work(), start: 20, end: 22)) {
            built = c.goravCoreUtilization > 0 && c.mpvCoreUtilization > 0
                && c.coreUtilizationDifference == c.goravCoreUtilization - c.mpvCoreUtilization
        }
        var refused = false
        do {
            _ = try HeatComparison(gorav: trial(.gorav, work(width: 0), start: 10, end: 12),
                                   mpv: trial(.mpv, work(), start: 20, end: 22))
        } catch HeatComparisonError.invalidWorkload { refused = true } catch { }
        check(built && refused, "S10 a good pair builds and a faulty workload still throws")
        // S11 the fault's own text names the field it is about
        check(HeatWorkloadFault.malformedHash(.settingsSHA256).description.contains("settingsSHA256")
                && HeatWorkloadFault.nonPositiveRate(-1).description.contains("playbackRate"),
              "S11 the fault's text names its field")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { HeatRunner.main() } }
