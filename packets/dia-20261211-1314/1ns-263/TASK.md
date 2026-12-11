# 1ns-263 - PROP-current-window-scale: the window scale as a typed reading, with the module's own frame beside it

Block dia-20261211-1314. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports `current-window-scale`, the factor the window is scaled by relative to the video's
own size. The module owns the window vocabulary already - `WindowFrame` at
`WindowModePlan.swift:10` with its initialiser at `:15`, `WindowMode` at `:28`, and the mode
refusals at `:33-47` - and **nothing in the export carries a scale**: `grep -rn
--include="*.swift" -E "windowScale|window-scale|current-window-scale"` over all 125 files
returns 0.

The two mistakes this card refuses: turning an absent scale into a scale of zero (which would
describe a window with no size at all), and reporting a scale without the frame it applies to,
which is a number a shell cannot act on.

## Required surface

New file `Sources/GorAVPlaybackCore/WindowScaleReading.swift`:

1. `public enum WindowScaleReading: Equatable, Sendable` with exactly two cases: `.unavailable`
   and `.scale(Double)`.
2. `public enum WindowScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible` with
   exactly four cases: `.empty`, `.notANumber(reported: String)`, `.notFinite(reported: String)`
   and `.nonPositive(reported: String)`. `description` names the field and the value, in the
   style of the module's other refusals.
3. `public func windowScale(reported: String?) -> Result<WindowScaleReading, WindowScaleRefusal>`:
   - `nil` returns `.success(.unavailable)` - the absent scale is not a scale of zero
   - trim; empty or whitespace-only returns `.failure(.empty)`
   - unparsable returns `.failure(.notANumber(reported:))` carrying the string **as passed**
   - non-finite (`nan`, `inf`, `-inf`) returns `.failure(.notFinite(reported:))`
   - zero or below returns `.failure(.nonPositive(reported:))`
   - any other finite positive value returns `.success(.scale(x))`
4. `public struct ScaledWindowFrame: Equatable, Sendable` with exactly two members:
   `public let scale: Double` and `public let frame: WindowFrame`, and a public memberwise
   initialiser.
5. `public func scaledWindowFrame(scale: String?, frame: WindowFrame) -> Result<ScaledWindowFrame, WindowScaleRefusal>`:
   the scale is read exactly as above and, on success, the pair carries **the module's own
   `WindowFrame`** unchanged; on refusal the pair is refused, and the frame is never silently
   dropped or replaced.

**Order the existing `WindowFrame`; do not add a second frame type**, and do not change
`WindowModePlan.swift`. Pure functions and values, no AppKit, no shell code.

## Tests

`files/WINSCALE-tests.swift`, ten top-level `check(...)` statements (S1-S10), no loops. The run
must print `ALL_CHECKS_PASS n=10`; a zero-check green is refused by the runner's own `n=0` exit 1.

## Base

The file does not exist at `1351be55`, so there is no base export for it.

The base run is against the **dependency closure** of `GorAVPlaybackCore` at `1351be55`:
`GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22, `GorAVNativeProbeKit` 5, `GorAVSubtitles` 17,
plus `GorAVCAtomics` - **146 files**, every one sha256-checked against its blob at that commit,
snapshot commit `d99339ca`.

**The predicted base red names the called symbols only** - `windowScale` and
`scaledWindowFrame` - and not the type names, which is the shape confirmed on 1ns-262: a test
source comparing against `.success(...)` literals names no type, so the compiler cannot report
one.

`files/WindowModePlan.swift` is the window file as the desk holds it (sha256 `34ae95ec`, 173
lines). It is reference: the card orders its `WindowFrame`, and must not edit it.

## Run

Build the module from the closure's glob with this card's new file inside it, then build and run
the counting runner as the other cards of this block do, with `-parse-as-library`. Paste the
commands, the module build result, the runner build result, and the run's own line.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=10`, and a
LEDGER line for `PROP-current-window-scale`. The gor call-site diff is NOT_RUN on macOS and is
marked so on the card; do not fake it.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the
run commands and their output. Secret scan as in every card of this block.
