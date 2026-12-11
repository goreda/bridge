# 1ns-274 - product-native pace anchor: the resume anchor as a typed reading, a pair or nothing

Block dia-20261211-1826. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 12 of `BACKLOG-1NS.md`. `MediaWallAnchor` exists at `PlaybackCore.swift:24-29` with `mediaSeconds` and `wallSeconds`, and `currentPaceAnchor` at `:645-648` already returns it or `nil`. Nothing turns it into a reading, and **there is no surface case for it**: `ObservationProperty` has twenty cases and none of them is an anchor, so this is a product-native reading on its own surface, the same shape as 1ns-270's.

## The rule this card pins

**The anchor is a pair or it is nothing.** A media time without the wall time it was bound at is not an anchor, and a wall time without a media time is not one either; half a pair is refused rather than completed with a zero, because a completed zero is an anchor nobody took.

**And the anchor is not the playhead.** It says where a resume binds, not where the position is. Nothing in this reading publishes it as a position or derives one from it.

Two smaller decisions, stated so they are not discovered later: a **non-finite** media or wall time is refused (and a NaN payload is tested with `isNaN`, never by equality - rule 40), a **negative media** time is refused because media time starts at zero, and a **negative wall** time is allowed because a wall clock is a monotonic counter and nothing requires it to start at zero.

## Required surface

`files/PaceAnchorReading.swift`, carried whole, sha256 `bbccecbbe157abe5ec02633ae93b0e748546de19bda66b74478543be5750e023`, placed at `Sources/GorAVPlaybackCore/PaceAnchorReading.swift`:

1. `public struct PaceAnchor: Equatable, Sendable` - `mediaSeconds: Double`, `wallSeconds: Double` - public memberwise initialiser.
2. `public enum PaceAnchorReading: Equatable, Sendable` - exactly `.unavailable`, `.bound(PaceAnchor)`.
3. `public enum PaceAnchorRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.incompletePair(reported: String)`, `.nonFiniteMedia(reported: Double)`, `.nonFiniteWall(reported: Double)`, `.negativeMedia(reported: Double)`.
4. `public func readPaceAnchor(mediaSeconds: Double?, wallSeconds: Double?) -> Result<PaceAnchorReading, PaceAnchorRefusal>` - both absent is `.unavailable`; exactly one absent is `.incompletePair`; a non-finite or negative-media pair is refused in that order; otherwise `.bound`.

`PlaybackCore.swift` (`bf5e709b`, 1413 lines) is reference only and is not edited; the card takes plain `Double?` values, so it uses none of its symbols.

## Tests

`files/ANCHOR-tests.swift`, **eleven** top-level `check(...)` statements, no loop: both absent; media without wall; wall without media; a complete pair; a fractional pair; a non-finite media payload checked with `isNaN`; an infinite wall; a negative media; a negative wall allowed; `.unavailable` is not `.bound`; the refusal naming the missing half. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`1351be55` with `PaceAnchorReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readPaceAnchor` and `PaceAnchorReading`/`PaceAnchor`/`PaceAnchorRefusal` as `cannot find ... in scope`. **`MediaWallAnchor` exists at the base and must not appear as missing** - if it does, the base was built wrong.

## Run

The standing recipe (rule 42), the sequence the ops seat actually ran for 1ns-273: three modules in order, each with the CAtomics module map, and the same `-Xcc` flags on the test compile.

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
       ANCHOR-tests.swift -o .build/274-tests
LD_LIBRARY_PATH=.build ./.build/274-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for the product-native pace anchor. The implementation is carried by this packet: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
