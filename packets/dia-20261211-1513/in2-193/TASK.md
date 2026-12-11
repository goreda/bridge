# in2-193 - CONF-hdr-fix-saturation: the configured percentage becomes a band-checked factor, never a clamped one

Block dia-20261211-1513. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 3 of `BACKLOG-IN2TINCT.md`. The module has the destination and not the join: `FrameUniforms.saturation` is a `Float` at `RenderGraph.swift:44` (default `1`), written at `:151`, and **validated into the band `0...2`** at `FrameUniformABI.swift:59`. mpv's configured value is a **percentage around zero** - the seeded profile carries `-10` - so today someone converts a percent into a factor by hand, and nothing checks the band before the uniform does.

## The rule this card pins

**One conversion, one band, and a value outside the band is refused rather than clamped.** A clamp would silently give the presenter a factor nobody asked for; a refusal tells the caller the profile value cannot be honoured. The band is the module's own `0...2` with `1` meaning unchanged - `-100` maps to `0.0` and `+100` to `2.0`, both inside; `-101` and `+101` are outside and are refused.

## Required surface

New file `Sources/GorAVPlaybackCore/SaturationSelection.swift`:

1. `public struct SaturationSelection: Equatable, Sendable` with exactly two members - `public let configuredPercent: Double` and `public let factor: Double` - and a public memberwise initialiser.
2. `public enum SaturationRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.empty`, `.notANumber(reported: String)`, `.outOfBand(reported: String)`. `description` names the field and the value.
3. `public func selectSaturation(configured: String?) -> Result<SaturationSelection, SaturationRefusal>`:
   - `nil` and blank -> `.failure(.empty)`; the caller keeps the plan default of `1`
   - trim, parse as `Double`; an unparsable string -> `.failure(.notANumber(reported: <as passed>))`
   - `factor = 1.0 + percent / 100.0`
   - **a factor outside `0...2` -> `.failure(.outOfBand(reported: <the string as passed>))`, never clamped**
   - otherwise `.success(SaturationSelection(configuredPercent: percent, factor: factor))`
   - the two edges (`-100`, `+100`) are **inside** and accepted

**`RenderGraph.swift` and `FrameUniformABI.swift` are reference only** and are not edited; the band is stated in the card and asserted in the test against the same numbers the uniform's own check uses.

## Tests

`files/SAT-tests.swift`, **eleven** top-level `check(...)` statements, no loop: the seeded `-10`, zero, a boost, both edges, both out-of-band refusals, a fractional value, nil, an unparsable string, and S11 that every accepted factor sits inside `0...2`. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `selectSaturation` on every check, `SaturationSelection`/`SaturationRefusal` where the tests construct them, and **nothing that exists at the base** - `FrameUniforms` and its band must not appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       SAT-tests.swift -o .build/193-tests
LD_LIBRARY_PATH=.build ./.build/193-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=11`, and a LEDGER line for `CONF-hdr-fix-saturation`. The app-side call site is NOT_RUN on macOS and is marked so.
