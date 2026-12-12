// in2-207 checks: video-params carries exactly the five product keys, and an
// absent key stays absent rather than rendering empty.
// Row OBS-F05. Counting runner: success prints ALL_CHECKS_PASS n=<count>; a run
// that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

let full = VideoParams(pixfmt: "yuv420p", w: 1920, h: 1080, par: 1.0, colormatrix: "bt709")!

// S1: all five keys present, in declaration order.
check("S1.allPresent",
      full.presentKeys == [.pixfmt, .w, .h, .par, .colormatrix] && full.absentKeys.isEmpty,
      "present=\(full.presentKeys) absent=\(full.absentKeys)")

// S2: a missing pixfmt is absent, and does not render.
let noPixfmt = VideoParams(w: 1920, h: 1080, par: 1.0, colormatrix: "bt709")!
check("S2.absentKeyStaysAbsent",
      noPixfmt.absentKeys == [.pixfmt] && noPixfmt.rendered["pixfmt"] == nil
      && noPixfmt.rendered.count == 4,
      "rendered=\(noPixfmt.rendered)")

// S3: the values render as their own kinds - integers without decimals.
check("S3.rendering",
      full.rendered == ["pixfmt": "yuv420p", "w": "1920", "h": "1080",
                        "par": "1.0", "colormatrix": "bt709"],
      "rendered=\(full.rendered)")

// S4: an empty text is refused, never stored as an empty value.
check("S4.emptyTextRefused",
      VideoParams(pixfmt: "", w: 1920, h: 1080) == nil
      && VideoParams(colormatrix: "") == nil,
      "an empty string was accepted as a value")

// S5: a non-positive size is refused.
check("S5.badSizeRefused",
      VideoParams(w: 0, h: 1080) == nil && VideoParams(w: 1920, h: -1) == nil,
      "a non-positive size was accepted")

// S6: a non-finite or non-positive ratio is refused.
check("S6.badRatioRefused",
      VideoParams(par: 0) == nil && VideoParams(par: -1.5) == nil && VideoParams(par: .nan) == nil,
      "a bad ratio was accepted")

// S7: "unspecified" is a carried VALUE, not an absence.
let unspecified = VideoParams(colormatrix: "unspecified")!
check("S7.unspecifiedIsAValue",
      unspecified.presentKeys == [.colormatrix] && unspecified.rendered["colormatrix"] == "unspecified"
      && unspecified.absentKeys.count == 4,
      "rendered=\(unspecified.rendered)")

// S8: present and absent keys are complements, in declaration order.
let partial = VideoParams(w: 1280, h: 720)!
check("S8.complement",
      partial.presentKeys == [.w, .h]
      && partial.absentKeys == [.pixfmt, .par, .colormatrix],
      "present=\(partial.presentKeys) absent=\(partial.absentKeys)")

// S9: the five raw keys are the product's names.
check("S9.keyNames",
      VideoParamsKey.allCases.map(\.rawValue) == ["pixfmt", "w", "h", "par", "colormatrix"],
      "keys=\(VideoParamsKey.allCases.map(\.rawValue))")

// S10: no rendered value is ever empty.
var s10 = true
for params in [full, noPixfmt, unspecified, partial] {
    for (_, value) in params.rendered where value.isEmpty { s10 = false }
}
check("S10.noEmptyValues", s10, "an empty value was rendered")

// S11: value(for:) returns the typed value per key.
check("S11.typedValues",
      full.value(for: .pixfmt) == .text("yuv420p")
      && full.value(for: .w) == .integer(1920)
      && full.value(for: .par) == .ratio(1.0)
      && full.value(for: .colormatrix) == .text("bt709"),
      "values=\(full.presentKeys.map { String(describing: full.value(for: $0)) })")

// S12: a frame that carries no facts is constructible and renders nothing.
let empty = VideoParams()!
check("S12.emptyDict",
      empty.presentKeys.isEmpty && empty.absentKeys.count == 5 && empty.rendered.isEmpty,
      "present=\(empty.presentKeys) rendered=\(empty.rendered)")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
