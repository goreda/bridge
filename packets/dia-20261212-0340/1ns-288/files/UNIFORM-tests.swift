import Foundation
import GorAVPlaybackCore

// 1ns-288 (a refused uniform payload says which fields are wrong).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum UniformRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    /// A payload the ABI accepts, so each check can spoil exactly one field.
    static func good() -> FrameUniforms {
        var u = FrameUniforms()
        u.frameWidth = 1920; u.frameHeight = 1080
        u.fitModeID = 1; u.reserved0 = 0
        u.cropX = 0; u.cropY = 0; u.cropW = 1; u.cropH = 1
        u.panX = 0; u.panY = 0; u.log2Zoom = 0
        u.flags = 0; u.toneCurveID = 0
        u.srcPeakNits = 100; u.dstPeakNits = 100; u.saturation = 1
        return u
    }

    static func main() {
        // S1 a good payload has nothing to report, and valid() agrees
        check(FrameUniformABI.invalidFields(good()).isEmpty && FrameUniformABI.valid(good()),
              "S1 a good payload reports nothing")
        // S2 a zero frame width is named
        var u2 = good(); u2.frameWidth = 0
        check(FrameUniformABI.invalidFields(u2) == [.frameWidth], "S2 a zero frame width is named")
        // S3 a negative frame height is named
        var u3 = good(); u3.frameHeight = -1
        check(FrameUniformABI.invalidFields(u3) == [.frameHeight], "S3 a negative frame height is named")
        // S4 an unknown fit token is named
        var u4 = good(); u4.fitModeID = 9
        check(FrameUniformABI.invalidFields(u4) == [.fitModeID], "S4 an unknown fit token is named")
        // S5 a non-zero reserved word is named
        var u5 = good(); u5.reserved0 = 1
        check(FrameUniformABI.invalidFields(u5) == [.reserved0], "S5 a reserved word is named")
        // S6 an unknown flag bit is named
        var u6 = good(); u6.flags = 4
        check(FrameUniformABI.invalidFields(u6) == [.flags], "S6 an unknown flag bit is named")
        // S7 an out-of-table curve id is named
        var u7 = good(); u7.toneCurveID = 5
        check(FrameUniformABI.invalidFields(u7) == [.toneCurveID], "S7 an out-of-table curve id is named")
        // S8 saturation outside the band is named
        var u8 = good(); u8.saturation = 3
        check(FrameUniformABI.invalidFields(u8) == [.saturation], "S8 saturation outside the band is named")
        // S9 a crop that runs past the source edge is named by its extent
        var u9 = good(); u9.cropX = 0.6; u9.cropW = 0.5
        check(FrameUniformABI.invalidFields(u9) == [.cropExtentX], "S9 a crop past the edge is named")
        // S10 a host transform outside its own limits is named
        var u10 = good(); u10.panX = 100
        check(FrameUniformABI.invalidFields(u10) == [.hostTransform], "S10 an out-of-range transform is named")
        // S11 a field that fails two rules is still reported once
        var u11 = good(); u11.saturation = .infinity
        check(FrameUniformABI.invalidFields(u11) == [.saturation] && !FrameUniformABI.valid(u11),
              "S11 a field failing twice is reported once")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { UniformRunner.main() } }
