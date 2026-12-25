# W-gdb-067 video-aspect-override harness (M2-picture/window lane)
> rev 2026-11-16-r4: ex_effective_video_rect header range corrected 67-76 -> 67-75 (off-by-one since the original lane mint; excerpt bytes and hash a0fcd615 unchanged) and pin rolled a34e2cd -> 8de6dc2; all excerpts re-verified byte-identical at 8de6dc2.

> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3, gap-map line 47
"video-aspect-override"): additive `GorAVPlaybackCore/AspectOverride.swift`
that derives an override display size at fixed frame height and reuses the
pinned `effectiveVideoRect` for placement, plus a fixed-vector harness
(4:3 fill, 21:9 letterbox, 9:16 pillarbox, own-aspect identity, transform
composition, typed refusals).
v3 (2026-11-16): G0809 fix - the derived width is range-guarded BEFORE the Int conversion, so a finite huge aspect refuses as nil instead of trapping. Mutation rows A5-A8.

```packet-json
[product source removed 2026-12-25: 62 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```text id=ex_gap_line
- picture: video-crop + crop detection, video-aspect-override, zoom/pan/rotate, keep-open, image duration -> R8, N10, R10, G3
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

```swift id=fx_aspect_override
[product source removed 2026-12-25: 26 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_aspect_override_tests
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```
