# in2-204 - OBS-F01, OBS-F02: an out-of-band grain scene value is refused by name, not silently skipped

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `PhotonGrainRuntime.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 11 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, the product-native grain row. Measured at the base:

- `Sources/GorAVPlaybackCore/PhotonGrainRuntime.swift`, 14,895 B, 194 lines, blob `[product blob]`, sha256 `37ee77bd9377fe0f...`
- `sceneFeed` `:110-121`; the four channels are written by one loop at `:112`: `for (key,v) in [("GR_FRAME_PEAK",f.smoothPeak), ("GR_SCENE_CONTRAST",f.smoothContrast), ("GR_NOISE_LEVEL",f.smoothNoise), ("GR_MOTION_LEVEL",f.motion)] { if v.isFinite, v>=0, v<=1 { p[key]=v } }`
- the runtime already throws for time (`:100`, `:111`, `PhotonGrainRuntimeError.invalidTime`) and has an error enum at `:3` with three cases

**Consumer, and what a user sees wrong:** these four values drive the grain's response to the picture - peak, contrast, noise floor and motion. A value outside `0...1` is dropped, the previous value stays in `p`, and the next frame renders as if the feed had said nothing: grain stops tracking a cut or a bright frame, and nothing anywhere says which channel was refused or what it carried. The four channels are the only inputs to this runtime that fail silently.

## The rule this card pins

**The same rule, reported instead of swallowed.** The verdict applies the shipped guard exactly - finite, `>= 0`, `<= 1` - to the same four values in the same order (frame peak, scene contrast, noise level, motion level) and splits the answer into what would be written and what was refused, each refusal carrying the shipped key and the value as it arrived. **Nothing is clamped, nothing is changed:** an accepted value passes through untouched, and a value one ulp outside the band is refused, so the report cannot drift into a tolerance the runtime does not have.

`PhotonGrainRuntime.swift` is carried as the reference and is **not edited**.

## Required surface

New file `Sources/GorAVPlaybackCore/GrainSceneFeedVerdict.swift`:

1. `public enum GrainSceneChannel: String, Equatable, Sendable, CaseIterable` whose raw values are the four shipped keys.
2. `public struct GrainChannelValue: Equatable, Sendable` with `channel` and `value`.
3. `public enum GrainChannelRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case `.outOfBand(channel:value:)`; `description` names the shipped key and the value.
4. `public struct GrainSceneFeedVerdict: Equatable, Sendable` with `accepted`, `refused` and `public var allAccepted: Bool`.
5. `public func grainSceneFeedVerdict(framePeak:sceneContrast:noiseLevel:motionLevel:) -> GrainSceneFeedVerdict`.

## Tests

`files/GRAIN-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 four in-band values all accepted in the shipped order, S2 a NaN peak refused by name, S3 a negative contrast, S4 a noise level above 1, S5 an infinite motion value, S6 both band edges accepted on all four channels, S7 a mixed feed refuses exactly the two bad channels in order, S8 the description names the shipped key and the value, S9 the four raw values are the shipped keys, S10 an accepted value is carried through untouched (no clamping), S11 one ulp outside the band is refused (no tolerance), S12 all four refused at once in the shipped order.

**Desk check, measured (rule 64):** `GrainSceneFeedVerdict.swift` alone on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The runtime file is **not** in the desk module (it carries its own dependencies), so this proves the verdict and its rule, not that it compiles beside `PhotonGrainRuntime`; the lab's full-module build is the first place that happens.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `GrainSceneChannel`, `GrainChannelValue`, `GrainChannelRefusal`, `GrainSceneFeedVerdict` or `grainSceneFeedVerdict` fails to compile, and **nothing that exists at the base** - `PhotonGrainRuntime`, `PhotonGrainRuntimeError`, `PhotonSceneFeed` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       GRAIN-tests.swift -o .build/204-tests
LD_LIBRARY_PATH=.build ./.build/204-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call site that reports the verdict instead of dropping the value, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F01` and `OBS-F02` naming both rows.

**No `NOT_RUN (macOS)` line on this card:** the verdict is pure arithmetic on values, measured on Linux.
