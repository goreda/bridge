import Foundation
import GorAVPlaybackCore

// in2-197 (PROP-hls-bitrate) tests. Counting runner. Ten top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=10.

enum BITRATERunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 an absent rate is absent, not zero
        check(assessHLSBitrate(measured: nil, segmentDurationSecs: 6) == .failure(.absent), "S1 nil is absent")
        // S2 a blank rate is absent too
        check(assessHLSBitrate(measured: "  ", segmentDurationSecs: 6) == .failure(.absent), "S2 blank is absent")
        // S3 an unparsable rate is named, carrying the string as passed
        check(assessHLSBitrate(measured: "6Mbps", segmentDurationSecs: 6) == .failure(.notANumber(reported: "6Mbps")),
              "S3 unparsable named")
        // S4 a zero rate cannot be projected
        check(assessHLSBitrate(measured: "0", segmentDurationSecs: 6) == .failure(.notPositive(reported: "0")),
              "S4 zero refused")
        // S5 a negative rate cannot be projected
        check(assessHLSBitrate(measured: "-5", segmentDurationSecs: 6) == .failure(.notPositive(reported: "-5")),
              "S5 negative refused")
        // S6 a zero duration cannot be projected
        check(assessHLSBitrate(measured: "6000000", segmentDurationSecs: 0) == .failure(.badDuration(reported: 0)),
              "S6 zero duration refused")
        // S7 6 Mbit/s for 6 s is 4.5 MB, inside the pinned caps, no cap at risk
        check(assessHLSBitrate(measured: "6000000", segmentDurationSecs: 6)
                == .success(HLSBitrateAssessment(bitrateBitsPerSec: 6000000, projectedSegmentBytes: 4500000, atRisk: [])),
              "S7 pinned budget fits")
        // S8 the same rate for 30 s is 22.5 MB and breaks the pinned segment cap
        check(assessHLSBitrate(measured: "6000000", segmentDurationSecs: 30)
                == .success(HLSBitrateAssessment(bitrateBitsPerSec: 6000000, projectedSegmentBytes: 22500000, atRisk: [.segment])),
              "S8 segment cap at risk")
        // S9 a budget whose total is tighter than its segment cap reports both, in order
        let tight = HLSCacheBudget(playlistCapBytes: 1 * 1024 * 1024, initSegmentCapBytes: 4 * 1024 * 1024,
                                   segmentCapBytes: 16 * 1024 * 1024, totalBudgetBytes: 1 * 1024 * 1024,
                                   requestTimeoutSecs: 10, resourceTimeoutSecs: 20, sharedURLCacheDisabled: true)
        check(assessHLSBitrate(measured: "6000000", segmentDurationSecs: 30, budget: tight)
                == .success(HLSBitrateAssessment(bitrateBitsPerSec: 6000000, projectedSegmentBytes: 22500000, atRisk: [.segment, .total])),
              "S9 both caps in order")
        // S10 the projection rounds up, never down
        check(assessHLSBitrate(measured: "1000001", segmentDurationSecs: 1)
                == .success(HLSBitrateAssessment(bitrateBitsPerSec: 1000001, projectedSegmentBytes: 125001, atRisk: [])),
              "S10 projection rounds up")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { BITRATERunner.main() } }
