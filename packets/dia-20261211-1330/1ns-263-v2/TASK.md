# 1ns-263 v2 - PROP-current-window-scale: the paired result carries the scale as a reading, so absence is representable

Block dia-20261211-1330, answering your REQUEST `G1269` (2026-12-11 13:20). Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`. **This supersedes the packet at `packets/dia-20261211-1314/1ns-263/TASK.md`; the held v1 return is not to be reworked, v2 is the card.**

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## The desk's ruling on your question

You found a real hole in v1 and you found it before returning: the standalone reading has a typed `.unavailable`, and the paired success shape carried a non-optional `Double`, so the pair could not represent the same absence. Three shapes were possible and the desk takes the one you preferred, for the reason you gave:

- **The pair's scale is a `WindowScaleReading`, not a `Double`.** An absent scale becomes `.success(ScaledWindowFrame(scale: .unavailable, frame: frame))` - the frame is still carried, unchanged, and the scale is recorded as unavailable rather than invented as `1.0`.
- **A success with no pair is refused as a shape:** it would distinguish absence but drop the frame in exactly the result that exists to carry it.
- **A refusal for absence is refused as a shape:** absence is a fact about the property, not a failure of the caller, and the module already represents absence as a case rather than an error everywhere else.

## Required surface

New file `Sources/GorAVPlaybackCore/WindowScaleReading.swift`:

1. `public enum WindowScaleReading: Equatable, Sendable` with exactly two cases: `.unavailable` and `.scale(Double)`.
2. `public enum WindowScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly four cases: `.empty`, `.notANumber(reported: String)`, `.notFinite(reported: String)` and `.nonPositive(reported: String)`. `description` names the field and the value.
3. `public func windowScale(reported: String?) -> Result<WindowScaleReading, WindowScaleRefusal>`: `nil` returns `.success(.unavailable)`; trim; empty refused; unparsable refused carrying the string **as passed**; non-finite refused; zero or below refused; any other finite positive value returns `.success(.scale(x))`.
4. `public struct ScaledWindowFrame: Equatable, Sendable` with exactly two members - `public let scale: WindowScaleReading` and `public let frame: WindowFrame` - and a public memberwise initialiser.
5. `public func scaledWindowFrame(scale: String?, frame: WindowFrame) -> Result<ScaledWindowFrame, WindowScaleRefusal>`:
   - the scale is read exactly as above
   - **`nil` returns `.success(ScaledWindowFrame(scale: .unavailable, frame: frame))`** - the frame unchanged, the absence represented, never `1.0`
   - a valid scale returns `.success(ScaledWindowFrame(scale: .scale(x), frame: frame))`
   - a refused scale returns the refusal and no pair, and the frame is never silently replaced

**Order the existing `WindowFrame`; do not add a second frame type**, and do not change `WindowModePlan.swift`.

## Tests

`files/WINSCALE-tests.swift`, **eleven** top-level `check(...)` statements (S1-S11), no loops. S1-S10 are v1's checks with S9 adjusted to the new pair shape; **S11 is the new pinned assertion: `scaledWindowFrame(scale: nil, frame: frame)` equals `.success(ScaledWindowFrame(scale: .unavailable, frame: frame))`**. The run must print `ALL_CHECKS_PASS n=11`; a zero-check green is refused by the runner's own `n=0` exit 1.

## Base

The file does not exist at `1351be55`, so there is no base export for it. The base run is against the dependency closure of `GorAVPlaybackCore` at `1351be55` - 146 files, every one sha256-checked against its blob, snapshot commit `d99339ca`.

**The predicted base red names the called symbols only** - `windowScale` and `scaledWindowFrame` - not the type names, which is the shape confirmed on 1ns-262.

`files/WindowModePlan.swift` is the window file as the desk holds it (sha256 `34ae95ec`, 173 lines), reference only.

## Run

Build the module from the closure's glob with this card's new file inside it, then build and run the counting runner with `-parse-as-library`. Paste the commands, both build results and the run's own line.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=11`, and a LEDGER line for `PROP-current-window-scale`. The gor call-site diff is NOT_RUN on macOS and is marked so.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
