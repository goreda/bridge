# 1ns-277 - the observation surface value's own shape: a number is read as a number, never parsed out of a string

Block dia-20261211-2113. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 15 of `BACKLOG-1NS.md`, written back when rank 14 was cut. `ObservationValue` (`ObservationSurface.swift:12`, sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`) has **exactly six** cases - `none`, `double`, `int`, `bool`, `string`, `stringDict` - and every reader this lane has written so far has re-derived that shape by hand. Two failures follow from re-deriving it: a reader can name a case the enum does not have, and a reader can turn a `.string` into a number because the string happens to parse. Both hide a producer bug behind a plausible value.

## The rule this card pins

**A numeric property is read as a number, and a value of the wrong shape is a named refusal, never a coercion.** `.double` and `.int` are both numbers; `.int` is accepted only when a `Double` holds it exactly. `.string` is refused even when it would parse - the product carries a number in that slot, so a string there is a producer bug worth naming. `.none` is **unavailable**, not zero: a property with no value right now is not a property whose value is `0`.

And the shape vocabulary is **closed**: `ObservationValueKind` has exactly the enum's six cases, and the mapping is a `switch` with **no `default`**, so a seventh case added to `ObservationValue` breaks this file at compile time instead of becoming a silently unreadable value.

## Required surface

`files/SurfaceValueReading.swift`, carried whole, sha256 `fa919111bedba85b74a444071ad9203991fa500b8e92aa7aeb0dd2ac94fb7b8f`, placed at `Sources/GorAVPlaybackCore/SurfaceValueReading.swift`:

1. `public enum ObservationValueKind: String, CaseIterable, Sendable` - exactly `none`, `double`, `int`, `bool`, `string`, `stringDict`, in that order.
2. `public extension ObservationValue { var kind: ObservationValueKind }` - exhaustive `switch`, no `default`.
3. `public enum ObservationValueRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.unavailable(property:)`, `.wrongKind(property:expected:actual:)`, `.inexactInteger(property:value:)`; the property is part of a refusal's identity, and `description` names the property's raw value and both kinds.
4. `public func readNumber(from store: ObservationStore, property: ObservationProperty) -> Result<Double, ObservationValueRefusal>` - as the rule above; a `store.read` result of `.none` is `.unavailable`.

`files/ObservationSurface.swift` (`0c7a3bec`) is reference only and is not edited.

## Tests

`files/SURFACE-tests.swift`, **eleven** top-level `check(...)` statements, no loop: a double reads; an int reads; a numeric-looking string is refused rather than parsed; an absent property is unavailable rather than zero; a bool is the wrong kind; a dictionary is the wrong kind; `2^53 + 1` is refused as inexact; `2^53` itself is accepted exactly; the kind table equals `ObservationValueKind.allCases` and counts six; a refusal's description names the property and both kinds; refusals for two different properties are not equal. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form (rule 47):** the file ends with `@main struct Main { static func main() { SurfaceRunner.main() } }` and has no top-level expression, because the recipe compiles it with `-parse-as-library`. Version 316 shipped it as a bare top-level `SurfaceRunner.main()` call, which is the one error the run hit: `expressions are not allowed at the top level`. Check: `files/RECIPE-CONFORMANCE.txt`.

**Signature check (rule 46):** `files/SIGNATURE-CHECK.txt`, produced by `tools/check-signature-labels.py` over the whole `files/` directory - 8 `readNumber` call sites and 7 `publish` call sites, `SIGNATURE_LABELS_MATCH`. That file carries **exactly one verdict line**; the deliberate failure example lives beside it in `files/SIGNATURE-CHECK-EXAMPLE.txt` so a grep for the verdict cannot find two answers. Two calling-convention facts pinned there: `readNumber`'s first label is `from` (Swift's two-word form, `from store:`), and `ObservationStore.publish` takes both arguments unlabelled.

## Base

`1351be55` with `SurfaceValueReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readNumber`, `ObservationValueKind` and `ObservationValueRefusal` as `cannot find ... in scope`. **`ObservationValue`, `ObservationProperty`, `ObservationStore`, `publish` and `read` exist at the base and must not appear as missing.**

## Run

The standing recipe (rule 42), confirmed by execution on 1ns-274 and 1ns-276:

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
       SURFACE-tests.swift -o .build/277-tests
LD_LIBRARY_PATH=.build ./.build/277-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for the surface value's own shape. The implementation is carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
