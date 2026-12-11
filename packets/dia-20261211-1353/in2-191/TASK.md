# in2-191 - CONF-hdr-fix-tone-mapping: the configured `mobius` becomes a typed curve, with the wire ID read from the module's own table

Block dia-20261211-1353. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7` (the wider playback/render export, 119 .swift files).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row and why now

Rank 1 of the ten cut-ready rows in `BACKLOG-IN2TINCT.md`, and the first card cut for in2 since 01:05 - the ten rows have been waiting on packets while in2's page has carried nothing new since `H-0978 | 00:27`. The row is `CONF-hdr-fix-tone-mapping`, seeded `tone-mapping=mobius`.

The vocabulary already exists and this card does not change it: `ToneMapCurve` at `ColorStage.swift:17` with exactly five cases (`none`, `clip`, `mobius`, `hable`, `reinhard`), and `RenderGraph.curveID(_:)` at `RenderGraph.swift:49` with the stable wire IDs 0-4. What does not exist is the **join between the configured string and the curve**: `curveID` has no caller anywhere in the export (2 hits, both its own definition), and 0 hits for `selectToneCurve`, `ToneMappingSelection`, `ToneMappingRefusal` and `tone-mapping=`. Today the plan's `curveOverride` is either nil or a curve the app picks by hand.

## Required surface

New file `Sources/GorAVPlaybackCore/ToneMappingSelection.swift`:

1. `public struct ToneMappingSelection: Equatable, Sendable` with exactly two members - `public let curve: ToneMapCurve` and `public let wireID: UInt32` - and a public memberwise initialiser. **The type is not called `ToneMapPlan`**: that name is taken at `ColorStage.swift:57` by the policy's own decision record.
2. `public enum ToneMappingRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases:
   - `.empty` - no configured value, or a blank one. The caller then leaves `curveOverride` nil and the policy picks, which is exactly what the module does today. **This seam never invents a curve for an absent value.**
   - `.policyDecides(reported: String)` - the configured value is `auto`, which the product's own table produces (`StageGeometry.swift:73` `case .dolbyVision: return "auto"`). It is a real value and is **not a typo**, so it gets its own case: at this seam the policy decides, and reading `auto` as a curve would silently pick one.
   - `.unknownValue(reported: String)` - any other value, carried **as passed**. mpv has tone-map modes the module has no curve for (`bt.2390`, `spline`, `st2094-40`, ...); each is refused by name and **none falls back silently to `none` or `mobius`**.
3. `public func selectToneCurve(configured: String?) -> Result<ToneMappingSelection, ToneMappingRefusal>`:
   - `nil` and a blank or whitespace-only string return `.failure(.empty)`
   - trim, then match **case-sensitively** against `ToneMapCurve`'s own raw values; the match is the module's `ToneMapCurve(rawValue:)`, not a second table
   - `auto` returns `.failure(.policyDecides(reported: "auto"))`
   - anything else returns `.failure(.unknownValue(reported: <the string as passed>))`
   - a match returns `.success(ToneMappingSelection(curve: c, wireID: RenderGraph.curveID(c)))` - **the wire ID is read from the module's own table, never re-derived or hard-coded here**

**Nothing else changes:** `ColorStage.swift` and `RenderGraph.swift` are reference only and are not edited.

## Tests

`files/TONEMAP-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loops. S1-S5 the five curves with their wire IDs, S6 the trim, S7 and S8 the two empty shapes, S9 `auto` by name, S10 an mpv mode with no curve, S11 the case sensitivity, S12 the five wire IDs against `RenderGraph.curveID` itself.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

The base run is against the dependency closure of `GorAVPlaybackCore` at `5d90e4a7` with this card's new file absent; `ColorStage.swift` (sha256 `daf6de8a`) and `RenderGraph.swift` (sha256 `7eb0dfd7`) exactly as `files/` carries them.

**Predicted base red, stated precisely:** `selectToneCurve` is the missing name on all twelve checks, and S7 to S11 add a member-access error naming `ToneMappingRefusal` (`has no member 'empty'`, `'policyDecides'`, `'unknownValue'`). `ToneMappingSelection` should not appear in any error line, because the success comparisons are inferred from the call's own result type. If it does, the prediction is wrong and the desk corrects it next round.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       TONEMAP-tests.swift -o .build/191-tests
LD_LIBRARY_PATH=.build ./.build/191-tests
```

Paste both build results and the run's own line.

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `CONF-hdr-fix-tone-mapping`. The app-side call site (the plan builder that will pass this selection into `curveOverride`) is NOT_RUN on macOS and is marked so.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
