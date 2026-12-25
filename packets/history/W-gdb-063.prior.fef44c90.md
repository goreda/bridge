# W-gdb-063 aspect-fit letterbox harness (M2-picture/window lane)

New stock from open product work (arch-196z item 3): run-proof of the product's
letterbox aspect-fit math. Executes `AspectFit.fit` and `AspectFit.isLetterbox`
unmodified against fixed vectors, including the v1.4 distortion regression
(640x360 frame in the 640x480 window) named in the source's own doc comment.
Distinct from bridge packet w-0258 (a generic capped contain-fit reference
table): the product rule scales small content up, asserted in G1.

```packet-json
[product source removed 2026-12-25: 91 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_fit
    public static func fit(drawableW: Int, drawableH: Int, frameW: Int, frameH: Int) -> AspectFit {
        precondition(drawableW > 0 && drawableH > 0 && frameW > 0 && frameH > 0)
        let s = min(Double(drawableW) / Double(frameW), Double(drawableH) / Double(frameH))
        let fitW = Double(frameW) * s
        let fitH = Double(frameH) * s
        let x = (Double(drawableW) - fitW) / 2
        let y = (Double(drawableH) - fitH) / 2
        return AspectFit(scaleX: fitW / Double(drawableW),
                         scaleY: fitH / Double(drawableH),
                         pixelRect: PixelRect(x: Int(x.rounded()), y: Int(y.rounded()),
                                              w: Int(fitW.rounded()), h: Int(fitH.rounded())))
    }

```

```swift id=ex_letterbox
    public static func isLetterbox(px: Int, py: Int, fit: AspectFit) -> Bool {
        px < fit.pixelRect.x || py < fit.pixelRect.y ||
        px >= fit.pixelRect.x + fit.pixelRect.w || py >= fit.pixelRect.y + fit.pixelRect.h
    }
```

## run recipe files

```swift id=fx_aspect_fit_tests
[product source removed 2026-12-25: 51 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2306 lines of product code; BLOCK 2536(a)]
```
