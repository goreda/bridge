# in2-38 WireFrameFill r2: winding parameter and the missing equality case
Base: returns/in2-28 (the other 10 files of that build are unchanged and are used from there byte for byte: FaceHold, FaceHoldMachine, HandDepthStyle, MeshTriangles, TriangleShade, WireCropVariants, WireFrameStepR3Reference, WireGlyphRun, WireStroker; build list below). LAB-BOARD last read 14:30 UTC, tip 13c3804b.
Whole files returned: WireFrameFill.swift, WireFrameStep.swift, main.swift (+ the two diffs and TEST-LOG.txt).
Build: swiftc -o t FaceHold.swift HandDepthStyle.swift WireStroker.swift WireCropVariants.swift WireGlyphRun.swift FaceHoldMachine.swift MeshTriangles.swift TriangleShade.swift WireFrameFill.swift WireFrameStepR3Reference.swift WireFrameStep.swift main.swift && ./t
EXECUTED (Linux swiftc 6.0.3): 35 PASS, 0 FAIL. The 20 earlier PASS lines are identical to the in2-28 log (diffed, same order); 15 new.

## Change
- WireFrameFill.Winding { sorted, reversed }, default .sorted. `compute(positions:z:shade:winding:)` gets the parameter with that default. .reversed hands TriangleShade the vertices in order c, b, a instead of a, b, c. Triangle role lists, table order, mean z and draw order are unchanged by it.
- WireFrameStep.Input gets `fillWinding: WireFrameFill.Winding = .sorted` (read only when fill is set), passed to compute. Nothing else in the step changed (WireFrameStep.diff, 3 hunks).
## Fixtures (new)
Default winding is .sorted and explicit .sorted equals the earlier fill (flat ccw, flat cw, plane z = x). Reversed: flat ccw triangle facing the light goes 1.0 lit to 0 back-facing on all 8; flat cw goes 0 to 1.0; plane z = x goes 0.707107 lit to 0 back-facing; role lists, draw order and mean z unchanged; no z and no mesh points unchanged; the direct compute call matches. Missing equality case: non-empty meshZ with fill nil equals the r3 output on 4 cases (mesh, everything on, no mesh points, reversed winding set) and over 30 frames with carried state (winding alternating), fill output stays nil.
## Judgment calls
1. "Brightness sign flips" is shown as the shade result flipping between lit and back-facing (brightness is clamped to 0...1, so it goes 1.0 to 0, not to -1).
2. I exposed the parameter on WireFrameStep.Input as well as on compute, because the fill is only reached through the step. Remove the Input field if goreda wants it on compute only.
3. Which winding the product needs is not read or decided here; default unchanged.
NOT_RUN: Darwin, swift test, real mesh z and winding, view wiring.
sha256s in SHA256SUMS.
