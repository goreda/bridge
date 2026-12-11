# 1ns-278 - absence is a fact about the store, not a value: never published is not published-as-`.none`

Block dia-20261211-2124. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 16 of `BACKLOG-1NS.md`, written back when rank 15 was cut. `ObservationStore.read` (`ObservationSurface.swift:103`) returns `values[property] ?? .none`, so a property that was **never published** and a property **published as `.none`** come back identical, and 1ns-277's numeric reading reports both as `unavailable`. A caller that needs "the store never had this" is guessing from a value that means "it has no value".

The distinction exists in exactly one place: the publish. So it is recorded there and nowhere else.

## The rule this card pins

**Absence is recorded at publish time, never inferred from a value.** Publishing `.none` is a publish: the property is `.present(.none)` and never `.absent`. A dedup skip is still a publish for this purpose, because the property has a value either way. And **absence is not a value**: `.absent != .present(.none)`.

## Required surface

`files/TrackedObservationStore.swift`, carried whole, sha256 `d7ecdf878e5da7108d204f49388d7154325d789266b89c4578f221a40618419e`, placed at `Sources/GorAVPlaybackCore/TrackedObservationStore.swift`:

1. `public enum ObservationReadState: Equatable, Sendable` - exactly `.absent` and `.present(ObservationValue)`.
2. `public final class TrackedObservationStore` - holds an `ObservationStore`, and:
   - `public init(store: ObservationStore)`;
   - `@discardableResult public func publish(_ property: ObservationProperty, _ value: ObservationValue) -> Bool` - records the property as published **before** forwarding, and returns the underlying store's own answer (changed or dedup skip);
   - `public func readState(_ property: ObservationProperty) -> ObservationReadState` - `.absent` if never published, else `.present(store.read(property))`;
   - `public func read(_ property: ObservationProperty) -> ObservationValue` - forwards, so `.none` keeps the store's own meaning;
   - `public var publishedPropertyCount: Int` - how many distinct properties were seen published.

`files/ObservationSurface.swift` (`0c7a3bec`) is reference only and is not edited: the store's `values` is `private`, so the distinction cannot be added from outside the type, which is why the wrapper records it.

## Tests

`files/ABSENCE-tests.swift`, **eleven** top-level `check(...)` statements, no loop: never-published is absent; a published value is present with that value; publishing `.none` is present, not absent; `read` of an absent property is still `.none`; the first publish changes and a repeat is a dedup skip; a dedup skip leaves the property present; presence is per property; repeated `.none` stays `.present(.none)` and the second is a skip; `.absent` differs from `.present(.none)`; a re-publish reports the newest value; the wrapper counts distinct published properties. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt` - exactly one `@main`, nothing after the last closing brace, 11 `publish`, 7 `readState` and 1 `read` call sites matching their declarations, no zero-argument construction of a failable-init type: `RECIPE_CONFORMANCE_OK`. `files/RECIPE-CONFORMANCE-NEGATIVES.txt` shows the same check going red on the entry form 316 shipped and on `HostTransform()`.

## Base

`1351be55` with `TrackedObservationStore.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `TrackedObservationStore` and `ObservationReadState` as `cannot find ... in scope`. **`ObservationStore`, `ObservationProperty`, `ObservationValue`, `publish` and `read` exist at the base and must not appear as missing.**

## Run

The standing recipe (rule 42), unchanged and confirmed by execution on 1ns-274 and 1ns-276:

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
       ABSENCE-tests.swift -o .build/278-tests
LD_LIBRARY_PATH=.build ./.build/278-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for store absence. The implementation is carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
