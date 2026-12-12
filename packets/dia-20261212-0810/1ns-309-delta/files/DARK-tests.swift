import Foundation
import GorAVPlaybackCore

// 1ns-309 (a dark-fraction measurement that cannot be taken says why, instead of answering nil).
// Ten checks executed, no loop, ALL_CHECKS_PASS n=10.

enum DarkRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let black = [UInt8](repeating: 0, count: 16)
        let white = [UInt8](repeating: 255, count: 16)

        // D1 a black frame is fully dark
        var d1 = false
        if case .success(let v) = StereoLookProducer.darkFractionOutcome(black, width: 2, height: 2, bytesPerRow: 8, order: .rgba) {
            d1 = v == 1.0
        }
        check(d1, "D1 a black frame measures fully dark")

        // D2 a white frame is not dark at all
        var d2 = false
        if case .success(let v) = StereoLookProducer.darkFractionOutcome(white, width: 2, height: 2, bytesPerRow: 8, order: .bgra) {
            d2 = v == 0.0
        }
        check(d2, "D2 a white frame measures not dark")

        // D3 a non-positive width is named
        check(StereoLookProducer.darkFractionOutcome(black, width: 0, height: 2, bytesPerRow: 8, order: .rgba)
              == .failure(.nonPositiveWidth(0)), "D3 a zero width is refused by name")

        // D4 a non-positive height is named
        check(StereoLookProducer.darkFractionOutcome(black, width: 2, height: -1, bytesPerRow: 8, order: .rgba)
              == .failure(.nonPositiveHeight(-1)), "D4 a negative height is refused by name")

        // D5 a non-positive stride is named
        check(StereoLookProducer.darkFractionOutcome(black, width: 2, height: 2, bytesPerRow: 0, order: .rgba)
              == .failure(.nonPositiveStride(0)), "D5 a zero stride is refused by name")

        // D6 a stride smaller than one row is named with both numbers
        check(StereoLookProducer.darkFractionOutcome(black, width: 2, height: 2, bytesPerRow: 4, order: .rgba)
              == .failure(.strideTooSmall(bytesPerRow: 4, rowBytes: 8)),
              "D6 a stride smaller than one row is refused with both numbers")

        // D7 a buffer shorter than the strided frame is named with both numbers
        check(StereoLookProducer.darkFractionOutcome([UInt8](repeating: 0, count: 12), width: 2, height: 2,
                                                     bytesPerRow: 8, order: .rgba)
              == .failure(.bufferTooShort(required: 16, available: 12)),
              "D7 a short buffer is refused with both numbers")

        // D8 a width whose row size overflows is named, not silently wrapped
        check(StereoLookProducer.darkFractionOutcome(black, width: Int.max / 2, height: 1, bytesPerRow: 8, order: .rgba)
              == .failure(.widthOverflow(width: Int.max / 2)), "D8 an overflowing width is refused by name")

        // D9 the optional answer is nil exactly when the named form fails
        var agrees = true
        let inputs: [(Int, Int, Int)] = [(2, 2, 8), (0, 2, 8), (2, -1, 8), (2, 2, 0), (2, 2, 4),
                                         (Int.max / 2, 1, 8)]
        for (w, h, stride) in inputs {
            let outcome = StereoLookProducer.darkFractionOutcome(black, width: w, height: h, bytesPerRow: stride, order: .rgba)
            var failed = false
            if case .failure = outcome { failed = true }
            if (StereoLookProducer.darkFraction(black, width: w, height: h, bytesPerRow: stride, order: .rgba) == nil) != failed {
                agrees = false
            }
        }
        check(agrees, "D9 the optional answer is nil exactly when the named form fails")

        // D10 the eight refusals are eight different answers
        let all: [StereoLookProducer.DarkFractionRefusal] = [
            .nonPositiveWidth(0), .nonPositiveHeight(0), .nonPositiveStride(0), .widthOverflow(width: 0),
            .strideTooSmall(bytesPerRow: 0, rowBytes: 0), .offsetOverflow(height: 0, bytesPerRow: 0),
            .sizeOverflow(height: 0, bytesPerRow: 0), .bufferTooShort(required: 0, available: 0)]
        var unique: [StereoLookProducer.DarkFractionRefusal] = []
        for refusal in all where !unique.contains(refusal) { unique.append(refusal) }
        check(unique.count == 8, "D10 the eight refusals are eight different answers")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { DarkRunner.main() } }
