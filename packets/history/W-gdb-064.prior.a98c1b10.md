# W-gdb-064 lab-crop harness (M2-picture/window lane)

New stock from open product work (arch-196z item 3): run-proof of the lab crop
engine (G0736 / 195b-N10). Executes `LabCropEngine.luma`, `LabCropEngine.detect`
and `LabCropStabilizer.process` unmodified on synthetic frames: BT.709 luma per
pixfmt and range, blank/noise/sub-minimum detection edges, align-outward
rounding, grow-at-once / persistent-shrink stabilization, blank-frame history
preservation, geometry-change reset. crop-tests covers CropStage/CropController;
this packet is the first execution coverage of LabCropEngine itself.

```packet-json
[product source removed 2026-12-25: 91 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_luma
[product source removed 2026-12-25: 27 lines of product code; BLOCK 2536(a)]
```

```swift id=ex_detect
    public static func detect(_ f: LabCropFrame, params pp: LabCropParams = LabCropParams())
        -> (rect: LabCropRect, valid: Bool)? {
        guard pp.isValid else { return nil }
        let W = f.width, H = f.height, s = pp.sampleStep, T = pp.blackThreshold
        var top = -1, bot = -1, left = W, right = -1
        var col = [Int](repeating: 0, count: W)
        var nrows = 0
        var y = 0
```

## run recipe files

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2242 lines of product code; BLOCK 2536(a)]
```
