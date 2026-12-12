import Foundation
import GorAVPlaybackCore

// in2-200 (PROP-video-params-aspect, PROP-keepaspect, PROP-keepaspect-window).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum AspectRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let hd = try! parseAspect("16:9").get()

        // S1 an absent ratio is named, not read as 1:1.
        check(parseAspect(nil) == .failure(.empty(field: "video-params/aspect")), "S1.absent")

        // S2 the reported form parses.
        check(parseAspect("16:9") == .success(AspectRatio(numerator: 16, denominator: 9)), "S2.colon")

        // S3 the decimal form parses and keeps its value.
        if case .success(let a) = parseAspect("1.7778") {
            check(abs(a.value - 1.7778) < 1e-9, "S3.decimal")
        } else { check(false, "S3.decimal") }

        // S4 a zero denominator is named, not divided.
        check(parseAspect("16:0") == .failure(.zeroDenominator(reported: "16:0")), "S4.zeroDenominator")

        // S5 a non-ratio is named with what arrived.
        check(parseAspect("wide") == .failure(.notARatio(field: "video-params/aspect", reported: "wide")), "S5.notARatio")

        // S6 a degenerate box is refused before any arithmetic.
        check(planAspect(aspect: hd, keepAspect: true, keepAspectWindow: false, boxWidth: 0, boxHeight: 500)
                == .failure(.degenerateWindow), "S6.degenerateWindow")

        // S7 keepaspect=no fills the box and ignores the ratio.
        check(planAspect(aspect: hd, keepAspect: false, keepAspectWindow: false, boxWidth: 1000, boxHeight: 1000)
                == .success(AspectPlan(contentWidth: 1000, contentHeight: 1000,
                                       windowWidth: 1000, windowHeight: 1000, letterboxed: false)), "S7.noKeepFills")

        // S8 keepaspect=yes, keepaspect-window=no: the content letterboxes inside the window.
        check(planAspect(aspect: hd, keepAspect: true, keepAspectWindow: false, boxWidth: 1000, boxHeight: 1000)
                == .success(AspectPlan(contentWidth: 1000, contentHeight: 562.5,
                                       windowWidth: 1000, windowHeight: 1000, letterboxed: true)), "S8.letterboxed")

        // S9 keepaspect-window=yes: the window follows the content and nothing letterboxes.
        check(planAspect(aspect: hd, keepAspect: true, keepAspectWindow: true, boxWidth: 1000, boxHeight: 1000)
                == .success(AspectPlan(contentWidth: 1000, contentHeight: 562.5,
                                       windowWidth: 1000, windowHeight: 562.5, letterboxed: false)), "S9.windowFollows")

        // S10 an aspect whose fit rounds a dimension to zero is refused, never floored.
        if case .success(let extreme) = parseAspect("1000:1") {
            check(planAspect(aspect: extreme, keepAspect: true, keepAspectWindow: false,
                             boxWidth: 0.0001, boxHeight: 1000) == .failure(.impossibleFit), "S10.impossibleFit")
        } else { check(false, "S10.impossibleFit") }

        // S11 a portrait ratio in a wide box is height-bound and letterboxed.
        if case .success(let portrait) = parseAspect("9:16") {
            let plan = try! planAspect(aspect: portrait, keepAspect: true, keepAspectWindow: false,
                                       boxWidth: 1000, boxHeight: 1000).get()
            check(plan.contentHeight == 1000 && abs(plan.contentWidth - 562.5) < 1e-9 && plan.letterboxed, "S11.portrait")
        } else { check(false, "S11.portrait") }

        // S12 with keepaspect=yes the planned content ratio is the reported ratio, never a guessed one.
        let plan = try! planAspect(aspect: hd, keepAspect: true, keepAspectWindow: false,
                                   boxWidth: 1000, boxHeight: 1000).get()
        check(abs(plan.contentWidth / plan.contentHeight - hd.value) < 1e-9, "S12.ratioPreserved")

        print("ALL_CHECKS_PASS n=\(passed)")
        exit(failed == 0 ? 0 : 1)
    }
}

@main
struct Main {
    static func main() { AspectRunner.main() }
}
