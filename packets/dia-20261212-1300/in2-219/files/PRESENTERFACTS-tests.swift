import Foundation
import GorAVPlaybackCore

var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1; print("FAIL \(name) \(detail())") }
}
func facts(_ w: Int, _ h: Int, _ aspect: Double?, origin: String? = "selectedStream") -> PresenterSourceFacts {
    PresenterSourceFacts(codedWidth: w, codedHeight: h, pixelAspect: aspect, pixelAspectOrigin: origin)
}

// S1 the facts carry the inventory's aspect and its origin
let f1 = facts(720, 576, 2.0)
check("S1", f1.pixelAspect == 2.0 && f1.pixelAspectOrigin == "selectedStream" && f1.codedWidth == 720 && f1.codedHeight == 576, "facts \(f1)")

// S2 an absent aspect stays absent in the facts: it is not filled with 1
check("S2", facts(720, 576, nil).pixelAspect == nil, "nil aspect became a value")

// S3 TODAY'S behaviour is unchanged: the presenter still passes the coded size for an anamorphic source
let today = presenterFrameSize(f1)
check("S3", today.width == 720 && today.height == 576, "frame size \(today)")

// S4 and unchanged for a square-pixel source
let square = facts(1920, 1080, 1.0)
check("S4", presenterFrameSize(square) == (1920, 1080), "frame size \(presenterFrameSize(square))")

// S5 the display size a flip would use is the anamorphic width
let display = try? presenterDisplaySize(f1).get()
check("S5", display?.width == 1440 && display?.height == 576, "display \(String(describing: display))")

// S6 an absent aspect makes the display size a refusal, never the coded size
check("S6", presenterDisplaySize(facts(720, 576, nil)) == .failure(.aspectUnknown), "nil aspect display")

// S7 for a square-pixel source the two agree exactly, so the flip is a no-op there
check("S7", display == nil ? false : (try? presenterDisplaySize(square).get())?.width == 1920, "square display")

// S8 the flip would change framing for an anamorphic source
check("S8", presenterFlipWouldChangeFraming(f1) == true, "anamorphic flip")

// S9 the flip would change nothing for a square-pixel source
check("S9", presenterFlipWouldChangeFraming(square) == false, "square flip")

// S10 and nothing when the aspect is unknown: no size, so nothing to change
check("S10", presenterFlipWouldChangeFraming(facts(720, 576, nil)) == false, "unknown aspect flip")

// S11 a broken aspect is a refusal from the display path, and the flip predicate stays false
check("S11", presenterFlipWouldChangeFraming(facts(720, 576, 0)) == false && presenterDisplaySize(facts(720, 576, 0)) == .failure(.aspectNotPositive(0)), "zero aspect")

// S12 the facts are a value: copying them does not share state with the presenter's
var f12 = facts(720, 576, 2.0)
let copy = f12
f12 = facts(1280, 720, nil)
check("S12", copy.pixelAspect == 2.0 && f12.pixelAspect == nil, "value semantics")

// S13 the origin survives the trip, so the presenter can report where the aspect came from
check("S13", facts(720, 576, 2.0, origin: "openedDecoder").pixelAspectOrigin == "openedDecoder", "origin")

// S14 today's size is the coded size for every aspect, which is what makes S3 a guarantee and not a sample
let aspects: [Double?] = [nil, 0.5, 1.0, 2.0, 4.0]
check("S14", aspects.allSatisfy { a in
    let f = facts(640, 360, a)
    let s = presenterFrameSize(f)
    return s.width == 640 && s.height == 360
}, "coded size drifted with the aspect")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
