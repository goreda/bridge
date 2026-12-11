# in2-194 - CONF-global-target-colorspace-hint: with the hint off, the surface must not claim a negotiated HDR intent

Block dia-20261211-1513. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 4 of `BACKLOG-IN2TINCT.md`. With `target-colorspace-hint=no` in the profile, the presenter must not claim it negotiated an HDR surface - and today nothing decides that: 0 hits for `surfaceIntent`, `SurfaceIntentDecision` and `SurfaceIntentReason`.

**Why the decision lives in `GorAVPlaybackCore` and not beside the presenter's enums:** the presenter's `HDRNegotiatedIntent` and `PresenterHDRFallbackReason` (`HDRSurfaceState.swift:22-25` and `:80-95`) sit in `GorAVMetalPresenter`, which does not build on Linux. The decision itself is pure arithmetic over three booleans, so it belongs where it can be tested: core. **This card therefore mirrors the two vocabularies in core** - three intents, and the two reasons this decision can produce - and states the mirror relationship in the file's header. **`HDRSurfaceState.swift` is reference only and is not edited**; the presenter keeps its own enums and nothing here imports the Metal module.

## The rule this card pins

**Three inputs, one intent, and a reason whenever the answer is a tone-map.** The one thing it forbids absolutely: **with the hint off, no combination of inputs may return `nativeHDR`.** A surface that claims a negotiated HDR intent while the profile says the hint is off is claiming a capability the owner turned off.

## Required surface

New file `Sources/GorAVPlaybackCore/SurfaceIntent.swift`:

1. `public enum SurfaceIntent: String, Equatable, Sendable, CaseIterable` with exactly three cases: `nativeSDR`, `nativeHDR`, `tonemappedHDRtoSDR` - a documented mirror of the presenter's `HDRNegotiatedIntent`.
2. `public enum SurfaceIntentReason: String, Equatable, Sendable` with exactly two cases: `hintDisabled` and `noExtendedDynamicRangeHeadroom` - a documented mirror of the two `PresenterHDRFallbackReason` cases this decision can produce.
3. `public struct SurfaceIntentDecision: Equatable, Sendable` with exactly two members - `public let intent: SurfaceIntent` and `public let reason: SurfaceIntentReason?` - and a public memberwise initialiser.
4. `public func decideSurfaceIntent(hintEnabled: Bool, decoderIsHDR: Bool, screenSupportsEDR: Bool) -> SurfaceIntentDecision`:
   - **hint off + HDR decoder -> `.tonemappedHDRtoSDR` with reason `.hintDisabled`**, whatever the screen reports
   - hint off + SDR decoder -> `.nativeSDR`, no reason
   - hint on + SDR decoder -> `.nativeSDR`, no reason (there is nothing to extend, and an SDR stream is not a fallback)
   - hint on + HDR decoder + EDR screen -> `.nativeHDR`, no reason
   - hint on + HDR decoder + no EDR -> `.tonemappedHDRtoSDR` with reason `.noExtendedDynamicRangeHeadroom`
   - **every `tonemappedHDRtoSDR` answer carries a reason; every other answer carries none**

## Tests

`files/INTENT-tests.swift`, **ten** top-level `check(...)` statements, no loop. S1-S6 the six named cases; **S7 the hint-off ban asserted directly** - neither screen state may yield `nativeHDR` when the hint is off; **S8 an exhaustive sweep of all eight input combinations**, asserting `nativeHDR` occurs exactly once and only for (hint on, HDR, EDR); **S9 every tonemapped answer in that sweep names a reason**; S10 the decision is pure. Run must print `ALL_CHECKS_PASS n=10`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `decideSurfaceIntent`, `SurfaceIntentDecision`, `SurfaceIntent` and `SurfaceIntentReason` on the checks that name them, and **nothing that exists at the base** - the presenter's `HDRNegotiatedIntent` must not appear missing, because this card does not touch it.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       INTENT-tests.swift -o .build/194-tests
LD_LIBRARY_PATH=.build ./.build/194-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=10`, and a LEDGER line for `CONF-global-target-colorspace-hint`. The presenter-side call site is NOT_RUN on macOS and is marked so; nothing in `GorAVMetalPresenter` is edited.
