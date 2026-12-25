# W-gdb-045 195b-N10 crop detection: consuming pin
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-045

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
crop detection (195b-N10) must match the pinned TapCropDetector semantics; a lab detector with invented thresholds crops real content or misses bars.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0280/N10; the lab module implements against the pinned interface below.

## expected behaviour
a crop detector over the pinned LumaPlane/BorderScanConfig surface: LumaPlane { bytes, width, height, strideBytes } (failable init), BorderScanConfig defaults barMaxLuma 16, barMaxPeak 48, minBarPx 2, maxBarFraction 0.45, minRemainFraction 0.20, sampleStride 8 with the pinned isValid rule; mean/peak row-column scan semantics per the pinned scan(); thresholds are the pinned defaults unless the caller overrides through BorderScanConfig, never hardcoded in the module. barMaxLuma is INCLUSIVE (a row/column with mean luma <= 16 counts as a bar), so content fixtures must sit strictly above 16 - the tight boundary witness is content at luma 17.

## exact call site and interface
TapCropDetector.swift (pinned excerpt): the module consumes LumaPlane and respects BorderScanConfig; CropStage applies the result downstream (sha256 f42207d0, unchanged); delivery as detector code + kits/n10-crop-pin/ fixtures.

## behaviour that must not change
the pinned defaults and isValid rule stay; a config failing isValid is refused typed; no geometry invention beyond detected bars.

## acceptance test (from the product repo)
python3 kits/n10-crop-pin/check.py kits/n10-crop-pin/fixtures.json exits 0; the three golden planes match their crop/no-crop outcomes; a one-luma-value mutation flips the expected row and fails the negative control.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/TapCropDetector.swift (sha256 648d03d4, lines 14-55 of 235)
```swift id=source1
[product source removed 2026-12-25: 41 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"plane": "uniform black bars top/bottom 40px on 360px height, content luma 32", "expect": "bars detected per BorderScanConfig defaults (barMaxLuma 16, barMaxPeak 48); content mean 32 > 16 keeps it out of the bar class unambiguously"}, {"plane": "full plane at uniform content luma 17", "expect": "no crop: 17 is one above the INCLUSIVE barMaxLuma 16, so the whole plane is content, never a bar"}, {"plane": "bars covering 50% height", "expect": "no crop: maxBarFraction 0.45 refusal"}]
```

```python id=kit1
[product source removed 2026-12-25: 112 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"name": "bars40", "width": 320, "height": 360, "fill": 32,
  "bars": {"top": 40, "bottom": 40}, "bar_luma": 0,
  "expect": {"top": 40, "bottom": 40, "left": 0, "right": 0}},
 {"name": "content17", "width": 320, "height": 360, "fill": 17,
  "bars": {}, "expect": null},
 {"name": "overfraction", "width": 320, "height": 360, "fill": 32,
  "bars": {"top": 100, "bottom": 100}, "bar_luma": 0, "expect": null}
]

```

```text id=actual_run_log
PASS bars40 -> (40, 40, 0, 0)
PASS content17 -> no-crop
PASS overfraction -> no-crop
PASS negative control: luma-17 mutation flips the expected row (got no-crop)
n10-crop-pin: 3/3 planes PASS
```
