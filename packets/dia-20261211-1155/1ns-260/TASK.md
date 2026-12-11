# 1ns-260 - PROP-speed: the playback rate as a typed reading, with zero and negatives refused

Block dia-20261211-1155. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports the playback rate as `speed`, a double where `1.0` is normal speed. gorav's
observation surface carries twenty properties - `ObservationSurface.swift:24`, from `time-pos`
`:25` to `sid` `:44` - and **`speed` is not one of them**, so a shell cannot read the rate the
product is playing at, and cannot tell a normal rate from a doubled one.

The temptation this card exists to refuse is the zero: a reader that turns an absent or
unparsable rate into `0.0` reports a player that is not moving. An absent property is
`.unavailable`, and a rate of zero or below is a refusal that carries the value it was given.

## Required surface

New file `Sources/GorAVPlaybackCore/SpeedReading.swift`:

1. `public enum SpeedReading: Equatable, Sendable` with exactly two cases: `.unavailable` and
   `.value(Double)`.
2. `public enum SpeedRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly
   four cases: `.empty`, `.notANumber(reported: String)`, `.notFinite(reported: String)` and
   `.nonPositive(reported: String)`. `description` names the field and the value, in the style
   of the module's other refusals.
3. `public func playbackSpeedReading(reported: String?) -> Result<SpeedReading, SpeedRefusal>`:
   - `nil` returns `.success(.unavailable)` - the property is absent, which is **not** a rate
     of zero and must never be reported as one
   - trim surrounding whitespace; an empty or whitespace-only string returns `.failure(.empty)`
   - a string that does not parse as a `Double` returns `.failure(.notANumber(reported:))`,
     carrying the string **as it was passed**, not the trimmed copy
   - a parsed value that is not finite (`nan`, `inf`, `-inf`) returns
     `.failure(.notFinite(reported:))`
   - a parsed value of zero or below returns `.failure(.nonPositive(reported:))` - refused, not
     clamped to a minimum, because a silent clamp hides a caller that asked for something the
     player cannot do
   - any other finite positive value returns `.success(.value(x))`

No player coupling, no observation registration, no shell code. Pure function and values.

## Tests

`files/SPEED-tests.swift`, nine top-level `check(...)` statements (S1-S9), no loops. The run
must print `ALL_CHECKS_PASS n=9`; a zero-check green is refused.

## Base

The file does not exist at `1351be55`, so there is no base export for it.

The base run is against the **dependency closure** of `GorAVPlaybackCore` at `1351be55`, not
against the module alone: `GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22,
`GorAVNativeProbeKit` 5, `GorAVSubtitles` 17, plus `GorAVCAtomics` (one C source, one header,
one modulemap) - **146 files**, every one sha256-checked against its blob at that commit,
snapshot commit `d99339ca`. Against that closure the fragment is red on exactly `SpeedReading`,
`SpeedRefusal`, `playbackSpeedReading` and the missing file, and nothing else.

`files/ObservationSurface.swift` is the surface file as the desk holds it from the wider export
at gorav `5d90e4a7` (sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`,
163 lines). It is here so the new reading sits beside the surface it belongs to, and so a
reader can see the twenty cases it does not join. **It is not a product change**: do not add a
case to `ObservationProperty` in this card, and do not edit that file. If your closure at
`1351be55` does not carry `ObservationSurface.swift` at all, return the compile output and say
so; that is the environment, not a card defect.

`files/SYMBOL-ABSENCE.txt` is the pre-cut check the desk ran before writing this card: zero
occurrences of the three new names and of the word `speed` in the whole 125-file export.

## Run

Build the module from the closure's glob with this card's new file inside it, then build and
run the counting runner exactly as the other cards of this block do. Paste the commands, the
module build result, the runner build result, and the run's own line.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=9`, and a
LEDGER line for `PROP-speed`. The gor call-site diff is NOT_RUN on macOS and is marked so on
the card; do not fake it.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the
run commands and their output. Secret scan as in every card of this block.
