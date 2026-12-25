# W-gdb-012 N10 crop-detection (rewrites W-0280)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-012

```packet-json
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
auto-crop decisions come from TapCropDetector feeding CropStage; the detector exists but has no synthetic threshold atlas proving its black-bar/noise behavior, so a threshold regression ships as visible crop jitter or wrong crop on letterboxed content.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVPlaybackCore/TapCropDetector.swift (sha256 648d03d4, 11343B) - the detector; Sources/GorAVPlaybackCore/CropStage.swift (sha256 f42207d0, 5541B) - the consuming stage; Sources/crop-tests/main.swift (same pin) - the existing 18-check suite.
- real test command: swift run crop-tests (18 PASS on Linux, Swift 6.1.2).

## expected behaviour
a per-frame detector + temporal stabilization fixture atlas: synthetic hard black bars, noisy near-black at stated sigma, letterbox+pillarbox combined, mid-stream crop animation, single-frame flashes that must NOT move the stabilized crop; expected crop rectangles per pattern with documented threshold parameters; detector output ABI pinned.

## exact call site and interface
TapCropDetector's detection entry and CropStage's crop consumption (pinned files); the atlas generator + expected tables + runner are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; thresholds/stabilization now pinned)
- detector ABI: public static func TapCropDetector.detect(_ p: LumaPlane, config: BorderScanConfig = .init()) -> CropSuggestion? (deterministic; nil on invalid config / dark frame / over-aggressive result)
- BorderScanConfig defaults (the pinned thresholds): barMaxLuma = 16, barMaxPeak = 48, minBarPx = 2, maxBarFraction = 0.45, minRemainFraction = 0.20, sampleStride = 8; config.isValid gate
- consumption/stabilization (CropController, same pin): autoThreshold in [0,1] (typed init? refuses out-of-range); ONE detection pass per frame; suggestion.confidence >= autoThreshold replaces the crop and returns .applied(CropGeometry); weaker = .noSuggestion (untouched); stale session = .refusedStaleSession; resolve failure = .rejected(CropStageError); CropStage.minimumEdgePx = 1
- NO temporal accumulation exists at the pin: a single-frame flash moves the crop only when its single suggestion clears autoThreshold. the atlas asserts exactly this single-pass rule (flash rows place confidence below/above the threshold), never an invented temporal filter.

## behaviour that must not change
the 18 existing crop checks stay green; the consuming player's crop convention (threshold/stabilization) is pinned below by the integrator (single-pass apply at confidence >= autoThreshold).

## acceptance test (from the product repo)
the atlas replays green against the pinned detector; one mutated expected rect fails; existing crop-tests stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/TapCropDetector.swift (sha256 648d03d4, lines 80-120 of 235)
```swift id=source1
[product source removed 2026-12-25: 40 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVPlaybackCore/CropStage.swift (sha256 f42207d0, lines 1-129 of 129)
[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"pattern":"hard-black-bars","plane":{"w":1920,"h":1080,"topBarPx":120,"bottomBarPx":120},"config":"defaults","expect":{"rect":{"x":0,"y":120,"w":1920,"h":840},"confidence":">=autoThreshold"}},
 {"pattern":"near-black-noise","sigma":2.0,"config":"defaults","expect":"noSuggestion"}]
```
