# COMPILE-RISK 1ns-46: returns/1ns-9 compile risks, Swift 6 review. No compile here.
Base: bridge main 3fe8ed50. Inputs: returns/1ns-9/ (CameraWireframeChecks.swift, CameraPipLayoutChecks.swift), tip copies in packets/dia-20261207-1415/1ns-21/ (Wireframe.swift, Pose.swift, PipLayer.swift). Risk names from returns/1ns-15/PORT-REVIEW.md:17-19.

## Named risk 1: the line that loads the type checker
file:line: returns/1ns-9/CameraWireframeChecks.swift:221
Line: `let nose = ["NL", "NR", "NT"], mouth: (String) -> Bool = { $0.hasPrefix("O") || $0.hasPrefix("I") && $0 != "IL" || $0 == "IL" || $0 == "IR" || $0 == "CL" || $0 == "CR" }`
Why it may fail on Swift 6: one statement declares two bindings of unrelated types, the second a single-expression closure holding 7 boolean operators over 6 calls. Since Swift 5.7 hasPrefix carries a second overload (RegexComponent), each of the 3 hasPrefix calls is an overload branch; inside an unparenthesized && / || chain the expression solver's search space multiplies (exponential in overload sets). Failure mode: "unable to type-check this expression in reasonable time" or a very slow compile. Valid Swift, so a risk, not an error (matches 1ns-15:18).
Smallest rewrite (same operands, same result; && already binds tighter than ||, the parens only help the solver):
```
let nose = ["NL", "NR", "NT"]
let mouth: (String) -> Bool = { n in
    n.hasPrefix("O") || (n.hasPrefix("I") && n != "IL") || n == "IL" || n == "IR" || n == "CL" || n == "CR"
}
```

## Named risk 2: the line using SpineT...
file:line: returns/1ns-9/CameraWireframeChecks.swift:151 (test spans :146-151)
Line: `XCTAssertLessThan(SpineTrafficColors.poseGrey.whiteComponent, 0.5, "owner 2026-12-06 21:30: dark grey")`
Why it may fail on Swift 6:
- SpineTrafficColors is never declared in the public clone: grep finds uses only (tip Wireframe.swift:63-69, the check files), no declaration ships in any packet. Without the Spine source file the compile stops at "cannot find 'SpineTrafficColors' in scope". Tip Wireframe.swift:65-68 already carries the same dependency, so the Spine file is a set-level prerequisite; :151 adds the check file's own use.
- whiteComponent is an AppKit NSColor property. Under the card's Linux Swift 6.0.3 Foundation-only rule neither NSColor nor whiteComponent exists: the line cannot compile on Linux at all.
- Run time: NSColor.whiteComponent raises when the colour is not grey-compatible (1ns-15:19); poseGrey's colour space is set in the un-carried Spine file, so compatibility cannot be verified from the packet.
Smallest rewrite (keeps the pin, drops the check file's own SpineTrafficColors use and the raise):
```
let boxGrey = WirePoseRole.box.color.usingColorSpace(.genericGray)
XCTAssertLessThan(boxGrey?.whiteComponent ?? 1, 0.5, "owner 2026-12-06 21:30: dark grey")
```
Goes through WirePoseRole.box.color (tip Wireframe.swift:61-70), the product surface the set already needs; usingColorSpace is Optional, so a non-grey colour fails the assert instead of raising. The Spine file stays a prerequisite for Wireframe.swift itself.

## Further risks, same fields
3. packets/dia-20261207-1415/1ns-21/Wireframe.swift:6 `import AppKit`, PipLayer.swift:1-2 `import AppKit` + `import QuartzCore`. Reason: hard stop under Linux Swift 6.0.3 Foundation-only (no AppKit, no QuartzCore, no NSColor at Wireframe.swift:64). No rewrite keeps behaviour; the set is Darwin-only as shipped. Prerequisite: goreda's Mac compile, which REACH's 1ns-9 row already routes ("integrate after the Mac compile"). NOT_RUN on Linux.
4. returns/1ns-9/CameraWireframeChecks.swift:2 and CameraPipLayoutChecks.swift:2 `@testable import gor`. Reason: needs the gor module built with -enable-testing; @testable is load-bearing because CameraHelperIPC.FaceLandmarks' memberwise init is internal (tip Pose.swift:504-512). Without -enable-testing the compile stops at line 2. No text rewrite; prerequisite is an Xcode test bundle or `swift test --enable-testing`.

## Checked and clear (no risk)
WireSwitches 5-flag arrays in 1ns-9 match tip storeKeys (Wireframe.swift:535 has 5 keys; the 4-element arrays in the 1ns-21 check copy are the stale ones, not 1ns-9's). FaceLandmarks call forms at :75-76 and :91-92 match the tip memberwise init with defaulted labels (Pose.swift:504 onward). CameraPipLayout.frame(area:corner:aspect:) matches tip PipLayer.swift:41 (topInset defaulted) and margin is :7. CameraPipLayoutChecks.swift names CameraPipFormat/CameraPipServer/ThreeDDiskLine in comments only. meshEdgeNames and meshRoles resolve in tip Wireframe.swift; fixtureFace is defined in the check file itself (:169). Line 92 already carries the 1ns-15 repair. The 1ns-15 stale comment (old line 234) is wording, not compile.

NOT_RUN: no Swift toolchain on this machine and the card forbids compiling; every claim above is text- and symbol-level, with the prerequisite stated per entry.
