# 1ns-276 - product-native presented rect: a degenerate geometry input is a named refusal, not `nil`

Block dia-20261211-1901. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 14 of `BACKLOG-1NS.md`. `effectiveVideoRect` at `HostTransform.swift:67-68` guards four inputs - `drawableW`, `drawableH`, `frameW`, `frameH` - and returns `nil` if any of them is non-positive. A caller that gets `nil` therefore cannot tell **which** input was zero, and that is exactly what a caller debugging a black or empty frame needs. `effectiveVideoGeometry` at `:77` propagates the same `nil`.

## The rule this card pins

**A degenerate geometry input is a named refusal, and the refusal lists every bad input in declaration order** - `drawableWidth`, `drawableHeight`, `frameWidth`, `frameHeight` - so two callers comparing refusals agree and a caller reading one knows where to look. `nil` says "no rect" and nothing else; this says why.

The rect itself is **not recomputed here**: a valid geometry delegates to the existing `effectiveVideoRect`, so the reading cannot drift from the function the presenter already uses.

## Required surface

`files/PresentedRectReading.swift`, carried whole, sha256 `06b03207ca026982c6c432d86f2513f1d896d86feedb46fef0e72fccb5033fe4`, placed at `Sources/GorAVPlaybackCore/PresentedRectReading.swift`:

1. `public enum GeometryInput: String, Equatable, Sendable, CaseIterable` - exactly `drawableWidth`, `drawableHeight`, `frameWidth`, `frameHeight`.
2. `public enum PresentedRectRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.degenerate(inputs: [GeometryInput])`, whose `description` names every input.
3. `public func readPresentedRect(drawableW: Int, drawableH: Int, frameW: Int, frameH: Int, _ transform: HostTransform) -> Result<VideoRect, PresentedRectRefusal>` - the transform parameter is **unlabelled, the same shape as the `effectiveVideoRect` it delegates to** - collects every non-positive input in declaration order and refuses with the list; otherwise returns `effectiveVideoRect`'s own result.

`HostTransform.swift` (`7d9e3f3f`) is reference only and is not edited.

## Tests

`files/RECT-tests.swift`, **eleven** top-level `check(...)` statements, no loop: a valid geometry matching the base function; each of the four inputs named when it alone is bad; two bad inputs named in declaration order; three bad inputs keeping that order; a zoomed transform matching the base function; a portrait geometry; the description naming both inputs; a valid call not being a refusal. Run must print `ALL_CHECKS_PASS n=11`.

**Two calling-convention facts pinned at cut, because both cost a compile:** `HostTransform` has a **failable** initialiser plus `static let identity` (so `HostTransform()` does not exist), and `effectiveVideoRect`'s transform parameter is **unlabelled** (`_ t: HostTransform`).

**Correction in this version (315b).** Version 315 declared the new reader's transform parameter **labelled** (`transform:`) while the tests called it **positionally**, so the test compile failed with `missing argument label 'transform:' in call` at all ten call sites - two files in one packet disagreeing with each other. The implementation now declares `_ transform:`, matching both the test and the delegate. The check that should have caught it is `files/SIGNATURE-CHECK.txt`, produced by `tools/check-signature-labels.py` (rule 46): the declaration and every call site printed side by side with the labels compared position by position, 10 `readPresentedRect` call sites and 3 `effectiveVideoRect` call sites, `SIGNATURE_LABELS_MATCH`.

## Base

`1351be55` with `PresentedRectReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readPresentedRect`, `GeometryInput` and `PresentedRectRefusal` as `cannot find ... in scope`. **`HostTransform`, `VideoRect` and `effectiveVideoRect` exist at the base and must not appear as missing.**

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
       RECT-tests.swift -o .build/276-tests
LD_LIBRARY_PATH=.build ./.build/276-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for the product-native presented rect. The implementation is carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
