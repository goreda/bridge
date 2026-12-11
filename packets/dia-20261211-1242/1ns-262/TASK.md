# 1ns-262 - PROP-volume-max: the volume ceiling as a typed reading, and a volume above it reported as clamped

Block dia-20261211-1242. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports `volume` and `volume-max`, the ceiling the volume is measured against. gorav's
observation surface carries `volume` at `ObservationSurface.swift:42` and **no maximum beside
it**, and `EmbeddedVolumeState.swift` carries session volume and mute as a value type with a
typed host application and no ceiling at all. So a shell can read the volume and cannot tell
whether the volume it read is the ceiling, under it, or past it.

The two mistakes this card refuses: turning an absent ceiling into a ceiling of zero (which
would clamp every volume to silence), and silently accepting a volume above the ceiling instead
of reporting that it is clamped.

## Required surface

New file `Sources/GorAVPlaybackCore/VolumeCeilingReading.swift`:

1. `public enum VolumeCeiling: Equatable, Sendable` with exactly two cases: `.unavailable` and
   `.ceiling(Double)`.
2. `public enum VolumeCeilingRefusal: Error, Equatable, Sendable, CustomStringConvertible` with
   exactly four cases: `.empty`, `.notANumber(reported: String)`, `.notFinite(reported: String)`
   and `.nonPositive(reported: String)`. `description` names the field and the value, in the
   style of the module's other refusals.
3. `public func volumeCeiling(reported: String?) -> Result<VolumeCeiling, VolumeCeilingRefusal>`:
   - `nil` returns `.success(.unavailable)` - the absent ceiling is not a ceiling of zero
   - trim; empty or whitespace-only returns `.failure(.empty)`
   - unparsable returns `.failure(.notANumber(reported:))` carrying the string **as passed**
   - non-finite (`nan`, `inf`, `-inf`) returns `.failure(.notFinite(reported:))`
   - zero or below returns `.failure(.nonPositive(reported:))` - a ceiling of zero would clamp
     every volume to silence, so it is refused rather than accepted
   - any other finite positive value returns `.success(.ceiling(x))`
4. `public enum VolumeAgainstCeiling: Equatable, Sendable` with exactly three cases:
   `.within(Double)`, `.clamped(to: Double)` and `.ceilingUnavailable(Double)`.
5. `public func volumeAgainstCeiling(volume: Double, ceiling: VolumeCeiling) -> VolumeAgainstCeiling`:
   - `.unavailable` returns `.ceilingUnavailable(volume)` - the absence is its own answer, not a
     silent clamp and not a pass
   - `.ceiling(m)` with `volume <= m` returns `.within(volume)`
   - `.ceiling(m)` with `volume > m` returns `.clamped(to: m)`, the ceiling carried as the value
     the player would actually use

No player coupling, no observation registration, no shell code, and do not change
`EmbeddedVolumeState`. Pure functions and values.

## Tests

`files/VOLMAX-tests.swift`, eleven top-level `check(...)` statements (S1-S11), no loops. The run
must print `ALL_CHECKS_PASS n=11`; a zero-check green is refused by the runner's own `n=0` exit 1.

## Base

The file does not exist at `1351be55`, so there is no base export for it.

The base run is against the **dependency closure** of `GorAVPlaybackCore` at `1351be55`:
`GorAVPlaybackCore` 99 `.swift`, `GorAVCore` 22, `GorAVNativeProbeKit` 5, `GorAVSubtitles` 17,
plus `GorAVCAtomics` - **146 files**, every one sha256-checked against its blob at that commit,
snapshot commit `d99339ca`.

**The predicted base red names the two called symbols only** - `volumeCeiling` and
`volumeAgainstCeiling` - and not the type names. That is a correction the desk owes you from
1ns-261: its packet predicted four names and the compiler named one, the lowercase function,
because a test source that compares against `.success(...)` literals names no type. The types in
this card are inferred the same way and will not appear as separate missing symbols.

`files/SYMBOL-ABSENCE.txt` is the pre-cut check: zero occurrences of the four new names in the
whole 125-file export, plus the `volume` line the ceiling is missing beside.

## Run

Build the module from the closure's glob with this card's new file inside it, then build and run
the counting runner as the other cards of this block do, with `-parse-as-library`. Paste the
commands, the module build result, the runner build result, and the run's own line.

## Definition of done

Return the new file whole, the test fragment, the run log with `ALL_CHECKS_PASS n=11`, and a
LEDGER line for `PROP-volume-max`. The gor call-site diff is NOT_RUN on macOS and is marked so
on the card; do not fake it.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the
run commands and their output. Secret scan as in every card of this block.
