# W-gdb-014 B4 stereo/projection metadata (rewrites W-0283)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-014

```packet-json
[product source removed 2026-12-25: 42 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
stereo/projection track metadata has no normalized parsing boundary: unknown values risk being guessed (wrong eye order shows as depth-inverted 3D), and malformed inputs have no typed path.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, 9860B) - track/container metadata surface; Sources/BridgeVTDecode/Types.swift (sha256 15d90863, 5918B) - decode-side type seam.
- real test command: swift run media-inventory-tests + swift run active-media-inventory-tests (existing Linux PASS per STATUS.md at the pin).

## expected behaviour
metadata parsing with normalized stereo/projection enums, unknown preservation (never an eye-order guess), precedence rules and typed malformed-input outcomes; the target metadata ABI is pinned below (integrator decision).

## exact call site and interface
MediaInventory's track metadata output + BridgeVTDecode Types (pinned files); normalized enums + fixtures + expected tables are the deliverable.

## pinned ABI decisions (integrator, 2026-11-15; metadata ABI now pinned)
normalized enums (integrator decision, bound to the pinned decode seam):
  public enum StereoView: Equatable, Sendable { case mono, left, right, unknown(String) }   // unknown preserves the raw token; never an eye-order guess
  public enum Projection: Equatable, Sendable { case flat, vr180, equirect, unknown(String) }
grounding at the pin: BridgeVTDecode DecodedFrame carries stereoView: String? (e.g. "mono","left","right") and projection: String? (e.g. "flat","vr180","equirect") as raw strings (Types.swift excerpt above); MediaInventory.Track carries codec/language/title/isDefault/isAttachedPicture/durationSeconds. precedence: container side data > track metadata dictionary > absence (absence = nil, never a default); malformed/unknown values land in .unknown(raw), never coerced. fixture classes: known token -> typed case; unknown token -> .unknown(token preserved); conflicting sources -> precedence rule; absent -> nil.

## behaviour that must not change
existing inventory checks stay green; unknown stays unknown (typed), never coerced.

## acceptance test (from the product repo)
fixtures replay green against the pinned surface; a guessed eye order (negative control) fails; existing suites stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 1-58 of 210)
```swift id=source1
[product source removed 2026-12-25: 50 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 60-80 of 210)
```swift id=source1_1
[product source removed 2026-12-25: 21 lines of product code; BLOCK 2536(a)]
```

### Sources/BridgeVTDecode/Types.swift (sha256 15d90863, lines 1-40 of 128)
```swift id=source2
[product source removed 2026-12-25: 39 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"container":{"stereo":"left"},"track":{},"expect":{"stereoView":"left","projection":null}},
 {"container":{"stereo":"row-interleaved-rl"},"expect":{"stereoView":{"fallbackRawPreserved":"row-interleaved-rl"}}},
 {"container":{"projection":"equirect"},"track":{"projection":"flat"},"expect":{"projection":"equirect"},"rule":"container side data wins"}]
```
