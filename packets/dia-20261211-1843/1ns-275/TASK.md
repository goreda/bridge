# 1ns-275 - PROP-width and PROP-height: the presented frame size as one typed reading

Block dia-20261211-1843. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Ranks 8 and 9 of the ten `ObservationProperty` rows, merged into one card because they are **one seam**: `EffectiveVideoGeometry` at `HostTransform.swift:56-60` holds `frameWidth` and `frameHeight` side by side (the presented frame size, in the same struct as the drawable size and the on-screen rect), and the surface cases are `ObservationSurface.swift:33-34`. Grep over the closure: no reading type and no function joins the geometry to either case.

## The rule this card pins

**The presented size is not the coded size.** Before the first presented frame there is no presented size, and substituting the coded size would report a frame the presenter never drew. So the absent case is `.unavailable`, and the reading takes exactly the geometry's `frameWidth`/`frameHeight` - never the drawable size beside them, which is the window's size and not the video's.

**And the two members are one reading.** A width without its height is not a size, so half a geometry is refused rather than half-published; a non-positive member is refused too, because a zero-sized frame is a frame nobody drew.

## Required surface

`files/PresentedSizeReading.swift`, carried whole, sha256 `2452e736d6e5a10e501e25002cf72fbeae8d1698ebf3899ad43ce6d0a6494233`, placed at `Sources/GorAVPlaybackCore/PresentedSizeReading.swift`:

1. `public struct PresentedSize: Equatable, Sendable` - `width: Int`, `height: Int` - public memberwise initialiser.
2. `public enum PresentedSizeReading: Equatable, Sendable` - exactly `.unavailable`, `.size(PresentedSize)`.
3. `public enum PresentedSizeRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.nonPositiveWidth(reported: Int)`, `.nonPositiveHeight(reported: Int)`, `.halfSize(reported: String)`.
4. `public func readPresentedSize(frameWidth: Int?, frameHeight: Int?) -> Result<PresentedSizeReading, PresentedSizeRefusal>` - both absent is `.unavailable`; exactly one absent is `.halfSize`; a non-positive member is refused; otherwise `.size`.

`HostTransform.swift` (`7d9e3f3f`) and `ObservationSurface.swift` (`0c7a3bec`, 20 cases) are reference only and are not edited.

## Tests

`files/SIZE-tests.swift`, **eleven** top-level `check(...)` statements, no loop: absent; a real size; a portrait size; width without height; height without width; a zero width; a negative height; the reading taking the geometry's own presented fields; **the presented size is not the drawable size**; `.unavailable` is not a size; the refusal naming the field. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`1351be55` with `PresentedSizeReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readPresentedSize` and `PresentedSizeReading`/`PresentedSize`/`PresentedSizeRefusal` as `cannot find ... in scope`. **`EffectiveVideoGeometry` and `HostTransform` exist at the base and must not appear as missing** - if either does, the base was built wrong.

## Run

The standing recipe (rule 42), confirmed by execution on 1ns-274:

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so \
       $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so \
       -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so \
       -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit $XCC Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC \
       SIZE-tests.swift -o .build/275-tests
LD_LIBRARY_PATH=.build ./.build/275-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line naming both rows, `PROP-width` and `PROP-height`. The implementation is carried by this packet: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
