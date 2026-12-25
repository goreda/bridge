# W-gdb-067 video-aspect-override harness (M2-picture/window lane)

New stock from open product work (arch-196z item 3, gap-map line 47
"video-aspect-override"): additive `GorAVPlaybackCore/AspectOverride.swift`
that derives an override display size at fixed frame height and reuses the
pinned `effectiveVideoRect` for placement, plus a fixed-vector harness
(4:3 fill, 21:9 letterbox, 9:16 pillarbox, own-aspect identity, transform
composition, typed refusals).

```packet-json
[product source removed 2026-12-25: 101 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```text id=ex_gap_line
- picture: video-crop + crop detection, video-aspect-override, zoom/pan/rotate, keep-open, image duration -> R8, N10, R10, G3
```

```swift id=ex_effective_video_rect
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
[product source removed 2026-12-25: 24 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_aspect_override_tests
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2234 lines of product code; BLOCK 2536(a)]
```
