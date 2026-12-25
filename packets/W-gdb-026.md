# W-gdb-026 tone-map scalar golden vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-026

```packet-json
[product source removed 2026-12-25: 36 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
the color stage's tone-map behavior has no offline-computed scalar golden vectors, so a math change in a transfer function ships as visibly wrong HDR with no test failing.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/color-stage-tests/main.swift (sha256 76de7b53, whole below) and Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3; color-pass section below).
- real test command: swift run color-stage-tests (12 PASS on Linux).

## expected behaviour
scalar golden vectors for BT.1886 EOTF and inverse plus perceptual gamut compression at stated primaries: published formulas, fixed precision, stated tolerance bands, edge inputs (0, near-0, 1, HDR max); generator script + vector tables. supports W-gdb-011 - vectors only, no shader code.

## exact call site and interface
the stage's color-pass parameter surface (pinned excerpt); vectors assert scalar in/out at that surface.

## pinned ABI decisions (integrator, 2026-11-15; primaries/precision/tolerances now pinned)
- vocabulary at the pin (ColorStage.swift): ToneMapCurve { none, clip, mobius, hable, reinhard }; SourceTRC { bt709, bt2020PQ, hlg, dolbyVision, unknown }; GamutMode { perceptual, relativeColorimetric }; defaultPeak: 100 nits SDR / 1000 nits PQ,HLG,DV
- primaries: BT.709 and BT.2020 xy triples per the public standards; MasteringPrimaries validity = allFiniteInUnitRange (SurfaceContract.swift, same pin)
- precision: vectors computed in Float64, stored at Float32 precision (the uniform lanes are F32); integer/digest fields byte-exact
- tolerances (integrator decision): transfer-function scalars within 1e-4 relative; dE-ITP <= 1.0 where a public oracle formula is cited; a failing vector names its band, never a silently widened pass
- edge inputs: 0, near-0 (1e-6), 1, HDR max at the row's peak (1000 default, 4000 signalled).

## behaviour that must not change
the 12 existing checks stay green; no runtime shader compilation is introduced.

## acceptance test (from the product repo)
vectors reproduce byte-identically from the generator; one perturbed constant fails the affected vector group.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/color-stage-tests/main.swift (sha256 76de7b53, lines 1-68 of 68)
```swift id=source1
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVMetalPresenter/core/StagePass.swift (sha256 9d3a46b3, lines 60-143 of 143)
```swift id=source2
[product source removed 2026-12-25: 79 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
{"group":"bt1886-eotf","precision":"float32","tol_rel":1e-4,"vectors":[{"in":0.0,"out":0.0},{"in":1e-6,"out":"<ref>"},{"in":0.18,"out":"<ref>"},{"in":1.0,"out":"<ref>"}],"dE_ITP_max":1.0}
```
