import Foundation
import GorAVPlaybackCore

// 1ns-295 (a picture rect that cannot be measured says which way it does not fit).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum RectRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> PhotonPictureRect {
        PhotonPictureRect(x: x, y: y, width: w, height: h)
    }

    static func main() {
        // S1 a rect inside the frame reports nothing, and valid() agrees
        let good = rect(4, 4, 16, 16)
        check(good.faults(width: 100, height: 100).isEmpty && good.valid(width: 100, height: 100),
              "S1 a fitting rect reports no faults")
        // S2 a negative origin is its own fault
        check(rect(-1, 0, 16, 16).faults(width: 100, height: 100)
                == [.negativeOrigin(x: -1, y: 0)],
              "S2 a negative origin is its own fault")
        // S3 a rect narrower than the minimum is its own fault, and names the minimum
        check(rect(0, 0, 6, 16).faults(width: 100, height: 100)
                == [.tooSmall(width: 6, height: 16, minimum: 7)],
              "S3 a too-small rect names the minimum")
        // S4 exactly the minimum is accepted
        check(rect(0, 0, 7, 7).faults(width: 100, height: 100).isEmpty,
              "S4 exactly the minimum is accepted")
        // S5 a rect that runs past the right edge does not fit
        check(rect(90, 0, 16, 16).faults(width: 100, height: 100)
                == [.exceedsFrame(width: 16, height: 16, frameWidth: 100, frameHeight: 100)],
              "S5 a rect past the right edge does not fit")
        // S6 a rect that runs past the bottom edge does not fit either
        check(rect(0, 90, 16, 16).faults(width: 100, height: 100)
                == [.exceedsFrame(width: 16, height: 16, frameWidth: 100, frameHeight: 100)],
              "S6 a rect past the bottom edge does not fit")
        // S7 an origin beyond the frame is a fit fault, not a negative one
        check(rect(200, 0, 16, 16).faults(width: 100, height: 100)
                == [.exceedsFrame(width: 16, height: 16, frameWidth: 100, frameHeight: 100)],
              "S7 an origin past the frame is a fit fault")
        // S8 every fault is listed once, in the predicate's own order
        check(rect(-1, -1, 6, 200).faults(width: 100, height: 100)
                == [.negativeOrigin(x: -1, y: -1),
                    .tooSmall(width: 6, height: 200, minimum: 7),
                    .exceedsFrame(width: 6, height: 200, frameWidth: 100, frameHeight: 100)],
              "S8 every fault is listed once in order")
        // S9 a bad rect and a bad luma buffer no longer read the same
        let luma = [Float](repeating: 0.5, count: 100 * 100)
        var rectMessage = ""
        do {
            _ = try PhotonSourceMeasurementReference.measure(
                luma: luma, width: 100, height: 100, rect: rect(90, 0, 16, 16),
                binding: PhotonSourceBinding(session: 1, generation: 1, frameIndex: 1),
                domain: .decodedSDRSignal)
        } catch PhotonV4Error.invalid(let m) {
            rectMessage = m
        } catch { rectMessage = "other" }
        var lumaMessage = ""
        do {
            _ = try PhotonSourceMeasurementReference.measure(
                luma: [Float](repeating: 0.5, count: 10), width: 100, height: 100,
                rect: rect(4, 4, 16, 16),
                binding: PhotonSourceBinding(session: 1, generation: 1, frameIndex: 1),
                domain: .decodedSDRSignal)
        } catch PhotonV4Error.invalid(let m) {
            lumaMessage = m
        } catch { lumaMessage = "other" }
        check(rectMessage.contains("picture rect") && rectMessage.contains("does not fit")
                && lumaMessage.contains("decoded luma") && rectMessage != lumaMessage,
              "S9 a bad rect and a bad luma buffer read differently")
        // S10 a good rect still measures
        var measured = false
        if let m = try? PhotonSourceMeasurementReference.measure(
            luma: luma, width: 100, height: 100, rect: rect(4, 4, 16, 16),
            binding: PhotonSourceBinding(session: 1, generation: 1, frameIndex: 1),
            domain: .decodedSDRSignal) {
            measured = m.sigma.count == 8 && m.counts.count == 8 && m.pictureRect == rect(4, 4, 16, 16)
        }
        check(measured, "S10 a good rect still measures")
        // S11 the fault's own text names what it is about
        check(PhotonRectFault.negativeOrigin(x: -1, y: -2).description.contains("origin")
                && PhotonRectFault.exceedsFrame(width: 1, height: 2, frameWidth: 3, frameHeight: 4)
                    .description.contains("does not fit"),
              "S11 the fault's text names its subject")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { RectRunner.main() } }
