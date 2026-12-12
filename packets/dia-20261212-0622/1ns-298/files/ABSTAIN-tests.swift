import Foundation
import GorAVPlaybackCore

// 1ns-298 (a frame the detector could not evaluate abstains, and uncertainty never becomes
// a full frame). Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum AbstainRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func plane(darkRows: [Int] = [], darkCols: [Int] = [],
                      innerMean: UInt8 = 200, innerPeak: UInt8? = nil) -> LumaPlane {
        let n = 64
        var bytes = [UInt8](repeating: innerMean, count: n * n)
        if let peak = innerPeak { for r in 0..<n { bytes[r * n + 3] = peak } }
        for r in darkRows { for c in 0..<n { bytes[r * n + c] = 0 } }
        for c in darkCols { for r in 0..<n { bytes[r * n + c] = 0 } }
        return LumaPlane(bytes: bytes, width: n, height: n, strideBytes: n)!
    }

    static let bars = plane(darkRows: Array(0..<8) + Array(56..<64))
    static let plain = plane()
    static let badConfig = BorderScanConfig(sampleStride: 0)
    static let dark = plane(darkRows: Array(0..<8) + Array(56..<64), innerMean: 10, innerPeak: 100)

    static func main() {
        // S1 a "no bars" frame still casts a clear vote
        var a = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        _ = a.poll(clock: 1, plane: plain)
        check(a.counters.abstained == 0 && a.counters.suppressedUnstable == 1,
              "S1 a no-bars frame still casts a clear vote")
        // S2 a frame refused for a broken config casts no vote at all
        var b = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        _ = b.poll(clock: 1, plane: plain, config: badConfig)
        check(b.counters.abstained == 1 && b.counters.suppressedUnstable == 0,
              "S2 a refused frame abstains instead of voting")
        // S3 abstentions are counted, and counted apart from suppression
        var c = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        for i in 0..<5 { _ = c.poll(clock: Double(i), plane: plain, config: badConfig) }
        check(c.counters.abstained == 5 && c.counters.suppressedUnstable == 0
                && c.counters.detections == 0 && c.counters.emitted == 0,
              "S3 abstentions are counted apart from suppression")
        // S4 abstentions alone never emit anything
        var d = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        var emitted = false
        for i in 0..<10 {
            if d.poll(clock: Double(i), plane: plain, config: badConfig) != nil { emitted = true }
        }
        check(!emitted, "S4 abstentions alone never emit")
        // S5 a dark frame abstains too: it is not "no bars"
        var e = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        _ = e.poll(clock: 1, plane: dark)
        check(e.counters.abstained == 1 && e.counters.suppressedUnstable == 0,
              "S5 a dark frame abstains rather than clearing")
        // S6 a stable crop is kept through an abstention run: no full-frame jump
        var f = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!
        var crop: CropSuggestion? = nil
        for i in 0..<2 { crop = f.poll(clock: Double(i), plane: bars) ?? crop }
        let emittedCrop = crop
        var clearEmitted = false
        for i in 2..<12 {
            if let s = f.poll(clock: Double(i), plane: dark), s.rect == .full { clearEmitted = true }
        }
        check(emittedCrop != nil && !clearEmitted && f.counters.emittedClears == 0,
              "S6 a stable crop survives an abstention run")
        // S7 abstentions do not pre-pay a clear: the clear still needs its own agreement
        var g = CropDetectionPump(minInterval: 0, requiredAgreement: 3)!
        for i in 0..<2 { _ = g.poll(clock: Double(i), plane: bars) }
        for i in 2..<6 { _ = g.poll(clock: Double(i), plane: plain, config: badConfig) }
        let beforeClear = g.counters.emittedClears
        _ = g.poll(clock: 6, plane: plain)
        check(beforeClear == 0 && g.counters.emittedClears == 0,
              "S7 abstentions do not pre-pay a clear vote")
        // S8 an abstention does not disturb a pending detection run
        var h = CropDetectionPump(minInterval: 0, requiredAgreement: 3)!
        _ = h.poll(clock: 1, plane: bars)
        _ = h.poll(clock: 2, plane: bars)
        _ = h.poll(clock: 3, plane: plain, config: badConfig)
        let third = h.poll(clock: 4, plane: bars)
        check(third != nil && h.counters.emitted == 1,
              "S8 an abstention does not disturb a pending run")
        // S9 frames are seen either way, detections are not
        check(c.counters.framesSeen == 5 && c.counters.detections == 0,
              "S9 an abstained frame is seen but not detected")
        // S10 the abstaining poll returns nothing
        var i2 = CropDetectionPump(minInterval: 0, requiredAgreement: 1)!
        check(i2.poll(clock: 1, plane: plain, config: badConfig) == nil,
              "S10 an abstaining poll returns nothing")
        // S11 detect() and the pump agree on which frames are suggestions
        check(TapCropDetector.detect(bars) != nil && TapCropDetector.detect(dark) == nil
                && TapCropDetector.refusal(dark) != .noBars,
              "S11 the pump's abstain set is the detector's refusal set")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { AbstainRunner.main() } }
