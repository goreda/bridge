# in2-192 - CONF-hdr-fix-gamut-mapping-mode: the configured gamut mode becomes a typed selection, wire ID from the module's own table

Block dia-20261211-1513. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7` (the 119-file export).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 2 of `BACKLOG-IN2TINCT.md`, the sibling of in2-191 and cut the same way. `GamutMode` exists at `ColorStage.swift:21` with exactly two cases (`perceptual`, `relativeColorimetric`); `RenderGraph.gamutID(_:)` exists at `RenderGraph.swift:59` with the stable wire IDs 0 and 1, **and it already has a caller** in the uniform builder at `:155`. What does not exist is the join from the configured string: 0 hits for `gamutMappingMode`, `GamutSelection` and `GamutRefusal`.

## Required surface

New file `Sources/GorAVPlaybackCore/GamutSelection.swift`:

1. `public struct GamutSelection: Equatable, Sendable` with exactly two members - `public let mode: GamutMode` and `public let wireID: UInt32` - and a public memberwise initialiser.
2. `public enum GamutRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.empty`, `.policyDecides(reported: String)`, `.unknownValue(reported: String)`.
3. `public func selectGamutMode(configured: String?) -> Result<GamutSelection, GamutRefusal>`:
   - `nil` and blank -> `.failure(.empty)`: the caller keeps the plan's default (`perceptual`), and this seam never invents a mode
   - trim, then `auto` -> `.failure(.policyDecides(reported: "auto"))`, the product's own policy value and not a typo
   - **two configured spellings are accepted for the second mode**: `relative` (the profile's spelling) and `relativeColorimetric` (the module's raw value); `perceptual` is the first mode's spelling
   - the match is **case-sensitive**
   - anything else -> `.failure(.unknownValue(reported: <as passed>))`
   - a match -> `.success(GamutSelection(mode: m, wireID: RenderGraph.gamutID(m)))` - **the wire ID is read from the module's table, never re-derived**

`RenderGraph.swift`, `ColorStage.swift` and `GamutMap2020to709.swift` are reference only and are not edited.

## Tests

`files/GAMUT-tests.swift`, **ten** top-level `check(...)` statements, no loop. S1-S4 the accepted spellings and the trim, S5 the wire IDs against `RenderGraph.gamutID`, S6-S7 the two empty shapes, S8 `auto` by name, S9 an unknown value, S10 the case sensitivity. Run must print `ALL_CHECKS_PASS n=10`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `selectGamutMode` on every check, `GamutSelection`/`GamutRefusal` where the tests construct them, and **nothing that exists at the base** - `GamutMode` and `RenderGraph.gamutID` must not appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       GAMUT-tests.swift -o .build/192-tests
LD_LIBRARY_PATH=.build ./.build/192-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=10`, and a LEDGER line for `CONF-hdr-fix-gamut-mapping-mode`. The app-side call site is NOT_RUN on macOS and is marked so.
