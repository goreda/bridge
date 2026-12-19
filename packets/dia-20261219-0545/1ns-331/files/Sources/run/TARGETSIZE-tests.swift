// 1ns-326 runner: RendererTargetSize's admission must name the cause it refuses.
// Build with the packet (cd files && swift run run). One line per check, one result line,
// exit 1 on any failure. The runner reads no GPU, no drawable and no media file.
import Foundation
import GorAVMetalPresenter

var checks = 0
var failures = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    checks += 1
    if ok { print("\(name) PASS") } else { failures += 1; print("\(name) FAIL \(detail())") }
}

let maxSide = 16384

// S1: the ordinary target is admitted with both dimensions carried.
do {
    let r = RendererTargetSize.admit(width: 640, height: 360, maximumSide: maxSide)
    switch r {
    case .success(let t):
        check("S1.admit", t.width == 640 && t.height == 360, "w=\(t.width) h=\(t.height)")
    case .failure(let e):
        check("S1.admit", false, "refused: \(e)")
    }
}

// S2: a zero width names the width, not the height and not the maximum.
check("S2.zeroWidth",
      RendererTargetSize.admit(width: 0, height: 360, maximumSide: maxSide)
        == .failure(.nonPositive(field: .width, value: 0)),
      "\(RendererTargetSize.admit(width: 0, height: 360, maximumSide: maxSide))")

// S3: a negative height names the height.
check("S3.negativeHeight",
      RendererTargetSize.admit(width: 640, height: -1, maximumSide: maxSide)
        == .failure(.nonPositive(field: .height, value: -1)),
      "\(RendererTargetSize.admit(width: 640, height: -1, maximumSide: maxSide))")

// S4: a non-positive maximum is its own cause, not a dimension refusal.
check("S4.zeroMaximum",
      RendererTargetSize.admit(width: 640, height: 360, maximumSide: 0)
        == .failure(.nonPositive(field: .maximumSide, value: 0)),
      "\(RendererTargetSize.admit(width: 640, height: 360, maximumSide: 0))")

// S5: a width past the maximum carries both the value and the maximum.
check("S5.widthOverMaximum",
      RendererTargetSize.admit(width: 20000, height: 360, maximumSide: maxSide)
        == .failure(.exceedsMaximum(field: .width, value: 20000, maximum: maxSide)),
      "\(RendererTargetSize.admit(width: 20000, height: 360, maximumSide: maxSide))")

// S6: a height past the maximum, same shape.
check("S6.heightOverMaximum",
      RendererTargetSize.admit(width: 640, height: 20000, maximumSide: maxSide)
        == .failure(.exceedsMaximum(field: .height, value: 20000, maximum: maxSide)),
      "\(RendererTargetSize.admit(width: 640, height: 20000, maximumSide: maxSide))")

// S7: a target wrong on both axes answers the same way every run: the width is named first.
check("S7.bothOverNamesWidth",
      RendererTargetSize.admit(width: 20000, height: 30000, maximumSide: maxSide)
        == .failure(.exceedsMaximum(field: .width, value: 20000, maximum: maxSide)),
      "\(RendererTargetSize.admit(width: 20000, height: 30000, maximumSide: maxSide))")

// S8: the boundary is admitted: a side exactly at the maximum is legal.
do {
    var ok = false
    if case .success(let t) = RendererTargetSize.admit(width: maxSide, height: maxSide, maximumSide: maxSide) {
        ok = (t.width == maxSide && t.height == maxSide)
    }
    check("S8.boundaryAdmitted", ok,
          "\(RendererTargetSize.admit(width: maxSide, height: maxSide, maximumSide: maxSide))")
}

// S9: one past the boundary is refused and the maximum is carried in the refusal.
check("S9.boundaryRefused",
      RendererTargetSize.admit(width: maxSide + 1, height: 360, maximumSide: maxSide)
        == .failure(.exceedsMaximum(field: .width, value: maxSide + 1, maximum: maxSide)),
      "\(RendererTargetSize.admit(width: maxSide + 1, height: 360, maximumSide: maxSide))")

// S10: the preserved failable init answers nil for every refusal and a value for every success.
do {
    let refused = [(0, 360, maxSide), (640, 0, maxSide), (640, 360, 0),
                   (20000, 360, maxSide), (640, 20000, maxSide)]
    let allNil = refused.allSatisfy { RendererTargetSize(width: $0.0, height: $0.1, maximumSide: $0.2) == nil }
    let admitted = RendererTargetSize(width: 640, height: 360, maximumSide: maxSide)
    let atBoundary = RendererTargetSize(width: maxSide, height: 360, maximumSide: maxSide)
    check("S10.initPreserved", allNil && admitted != nil && atBoundary != nil,
          "allNil=\(allNil) admitted=\(String(describing: admitted)) boundary=\(String(describing: atBoundary))")
}

// S11: the refusal prints the field and the value, so a log line can carry it.
do {
    let a = "\(RendererTargetSize.Refusal.nonPositive(field: .height, value: -1))"
    let b = "\(RendererTargetSize.Refusal.exceedsMaximum(field: .width, value: 20000, maximum: maxSide))"
    check("S11.description",
          a == "nonPositive(height: -1)" && b == "exceedsMaximum(width: 20000 > 16384)",
          "a=\(a) b=\(b)")
}

print("TARGETSIZE CHECKS n=\(checks) failures=\(failures)")
if failures == 0 {
    print("ALL_CHECKS_PASS n=\(checks)")
    exit(0)
} else {
    print("FAILURES=\(failures) of \(checks)")
    exit(1)
}
