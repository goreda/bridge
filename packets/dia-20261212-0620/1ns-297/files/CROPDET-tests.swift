import Foundation
import GorAVPlaybackCore

// 1ns-297 (a frame that yields no crop suggestion says why).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum CropDetRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    /// 64x64 plane. `darkRows`/`darkCols` are made bar-dark (0); everything else is bright.
    static func plane(darkRows: [Int] = [], darkCols: [Int] = [],
                      innerMean: UInt8 = 200, innerPeak: UInt8? = nil) -> LumaPlane {
        let n = 64
        var bytes = [UInt8](repeating: innerMean, count: n * n)
        if let peak = innerPeak {
            for r in 0..<n { bytes[r * n + 3] = peak }
        }
        for r in darkRows { for c in 0..<n { bytes[r * n + c] = 0 } }
        for c in darkCols { for r in 0..<n { bytes[r * n + c] = 0 } }
        return LumaPlane(bytes: bytes, width: n, height: n, strideBytes: n)!
    }

    static let topRows = Array(0..<8)
    static let bottomRows = Array(56..<64)

    static func main() {
        // S1 a frame with no bars refuses with .noBars
        let plain = plane()
        check(TapCropDetector.refusal(plain) == .noBars && TapCropDetector.detect(plain) == nil,
              "S1 a frame with no bars refuses with noBars")
        // S2 an invalid config refuses as such, and a stride of zero never reaches the scan
        let badConfig = BorderScanConfig(sampleStride: 0)
        check(TapCropDetector.refusal(plain, config: badConfig) == .invalidConfig
                && TapCropDetector.detect(plain, config: badConfig) == nil,
              "S2 an invalid config refuses before the scan")
        // S3 a letterboxed frame yields a suggestion and no refusal
        let bars = plane(darkRows: topRows + bottomRows)
        check(TapCropDetector.refusal(bars) == nil && TapCropDetector.detect(bars) != nil,
              "S3 a letterboxed frame yields a suggestion")
        // S4 bars covering too much of the height are named as such
        let tall = plane(darkRows: Array(0..<16) + Array(48..<64))
        check(TapCropDetector.refusal(tall) == .barShareTooLarge(topBottom: true),
              "S4 a tall bar share is named")
        // S5 bars covering too much of the width are named as such
        let wide = plane(darkCols: Array(0..<16) + Array(48..<64))
        check(TapCropDetector.refusal(wide) == .barShareTooLarge(topBottom: false),
              "S5 a wide bar share is named")
        // S6 an inner region below the remain share is named
        let strict = BorderScanConfig(minRemainFraction: 0.9)
        check(TapCropDetector.refusal(bars, config: strict) == .innerTooSmall(width: 64, height: 48),
              "S6 a small inner region is named")
        // S7 a dark frame is its own refusal, not "no bars"
        let dark = plane(darkRows: topRows + bottomRows, innerMean: 10, innerPeak: 100)
        if case .darkFrame = TapCropDetector.refusal(dark) {
            check(TapCropDetector.detect(dark) == nil, "S7 a dark frame is its own refusal")
        } else {
            check(false, "S7 a dark frame is its own refusal")
        }
        // S8 the refusal is nil exactly when a suggestion exists
        let samples = [plain, bars, tall, wide, dark]
        check(samples.allSatisfy { (TapCropDetector.refusal($0) == nil)
                                    == (TapCropDetector.detect($0) != nil) },
              "S8 refusal is nil exactly when a suggestion exists")
        // S9 a valid letterbox still reports the rect the detector always reported
        var rectOK = false
        if let s = TapCropDetector.detect(bars) {
            rectOK = s.rect.y > 0 && s.rect.h < 1 && s.confidence >= 0.5 && s.confidence <= 1
        }
        check(rectOK, "S9 the accepted suggestion keeps its rect and confidence")
        // S10 the refusal's own text names its subject
        check(TapCropDetector.CropDetectionRefusal.darkFrame(meanLuma: 9).description.contains("bar-dark")
                && TapCropDetector.CropDetectionRefusal.invalidConfig.description.contains("config"),
              "S10 the refusal's text names its subject")
        // S11 the pump still counts a refused frame as a clear vote: this card does not
        // change that, and pinning it here is what makes the next card honest
        var pump = CropDetectionPump(minInterval: 0, requiredAgreement: 2)!   // init is failable
        _ = pump.poll(clock: 1, plane: plane(), config: badConfig)
        check(pump.counters.suppressedUnstable == 1 && pump.counters.detections == 0,
              "S11 the pump still counts a refused frame as a clear vote")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { CropDetRunner.main() } }
