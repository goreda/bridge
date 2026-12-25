# W-gdb-063 aspect-fit letterbox harness (M2-picture/window lane)
> rev 2026-11-16-r2: excerpt ranges/hashes rebound to pin 8786bfe3 (Team A log-verify fixes: 040 whole-file 1-137, d59 ex_store 119-155, d64 ex_test_tail 115-134, G0761 hash map added, stale header shas replaced). Supersedes the 2026-11-16 minting only after a fresh gate-flow run_proof binds to these bytes
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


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
// Sources/GorAVMetalPresenter/core/AspectFit.swift lines 28-39 @ a34e2cd96b6825932a196424a17cc62962e910a7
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
// Sources/GorAVMetalPresenter/core/AspectFit.swift lines 42-45 @ a34e2cd96b6825932a196424a17cc62962e910a7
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
