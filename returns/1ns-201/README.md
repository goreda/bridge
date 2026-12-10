# 1ns-201 return - Wireframe cover follows the tracked crop-fit window

Card: packets/dia-20261210-0100/1ns-201/TASK.md. Base: gor delivery tip ffb1ee73dfd983fa65f8ecc40b40afcceffe41d9; the file text is the Dec-6 desk copy returns/in2-148/Wireframe.swift (sha256 6cd0467c9f37415fcfa5fb56b117984aa19ea7aee35f8f49ebd3751b4ae9a102), NOT the tip. Every line number below is a DESK-COPY line number; nothing was read at the tip.

## Change (Camera/Wireframe.swift, module WireGeometry)

- New `CropWindow` (desk-copy insert after line 270): centre (targetX, targetY) and size (width, height) in picture units, 0...1, y down. The window is what the viewer sees; the wireframe is drawn so the window fills the view.
- New `cover(aspect:in:window:)` (insert with the above): the cover rect of the window instead of the centre-cover rect. The window centre maps to the view centre, the window size maps to the view size. Sizes beyond today's visible fraction clamp to it (a window can only zoom in), non-positive or non-finite sizes and non-finite targets fall back to full-size and centre, targets clamp so the window stays inside the picture. A centred full-size window returns today's rect BIT FOR BIT by an early return, no rescaled arithmetic.
- New `viewPoint(_:aspect:in:window:mirrored:)` (insert after desk-copy line 274): maps a picture point through the same window via the window cover rect. The point the viewer sees at the centre of the screen maps to the centre, not to the crop origin. Mirroring stays where it was: applied when a point is made for the view, never inside a shape.
- `path(_:in:mirrored:...)` both forms (desk-copy lines 276 and 294) gain `window: CropWindow? = nil` and route the cover through it when a window is given. All existing call sites pass nil and behave exactly as today.
- The stale comment at desk-copy lines 258-260 ("Assumes a centre crop; if the crop is tracked ... check after the next test") now points at the window overload.

Untouched per the rules: the five layer switches, the detector calls, the mirror control, fit and the original cover/viewPoint bodies. No new dependency, no AppKit in the new code (CoreGraphics geometry types only, as the file already uses).

## Not wired (goreda's one-argument change)

No call site passes a window yet: the crop-fit target lives in the player, not in this desk copy. Wiring = passing the window (derived from the crop-fit target and crop size) into the two path() calls at desk-copy lines 1001-1009, and into the local dot-radius rect at desk-copy line 992. The desk copy does not name the crop-fit source; the shader's target_x/y semantics are unknown (in2-21 flagged the same gap), so the window is defined as centre-plus-size in picture units and the mapping is goreda's to confirm.

## Host (main.swift)

Pure-geometry, Foundation only, no AppKit. The product file does not build on Linux (AppKit, QuartzCore, CGPath), so the host carries the changed geometry VERBATIM plus the original fit/cover/viewPoint for reference, and pins the three card cases:
1. a centred full-size window reproduces the current rect bit for bit (also where the cover rect is larger than the view, and the degenerate-view guard);
2. a window shifted right and down (+0.25, +0.25 at size 0.5) moves the wireframe by the same fraction of the drawn size (rA (-500,-250,2000,1000) -> rB (-1000,0,2000,1000) on a (0,0,1000,500) view at aspect 2), the window centre maps to the view centre, the crop origin maps to the view top-left;
3. a mirrored shifted window maps (1-targetX, targetY) to the view centre.
Plus the clamps: oversize window, both edge clamps, non-finite target, non-positive size.
All pinned numbers are exact in binary floating point (halves, quarters, small integers), so == is exact. Every expected rect was validated by re-deriving the arithmetic in a second implementation.

Run: `swiftc main.swift -o t && ./t` (Linux, any Swift 6; no module, single file). Prints PASS:/FAIL: per check, ALL_CHECKS_PASS or FAILURES=<n>, exit 0/1.
Run status here: NOT_RUN - no Swift toolchain on this machine; prerequisite: a Linux Swift toolchain (goreda or in2 runs it).

## Files

- Wireframe.swift: the whole changed file (desk copy + the edits above).
- Wireframe201.diff: unified diff against the desk copy; applies cleanly (desk verified locally with patch --dry-run on a fresh copy, EXECUTED).
- desk-copy-Wireframe.swift: the unmodified desk copy the diff was made against (byte-identical to returns/in2-148/Wireframe.swift).
- main.swift: the host.

EXECUTED here: the diff was produced from the two files and verified to apply (patch --dry-run). Every pinned host constant was cross-checked with an independent arithmetic re-derivation.
NOT_RUN here: the host itself (no Swift toolchain), any compile of the changed product file, the tip ffb1ee73 (not on the bridge; the diff is against the Dec-6 desk copy and goreda checks it against the tip).
