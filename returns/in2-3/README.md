# returns/in2-3 — gorav P11/P12 colour math as pure Float functions (lane in2-3, M2)

One file per family, Foundation only, no new imports:
- `MobiusToneCurve.swift` — mobius tone curve + BT.1886 target EOTF, carried
  line-faithful from the code in use today
  (src/gorav@4dbed5f4/Sources/GorAVPlaybackCore/LabColorCurves.swift).
- `TransferFunctions.swift` — PQ (ST 2084) EOTF/OETF and HLG (BT.2100) OETF
  + inverse, scene-linear domain.
- `GamutMap2020to709.swift` — BT.2020 -> BT.709 perceptual gamut map:
  constant-L*, constant-hue CIELAB chroma compression (ICC perceptual-intent
  shape); in-gamut colors re-encode exactly (XYZ preserved), out-of-gamut
  slide along constant hue to the 709 shell. Matrices built from the
  BT.2020/BT.709 primaries + D65 at init.
- `DeltaEITP.swift` — ICtCp (BT.2100-2 integer matrices per the Dolby ICtCp
  whitepaper, ictcp_dolbywhitepaper_v071.pdf) and delta E ITP (BT.2124,
  720 * sqrt(dI^2 + 0.25 dCt^2 + 0.25 dCp^2)).
- `ColorMathTests.swift` — reference vectors inside the tests (153 checks).
- `main.swift` — Linux harness entry point only (not part of the module).

## Reference vector provenance
`refgen.py` is an INDEPENDENT double-precision implementation of the same
standards, written only to generate the reference literals embedded in the
tests; the Swift module is a separate Float implementation. The ICtCp
integer LMS matrix (1688/2146/262 / 683/2951/462 / 99/309/3688 over 4096)
and ITP matrix were cross-checked against the Dolby whitepaper (fetched
2026-12-06); structural proof: white maps to exactly (1, 0, 0).

## Stated tolerances (all in the test comments)
- PQ encode known values: abs 1e-5. PQ decode/round-trip: rel 1e-4 — the
  inverse's 1/m1 = 6.28 exponent amplifies pow relative error, so 1e-4 is
  the honest Float32 budget (measured worst: 4.4e-5).
- HLG known pairs: abs 1e-5; round trips rel 1e-5 across the knee.
- mobius known values abs 1e-5; BT.1886 coefficients a abs 1e-3 / b abs 1e-5;
  round trips rel 1e-5.
- Gamut: matrix/XYZ abs 1e-5, Lab abs 0.01, mapped RGB abs 1e-4, in-gamut
  XYZ preservation abs 1e-5, hue preservation abs 1e-4 rad.
- ICtCp abs 1e-4 (white exact at 1e-6); delta E ITP known pairs rel 1e-3;
  metric properties (zero, symmetry, monotonicity) exact.

## Done criteria
PQ/HLG round trips PASS; known BT.2020 primaries (XYZ + Lab + mapped)
PASS; delta E ITP of known pairs PASS (white-gray 52.886, red-blue 334.983,
gray18-gray20 8.266, gray-blueish 4.838). Full log: test.log (153/153 PASS,
exit 0), Swift 6.0.3 Linux x86_64, -O.
