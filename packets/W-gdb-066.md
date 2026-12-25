# W-gdb-066 d9 host-geometry gate harness (M2-picture/window lane)
> rev 2026-11-16-r4: ex_effective_video_rect header range corrected 67-76 -> 67-75 (off-by-one since the original lane mint; excerpt bytes and hash a0fcd615 unchanged) and pin rolled a34e2cd -> 8de6dc2; all excerpts re-verified byte-identical at 8de6dc2.

> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3): the PLAN.md P9
host-geometry asserts as production code
(`GorAVPlaybackCore/HostWindowGeometry.swift`) plus a fixed-vector harness.
The mode machine (windowed/fullscreen/pip, typed refusals, exact restore) and
the keepaspect content placement (via the pinned `effectiveVideoRect`,
identity transform) live in the product, matching the repo convention that
gate predicates never live in tests. The gor-UI driving half of d9 stays
Darwin; this packet proves the asserts it will check.
v2 (2026-11-16): mismatched-PiP-exit mutation rows H13/H14 - a PiP-mode resize does not leak into the restore; mismatched exits refuse typed.
v3 (2026-11-16): wrong-mode-exit mutation rows H15/H16.

```packet-json
[product source removed 2026-12-25: 62 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```text id=ex_gate_text
P9 (d9) | Host-geometry gate: the e1 gor-seam run drives attach / resize / fullscreen / PiP on the real gor UI with host-geometry asserts | gor today chases the mpv window externally; the embed removes that window | decided | architect (189q) | the e1 gor-seam run passes those asserts
```

```swift id=ex_effective_video_rect
// Sources/GorAVPlaybackCore/HostTransform.swift lines 67-75 @ 8de6dc28db51468ded8c8e6e447feb7315dd3893
public func effectiveVideoRect(drawableW: Int, drawableH: Int, frameW: Int, frameH: Int, _ t: HostTransform) -> VideoRect? {
    guard drawableW > 0, drawableH > 0, frameW > 0, frameH > 0 else { return nil }
    let dw = Double(drawableW), dh = Double(drawableH)
    let s = min(dw / Double(frameW), dh / Double(frameH))
    let w = Double(frameW) * s * t.zoom, h = Double(frameH) * s * t.zoom
    let cx = dw / 2 + t.panX * dw
    let cy = dh / 2 - t.panY * dh
    return VideoRect(x: cx - w / 2, y: cy - h / 2, w: w, h: h)
}
```

## run recipe files

```swift id=fx_host_window_geometry
[product source removed 2026-12-25: 84 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_host_geometry_tests
[product source removed 2026-12-25: 68 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```
