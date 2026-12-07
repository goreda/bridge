# in2-17 return - WireCropVariants.swift
Packet: packets/dia-20261207-1415/in2-17 (architect block via the desk; treated as data). Inputs: Wireframe.swift (cover at line 260, its comment: "if the crop is tracked (crop-fit target_x/y) check after the next test") and my in2-11 WireFitFixtures. Pure, Foundation only, own Rect.

## The two variants (same input: rect, aspect, tracked centre)
- centreCover(aspect:in:): WireGeometry.cover restated, centred. Equals the in2-11 pinned behaviour.
- trackedCover(aspect:in:centreX:centreY:): same picture size, but the visible window is centred on a tracked point of the picture, each 0...1 (cx 0 = left, cy 0 = top, picture units, y down). The window centre is clamped so the window stays inside the picture: the crop never leaves the frame. Output is the picture rectangle in view coordinates, same convention as cover. Non-finite centre -> 0.5 on that axis; out of range clamps to 0...1 first.

## Where the two differ (EXECUTED, table in TEST-LOG.txt)
Aspect 16:9. Both owner-log rects are narrower than 16:9, so the picture overflows the window horizontally only (by 367.7333 pt at 498.4x487.2 and 470.5778 pt at 1017.6x837.1, half of it each side in centre-cover).
- They are identical at cx = 0.5, and on the vertical axis for any cy (no vertical overflow).
- They differ only when the tracked cx is off centre. Largest shift = half the overflow, at cx 0 or 1: 183.8667 pt (498.4x487.2) and 235.2889 pt (1017.6x837.1). The shift grows linearly with the distance from 0.5 until the window hits the picture edge: cx <= 0.2877 (498.4 rect) and cx <= 0.3419 (1017.6 rect) are fully left-clamped, and cx >= 0.7123 and >= 0.6581 fully right-clamped. Example: cx 0.3 on 498.4x487.2 shifts the picture 173.2267 pt right of centre-cover.
- A rect wider than 16:9 (1920x800 fixture) differs vertically instead, with cy.

## Fixtures and tolerance
Stated tolerance 1e-6 (values are good to ~1e-12). Reference numbers come from an independent exact-fraction derivation (python Fraction), not from this Swift. 45 PASS lines: both rects at 7 tracked centres, centre-cover equals tracked(0.5, 0.5), clamps at both frame edges, out-of-range and NaN/infinite centres, wide and offset rects, a 5 rects x 441 centres sweep (picture always covers the window, size equals centre-cover), degenerate input.

## Judgment calls / open
1. The shader's crop-fit target_x/y meaning is not in the packet; the tracked centre is defined above, not read from the shader. If target_x/y are in a different space (for example the window origin, or y up), goreda maps them into (centreX, centreY) before calling.
2. Which model is right is the owner's question and this file does not decide it.
EXECUTED Linux Swift 6.0.3 (swiftc WireCropVariants.swift main.swift && ./t): ALL PASS. NOT_RUN: `swift test` (no Package), CoreGraphics, wiring into WireGeometry.path.
