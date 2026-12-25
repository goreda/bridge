# W-gdb-042 195b-N7 tone map / color pass: consuming pin
state: candidate
solver lab: 1nstinct
reviewer lab: unclaimed
id: W-gdb-042

```packet-json
[product source removed 2026-12-25: 88 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the tone-map/color pass (195b-N7) needs the pinned color-stage contract: without real parameter domains a lab module ships luminance/transfer/gamut guesses that render wrong colors.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0277/N7; the lab module implements against the pinned interface below.

## expected behaviour
a color-pass module producing a ToneMapPlan-compatible output for the pinned ColorStage types: SourceTRC (isHDR rule pinned), ToneMapCurve (none/clip/mobius/hable/reinhard), GamutMode (perceptual/relativeColorimetric), SourceSignal { trc, sourcePeakNits? }, DisplayTarget { targetTRC, peakNits>0 finite, saturation 0...2, gamut, curveOverride? } with its pinned init guards. Dual-output (C + MSL) generation is allowed; the C reference must replay the golden matrix. Luminance units are nits (DisplayTarget.peakNits; EDR headroom = targetPeak/100 for SDR per the pinned comment); transfer/range follow SourceTRC; curve selection follows the pinned ColorStage.plan policy formula exactly (excerpt source3): sdr-to-sdr -> .none; hdr-to-sdr -> .mobius; sdr-to-hdr -> .none (passthrough, no inverse tone map); hdr-to-hdr -> .mobius iff sourcePeak > targetPeak else .none; an explicit curveOverride wins first. defaultPeak per TRC: bt709/fallback 100, hlg/bt2020PQ/dolbyVision 1000. softwareFallback per the pinned rules; every rule application appends its pinned receipt string.

## exact call site and interface
ColorStage.swift (pinned excerpt): the module's plan must construct DisplayTarget only via its guarded init and name ToneMapCurve/GamutMode by the pinned cases; delivery rides as Sources/GorAVPlaybackCore/ color-pass addition + kits/n7-color-pin/ checker.

## behaviour that must not change
DisplayTarget init guards (finite positive peak, saturation range) and the sdr100 reference target stay as pinned; SourceTRC.isHDR rule untouched.

## acceptance test (from the product repo)
python3 kits/n7-color-pin/check.py kits/n7-color-pin/fixtures.json exits 0; each matrix row matches its golden curve/gamut/guard outcome; one mutated expected row fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVPlaybackCore/ColorStage.swift (sha256 daf6de8a, lines 1-12 of 120)
```swift id=source1
import Foundation

// R9 (arch-195b): unconnected color policy only, not a pixel stage.
// The softwareFallback flag requests a path; it proves no implementation.
// This does not reproduce the shipped DV auto/PQ profile or bt.1886 target.
// Color stage policy. Given a decoded source signal and a
// display target, produce a typed ToneMapPlan: which curve, which peaks,
// saturation, gamut mode, and whether the software fallback path is required.
// Pixel mapping itself is presenter/GPU work; DV RPU parsing already lives in
// GorAVDolbyVision - this stage consumes its verdict, it does not reparse.

public enum SourceTRC: String, Equatable, Sendable {
```
### Sources/GorAVPlaybackCore/ColorStage.swift (sha256 daf6de8a, lines 13-60 of 120)
```swift id=source2
[product source removed 2026-12-25: 43 lines of product code; BLOCK 2536(a)]
```
### Sources/GorAVPlaybackCore/ColorStage.swift (sha256 daf6de8a, lines 60-120 of 120) (policy formula + generator seam: plan() is the golden generator for every fixture row)
```swift id=source3
[product source removed 2026-12-25: 56 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: 1nstinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"source": "bt2020PQ peak 1000", "target": "sdr100", "expect": {"curve": "mobius", "gamut": "perceptual", "receipts_include": ["hdr-to-sdr:mobius-default"], "softwareFallback": "true iff hardwareToneMapper false"}}, {"source": "hlg (peak unsignalled)", "target": "bt2020PQ peak 1000", "expect": {"curve": "none", "receipts_include": ["src-peak-default:hlg:1000", "hdr-to-hdr:peak-fits"]}}, {"target": "DisplayTarget(targetTRC: .bt709, peakNits: 100)", "expect": "init succeeds; equals .sdr100"}, {"target": "peakNits 0 or NaN, saturation 2.5", "expect": "init nil (typed guard), never a clamped target"}]
```

```python id=kit1
[product source removed 2026-12-25: 86 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"name": "pq1000-to-sdr100", "kind": "plan",
  "source": {"trc": "bt2020PQ", "sourcePeakNits": 1000.0},
  "target": {"targetTRC": "bt709", "peakNits": 100.0},
  "expect": {"curve": "mobius", "gamut": "perceptual", "receipts_include": ["hdr-to-sdr:mobius-default"]}},
 {"name": "hlg-unsignalled-to-pq1000", "kind": "plan",
  "source": {"trc": "hlg"},
  "target": {"targetTRC": "bt2020PQ", "peakNits": 1000.0},
  "expect": {"curve": "none", "receipts_include": ["src-peak-default:hlg:1000", "hdr-to-hdr:peak-fits"]}},
 {"name": "sdr100-init", "kind": "target_init_ok",
  "target": {"targetTRC": "bt709", "peakNits": 100.0}},
 {"name": "guard-rows", "kind": "target_init_nil"}
]

```

```text id=actual_run_log
PASS pq1000-to-sdr100 curve=mobius
PASS hlg-unsignalled-to-pq1000 curve=none
PASS sdr100-init init == .sdr100
PASS guard-rows guard rows nil, never clamped
PASS negative control: mutated curve expectation fails (actual mobius)
n7-color-pin: 4/4 rows PASS
```
