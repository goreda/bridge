# 1ns-264 - PROP-secondary-sid: the secondary track id as a typed reading, with mpv's `no` as its own case

Block dia-20261211-1348. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row and why now

`1ns-263` v2 is back and its run is owed on the ops route, so the lab has nothing to run. This is the next cut-ready row behind it, rank 5 of the ten in `BACKLOG-1NS.md` (`1ns-B15`), and it is the same family the last three cards came from: an mpv property the product's observation surface cannot report today.

The surface is `ObservationProperty` at `ObservationSurface.swift:24`, twenty cases from `timePos` `:25` to `sid` `:44`. `sid` names the current subtitle track. **mpv's `secondary-sid` - the second subtitle track, the one mpv draws over the first - is absent from the export: 0 hits over 119 files.** A script observing it today has nothing to observe.

## Required surface

Two changes, and nothing else:

1. **`Sources/GorAVPlaybackCore/ObservationSurface.swift`: one line.** Add `case secondarySid = "secondary-sid"` as the 21st case, immediately after `case sid = "sid"` at `:44`. No other line in that file moves. There is no exhaustive `switch` over `ObservationProperty` anywhere in the export (0 hits), so no switch needs a new arm; if your build says otherwise, that is a finding and the card is wrong.

2. **New file `Sources/GorAVPlaybackCore/SecondarySidReading.swift`:**

   - `public enum SecondarySidReading: Equatable, Sendable` with exactly three cases: `.unavailable`, `.noSecondary`, `.track(Int64)`.
   - `public enum SecondarySidRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.notATrack(reported: String)`, `.zeroOrNegativeTrack(reported: String)`, `.wrongShape(ObservationValue)`. `description` names the field and the value.
   - `public func secondarySidReading(_ value: ObservationValue) -> Result<SecondarySidReading, SecondarySidRefusal>`:
     - `.none` returns `.success(.unavailable)` - the property was never published
     - trim, then the exact string `no` returns `.success(.noSecondary)` - **mpv's `no` is the file having no secondary track, which is a fact, not an absence and not a track id of zero**
     - `.int(n)` with `n > 0` returns `.success(.track(n))`; a string that parses to an integer above zero returns `.success(.track(n))`
     - an integer, parsed or carried, that is zero or below is refused as `.zeroOrNegativeTrack(reported:)`, carrying the digits as passed (an `Int64` carries its own decimal form)
     - any other string is refused as `.notATrack(reported:)`, carrying the string **as passed**, and an empty or whitespace-only string is `.notATrack`, **not** `.unavailable`
     - `.double`, `.bool` and `.stringDict` are refused as `.wrongShape(value)` - the id arrives as an integer or a string, and coercing `2.0` into a track id would invent a shape the publisher did not send

**Absence is a case, never an error, and a wrong shape is never coerced.** That is the same rule the last three cards ran on, applied to a property whose absent form has three distinguishable meanings: unpublished, no secondary track, and not a track id at all.

## Tests

`files/SECONDARYSID-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loops, no helper beyond the runner's own `check`. S1 unavailable, S2 `no`, S3 and S4 the two id shapes, S5 the trim, S6 zero, S7 negative, S8 unparsable, S9 empty, S10 double, S11 bool, **S12 the property itself**: `secondarySid.rawValue == "secondary-sid"` and `allCases.count == 21`.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

The base run is against the dependency closure of `GorAVPlaybackCore` at `1351be55` with **this card's two changes absent**: `ObservationSurface.swift` exactly as `files/ObservationSurface.swift` (sha256 `0c7a3bec`), no `SecondarySidReading.swift`.

**Predicted base red, stated precisely rather than as a clean two-symbol shape:** `secondarySidReading` is the missing name on S1 to S11, and S12 adds one member-access error naming `ObservationProperty` (`has no member 'secondarySid'`). No other type name should appear; if the compiler also names `SecondarySidReading` or `SecondarySidRefusal`, this prediction is wrong and the desk will correct it in the next round rather than re-explain it.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       SECONDARYSID-tests.swift -o .build/264-tests
LD_LIBRARY_PATH=.build ./.build/264-tests
```

Paste both build results and the run's own line.

## Definition of done

Return the two changed files whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `PROP-secondary-sid`. The gor call-site diff is NOT_RUN on macOS and is marked so; registration of the new property at the session publication point is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
