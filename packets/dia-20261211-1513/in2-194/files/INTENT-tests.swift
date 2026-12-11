import Foundation
import GorAVPlaybackCore

// in2-194 (CONF-global-target-colorspace-hint) tests. Counting runner. Ten
// top-level check statements, no loop, so the run must print ALL_CHECKS_PASS n=10.

enum INTENTRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 the hint is off and the stream is HDR: the surface must NOT claim a negotiated HDR intent
        check(decideSurfaceIntent(hintEnabled: false, decoderIsHDR: true, screenSupportsEDR: true)
              == SurfaceIntentDecision(intent: .tonemappedHDRtoSDR, reason: .hintDisabled),
              "S1 hint off with HDR tonemaps")
        // S2 hint off and an SDR stream is plain SDR, with no fallback claimed
        check(decideSurfaceIntent(hintEnabled: false, decoderIsHDR: false, screenSupportsEDR: true)
              == SurfaceIntentDecision(intent: .nativeSDR, reason: nil),
              "S2 hint off with SDR is native SDR")
        // S3 hint on, HDR stream, EDR screen: native HDR
        check(decideSurfaceIntent(hintEnabled: true, decoderIsHDR: true, screenSupportsEDR: true)
              == SurfaceIntentDecision(intent: .nativeHDR, reason: nil),
              "S3 hint on, HDR, EDR is native HDR")
        // S4 hint on, HDR stream, no EDR headroom: tonemap with the named reason
        check(decideSurfaceIntent(hintEnabled: true, decoderIsHDR: true, screenSupportsEDR: false)
              == SurfaceIntentDecision(intent: .tonemappedHDRtoSDR, reason: .noExtendedDynamicRangeHeadroom),
              "S4 no EDR headroom tonemaps with its reason")
        // S5 hint on, SDR stream, EDR screen: still plain SDR - there is nothing to extend
        check(decideSurfaceIntent(hintEnabled: true, decoderIsHDR: false, screenSupportsEDR: true)
              == SurfaceIntentDecision(intent: .nativeSDR, reason: nil),
              "S5 SDR stream is native SDR")
        // S6 hint on, SDR stream, no EDR: native SDR, and the decoder is not a fallback
        check(decideSurfaceIntent(hintEnabled: true, decoderIsHDR: false, screenSupportsEDR: false)
              == SurfaceIntentDecision(intent: .nativeSDR, reason: nil),
              "S6 SDR stream without EDR is native SDR")
        // S7 the disabled-hint decision never returns nativeHDR, whatever the screen says
        check(decideSurfaceIntent(hintEnabled: false, decoderIsHDR: true, screenSupportsEDR: true).intent != .nativeHDR
              && decideSurfaceIntent(hintEnabled: false, decoderIsHDR: true, screenSupportsEDR: false).intent != .nativeHDR,
              "S7 hint off never claims HDR")
        // S8 native HDR is claimed only when all three conditions hold
        let allCombos = [true, false].flatMap { h in [true, false].flatMap { d in [true, false].map { e in (h, d, e) } } }
        let nativeHDRCases = allCombos.filter {
            decideSurfaceIntent(hintEnabled: $0.0, decoderIsHDR: $0.1, screenSupportsEDR: $0.2).intent == .nativeHDR
        }
        check(nativeHDRCases.count == 1 && nativeHDRCases[0] == (true, true, true),
              "S8 native HDR only for hint+HDR+EDR")
        // S9 every tonemapped decision carries a reason
        let tonemapped = allCombos.filter {
            decideSurfaceIntent(hintEnabled: $0.0, decoderIsHDR: $0.1, screenSupportsEDR: $0.2).intent == .tonemappedHDRtoSDR
        }
        check(!tonemapped.isEmpty && tonemapped.allSatisfy {
            decideSurfaceIntent(hintEnabled: $0.0, decoderIsHDR: $0.1, screenSupportsEDR: $0.2).reason != nil
        }, "S9 every tonemap names its reason")
        // S10 the decision is pure: the same inputs give the same answer twice
        let a = decideSurfaceIntent(hintEnabled: true, decoderIsHDR: true, screenSupportsEDR: false)
        let b = decideSurfaceIntent(hintEnabled: true, decoderIsHDR: true, screenSupportsEDR: false)
        check(a == b, "S10 decision is pure")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { INTENTRunner.main() } }
