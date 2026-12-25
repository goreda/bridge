# W-gdb-026 tone-map scalar golden vectors
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-026

```packet-json
[product source removed 2026-12-25: 91 lines of product code; BLOCK 2536(a)]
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

```text id=rf1
[product source removed 2026-12-25: 56 lines of product code; BLOCK 2536(a)]
```

```text id=rf2
[product source removed 2026-12-25: 46 lines of product code; BLOCK 2536(a)]
```

```text id=rf3
{
 "comment": "tone-map scalar golden vectors; formulas per group; gamut compression constant is PROPOSED, not a published standard; dE-ITP per BT.2124",
 "groups": [
  {
   "formula": "L = 100 * V^2.4",
   "group": "bt1886-eotf",
   "precision": "float32",
   "tol_rel": 0.0001,
   "vectors": [
    {
     "in": 0.0,
     "out": 0.0
    },
    {
     "in": 1e-06,
     "out": 3.981071657228885e-13
    },
    {
     "in": 0.18,
     "out": 1.6317514181137085
    },
    {
     "in": 0.5,
     "out": 18.946456909179688
    },
    {
     "in": 1.0,
     "out": 100.0
    }
   ]
  },
  {
   "formula": "V = (L/100)^(1/2.4)",
   "group": "bt1886-inverse",
   "precision": "float32",
   "tol_rel": 0.0001,
   "vectors": [
    {
     "in": 0.0,
     "out": 0.0
    },
    {
     "in": 3.981071657228885e-13,
     "out": 9.999999974752427e-07
    },
    {
     "in": 1.6317514181137085,
     "out": 0.17999999225139618
    },
    {
     "in": 100.0,
     "out": 1.0
    }
   ]
  },
  {
   "dE_ITP_max": 1.0,
   "formula": "dE_ITP(BT.2124) of V vs inverse(EOTF(V)) in neutral PQ",
   "group": "bt1886-roundtrip-de-itp",
   "vectors": [
    {
     "dE_ITP": 6.948261410677503e-13,
     "in": 1e-06,
     "out": 9.999999974752427e-07
    },
    {
     "dE_ITP": 3.910183750122087e-06,
     "in": 0.18,
     "out": 0.18000000715255737
    },
    {
     "dE_ITP": 0.0,
     "in": 1.0,
     "out": 1.0
    }
   ]
  },
  {
   "formula": "PROPOSED xy' = D65 + 0.85*(xy - D65)",
   "group": "gamut-compress-bt2020-to-bt709",
   "precision": "float32",
   "tol_rel": 0.0001,
   "vectors": [
    {
     "in": [
      0.708,
      0.292
     ],
     "out": [
      0.648705005645752,
      0.2975499927997589
     ]
    },
    {
     "in": [
      0.17,
      0.797
     ],
     "out": [
      0.19140499830245972,
      0.7268000245094299
     ]
    },
    {
     "in": [
      0.131,
      0.046
     ],
     "out": [
      0.15825499594211578,
      0.08844999969005585
     ]
    },
    {
     "in": [
      0.4,
      0.4
     ],
     "out": [
      0.3869050145149231,
      0.3893499970436096
     ]
    }
   ]
  }
 ]
}

```

```text id=actual_run_log
PASS bt1886-eotf (5 vectors within band)
PASS bt1886-inverse (4 vectors within band)
PASS bt1886-roundtrip-de-itp (3 vectors within band)
PASS gamut-compress-bt2020-to-bt709 (4 vectors within band)
tone-map-vectors: all groups within tolerance PASS
```
