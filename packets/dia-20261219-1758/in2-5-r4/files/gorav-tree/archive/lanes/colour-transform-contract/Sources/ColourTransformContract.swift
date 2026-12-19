// ColourTransformContract.swift - GORAV-COLOUR-TRANSFORM-CONTRACT Swift port.
//
// Pure Swift consumer seam of lanes/colour-transform-contract/CONTRACT.md,
// line-faithful to spec_colour_transform.h (the lane's C11 reference, whose
// PQ/ICtCp/gamut/mobius/BT.1886 constants are verbatim copies of
// kits/n7-color/gen/spec_shared.h @ c1431906). Float mirrors C `float`.
//
// Policy is NOT here: curve selection stays in ColorStage.plan
// (Sources/GorAVPlaybackCore/ColorStage.swift). This module pins numbers only.
// Peak defaults mirror ColorStage.defaultPeak @ c1431906.
//
// M3: HDR and SDR-gamma presentation acceptance is PROVEN-PINNED
// (CONTRACT.md section P.resolved): R1 peak precedence and R2 gamma-adjust
// mapping carry file:line citations from mpv v0.41.0 + libplacebo v7.349.0.
// The XCTest tripwires fail on any silent flip.
