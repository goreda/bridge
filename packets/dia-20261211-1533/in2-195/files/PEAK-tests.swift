import Foundation
import GorAVPlaybackCore

// in2-195 (CONF-hdr-fix-hdr-compute-peak, CONF-dolby-vision-hdr-compute-peak,
// CONF-sdr-fix-hdr-compute-peak) tests. Counting runner. Twelve top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum PEAKRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 an absent value is empty, and the caller keeps the profile's answer
        check(selectPeakCompute(configured: nil) == .failure(.empty), "S1 nil is empty")
        // S2 a blank value is empty too
        check(selectPeakCompute(configured: "   ") == .failure(.empty), "S2 blank is empty")
        // S3 the profile value no means the peaks are carried
        check(selectPeakCompute(configured: " no ") == .success(PeakComputeSelection(compute: .carried, receipt: "compute-peak:no:carried")),
              "S3 no is carried")
        // S4 yes means measured, and the seam says so rather than silently carrying
        check(selectPeakCompute(configured: "yes") == .success(PeakComputeSelection(compute: .measured, receipt: "compute-peak:yes:measured")),
              "S4 yes is measured")
        // S5 an alias the profiles never carry is refused, not accepted
        check(selectPeakCompute(configured: "true") == .failure(.unknownValue(reported: "true")), "S5 true refused as unknown")
        // S6 the match is case-sensitive
        check(selectPeakCompute(configured: "NO") == .failure(.unknownValue(reported: "NO")), "S6 NO refused by case")
        // S7-S9 all three configured profiles reach the same seam and answer carried
        check(PeakComputeSelection.forProfile(.sdr) == PeakComputeSelection(compute: .carried, receipt: "compute-peak:sdr:carried"),
              "S7 sdr is carried")
        check(PeakComputeSelection.forProfile(.hdr) == PeakComputeSelection(compute: .carried, receipt: "compute-peak:hdr:carried"),
              "S8 hdr is carried")
        check(PeakComputeSelection.forProfile(.dolbyVision) == PeakComputeSelection(compute: .carried, receipt: "compute-peak:dolbyVision:carried"),
              "S9 dolbyVision is carried")
        // S10 the type's literal and this seam can never disagree
        check(P12Profile.sdr.computeDynamicPeak == (PeakComputeSelection.forProfile(.sdr).compute == .measured)
              && P12Profile.hdr.computeDynamicPeak == (PeakComputeSelection.forProfile(.hdr).compute == .measured)
              && P12Profile.dolbyVision.computeDynamicPeak == (PeakComputeSelection.forProfile(.dolbyVision).compute == .measured),
              "S10 computeDynamicPeak agrees with the seam for all three")
        // S11 a carried selection hands the encoder the plan's own numbers
        let plan = ColorStage.plan(source: SourceSignal(trc: .bt2020PQ, sourcePeakNits: 1000),
                                   target: DisplayTarget(targetTRC: .bt709, peakNits: 100)!,
                                   hardwareToneMapper: true)
        let carried = PeakComputeSelection(compute: .carried, receipt: "compute-peak:no:carried")
        check(peaksForEncoder(plan, selection: carried) == .success(PeakPair(sourcePeakNits: plan.sourcePeakNits, targetPeakNits: plan.targetPeakNits)),
              "S11 carried peaks are the plan's numbers unchanged")
        // S12 a measured selection is refused by name: this module has no measurement path
        let measured = PeakComputeSelection(compute: .measured, receipt: "compute-peak:yes:measured")
        check(peaksForEncoder(plan, selection: measured) == .failure(.measurementNotAvailable),
              "S12 measured is refused by name")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PEAKRunner.main() } }
