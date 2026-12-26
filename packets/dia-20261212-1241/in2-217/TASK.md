# in2-217 - OBS-F03/F04: the display size is the coded size times the pixel aspect, and an unknown aspect is an absence

Block dia-20261212-1241. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: backlog row **rank 13** of the 2026-12-11 15:33 refill in `BACKLOG-IN2TINCT.md`, rows `OBS-F03` and `OBS-F04`, held there because the export did not carry `MediaInventory.swift`. It is cuttable now: the file is readable at the pin. Full run requested by architect block dia-20261207-1415; no pilot hold.

## Base, by reference (no whole-file copies in this packet)

| path | lines | git blob | measured |
|---|---|---|---|
| `Sources/GorAVFFmpegAdapter/MediaInventory.swift` | 245 | `[product blob]` | 12,090 B at `7e9446b5` |
| `Sources/GorAVPlaybackCore/HostTransform.swift` | 80 | `[product blob]` | 4,427 B at `7e9446b5` |

## Why this row, measured

`MediaInventory.swift:230-233` carries the coded size and a **nullable** aspect:

```
public let uncroppedWidth: Int
public let uncroppedHeight: Int
public let pixelAspect: Double?
public let pixelAspectOrigin: PixelAspectOrigin?      // .selectedStream / .openedDecoder (:225)
```

`HostTransform.swift:57` documents `EffectiveVideoGeometry.frameWidth` as **"presented frame pixels (display size as rendered)"**, and `:77-79` fills it from whatever `frameW` the caller passed. **Nothing scales by the pixel aspect:** a code search for `displaySize` across the shipped tree returns **0 hits**, and `pixelAspect` appears in three files (the inventory, the decoder, one test) with no consumer that turns it into a size.

**What a user sees wrong:** an anamorphic source (720x576 with an aspect of 2, or any non-square PAR) is reported, fitted and framed at its **coded** width. The frame is squeezed horizontally on screen while the geometry's own doc comment claims the opposite. And when the aspect is unknown, the nearest number - the coded size - is what a caller reaches for, which is a substitution, not an answer.

## The rule this card pins

**Display size is computed once, and an unknown aspect is an absence.** `displaySize(codedWidth:codedHeight:pixelAspect:)` returns the display width (coded width scaled by the aspect, rounded to nearest with halves away from zero, never below 1) and the coded height - a pixel aspect scales width only. `nil` aspect is `.aspectUnknown`; a non-finite aspect is `.aspectNotFinite`; a zero or negative aspect is `.aspectNotPositive`; a non-positive coded side is `.noCodedSize`. **No path returns the coded size as a stand-in for an unknown aspect.**

**The consumer is in the same module, and it is additive.** `effectiveVideoGeometry(drawableW:drawableH:codedWidth:codedHeight:pixelAspect:_:)` computes the display size and delegates to the existing builder. The existing builder is untouched, so an aspect of 1 produces the same geometry as today's call (measured, S17).

## Claims, and which of them this card can prove (the split, stated)

1. **The size rule** - aspect 1 is the coded size, anamorphic scales width only, rounding is nearest/halves-away, a display width never rounds to 0, and the audit fields carry the coded size and the aspect used. **Proven on Linux**: `ALL_CHECKS_PASS n=17`, zero `^FAIL`.
2. **An unknown or broken aspect is a refusal, never a substitution** - `nil` is `.aspectUnknown`, NaN and infinity are refused, zero and negative are refused. **Proven on Linux**, same run (S4, S7-S10).
3. **The geometry overload reports the display size and is additive** - anamorphic 720x576 at aspect 2 fits as 1440x576; a `nil` aspect makes the geometry `nil` rather than the coded size; aspect 1 equals the existing builder's output. **Proven on Linux**, same run (S15-S17).

There is **no `NOT_RUN` row on this card**: the consumer lives in the module the desk can build, so all three claims are measured here. The gor-side wiring (a caller that passes the inventory's aspect into the geometry) is **not** part of this card; it is a separate call-site decision because it changes what a presented frame reports.

## Required surface

New files:

1. `Sources/GorAVPlaybackCore/DisplaySize.swift` - `DisplaySize`, `DisplaySizeRefusal` (`.noCodedSize`, `.aspectUnknown`, `.aspectNotFinite`, `.aspectNotPositive`) and `displaySize(codedWidth:codedHeight:pixelAspect:)`.
2. `Sources/GorAVPlaybackCore/DisplaySizeGeometry.swift` - the additive `effectiveVideoGeometry` overload.

## Tests

`files/DISPLAYSIZE-tests.swift`, **seventeen** checks, `ALL_CHECKS_PASS n=17`:
S1 aspect 1 is the coded size, S2 anamorphic 2 doubles width only, S3 aspect 0.5 halves width, S4 a nil aspect is `.aspectUnknown` and not the coded size, S5 a zero coded width is `.noCodedSize`, S6 a negative coded height is `.noCodedSize`, S7 NaN is refused, S8 infinity is refused, S9 a zero aspect is refused, S10 a negative aspect is refused, S11 3 x 1.5 = 4.5 rounds to 5, S12 a display width never rounds to 0, S13 the result carries the coded size and the aspect used, S14 the display size equals the coded size only at aspect 1, S15 the geometry overload fits 720x576 at aspect 2 as 1440x576, S16 a nil aspect makes the geometry nil, S17 aspect 1 equals the existing builder's output.

**Desk check, measured:** `DisplaySize.swift` + `DisplaySizeGeometry.swift` + `HostTransform.swift` on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=17`, zero `^FAIL`.

## Base

`7e9446b5` with both new files absent. **Predicted base red:** every check naming `displaySize`, `DisplaySize`, `DisplaySizeRefusal` or the new `effectiveVideoGeometry` overload fails to compile, and **nothing that exists at the base** - `EffectiveVideoGeometry`, `effectiveVideoRect`, `HostTransform.identity` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -parse-as-library -module-name GorAVPlaybackCore \
       -emit-module-path .build/GorAVPlaybackCore.swiftmodule \
       -o .build/libGorAVPlaybackCore.so \
       Sources/GorAVPlaybackCore/DisplaySize.swift \
       Sources/GorAVPlaybackCore/DisplaySizeGeometry.swift \
       Sources/GorAVPlaybackCore/HostTransform.swift
swiftc -I .build -L .build -lGorAVPlaybackCore DISPLAYSIZE-tests.swift -o .build/217-tests
LD_LIBRARY_PATH=.build ./.build/217-tests
```

## Definition of done

Return both files whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=17`, plus one LEDGER line for `OBS-F03` and `OBS-F04`.
