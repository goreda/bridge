# in2-197 - PROP-hls-bitrate: the measured bitrate is judged against the pinned HLS budget, and the answer names the cap at risk

Block dia-20261211-1533. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 7 of `BACKLOG-IN2TINCT.md`. `HLSCacheBudget` at `HLSCacheBudget.swift:16-48` pins the preparation caps (`playlistCapBytes` 1 MiB, `initSegmentCapBytes` 4 MiB, `segmentCapBytes` 16 MiB, `totalBudgetBytes` 64 MiB) and `goravPinned` holds the values the source ships with. Grep across the export returns **zero** hits for `\bbitrate\b`: the measured rate exists in the player's mind and nowhere in the module, so a rate can be compared to nothing.

## The rule this card pins

**A bitrate on its own is a bare number; what a caller needs is which cap is about to break.** So the assessment projects one segment from the measured rate and a segment duration, compares the projection with the budget the module already pins, and returns the caps at risk as a **list in a fixed order** (`segment` before `total`) so two callers comparing results agree. The comparison is against `HLSCacheBudget` - never against a constant re-derived in this file - so a drift in the pinned caps moves this seam with it.

Two facts the card states rather than hides:

- With `goravPinned` the segment cap (16 MiB) is tighter than the total budget (64 MiB), so on the pinned budget only `segment` can bind. The `total` branch is reachable through a budget the caller passes, which is exactly why the parameter is there.
- The projection rounds **up**: a segment that needs 125,000.125 bytes needs 125,001, and rounding down would report headroom that does not exist.

## Required surface

New file `Sources/GorAVPlaybackCore/HLSBitrateAssessment.swift`:

1. `public enum HLSCap: String, Equatable, Sendable, CaseIterable { case segment, total }`.
2. `public struct HLSBitrateAssessment: Equatable, Sendable` with exactly three members - `public let bitrateBitsPerSec: Int`, `public let projectedSegmentBytes: Int`, `public let atRisk: [HLSCap]` - and a public memberwise initialiser.
3. `public enum HLSBitrateRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly four cases: `.absent`, `.notANumber(reported: String)`, `.notPositive(reported: String)`, `.badDuration(reported: Double)`. `description` names the field and the value.
4. `public func assessHLSBitrate(measured: String?, segmentDurationSecs: Double, budget: HLSCacheBudget = .goravPinned) -> Result<HLSBitrateAssessment, HLSBitrateRefusal>`:
   - `measured` nil or blank -> `.failure(.absent)`
   - trim, parse as `Int`; unparsable -> `.failure(.notANumber(reported: <as passed, before the trim>))`
   - zero or negative -> `.failure(.notPositive(reported: <as passed, before the trim>))`
   - `segmentDurationSecs` not finite or `<= 0` -> `.failure(.badDuration(reported: <the value>))`
   - `projectedSegmentBytes = Int((Double(bitrate) / 8.0 * segmentDurationSecs).rounded(.up))`
   - `atRisk` is `[.segment]` when the projection exceeds `budget.segmentCapBytes`, `[.total]` when it exceeds `budget.totalBudgetBytes`, both in that order when both hold, and `[]` otherwise

`HLSCacheBudget.swift` is reference only and is not edited; the card does not add a second copy of the caps.

## Tests

`files/BITRATE-tests.swift`, **ten** top-level `check(...)` statements, no loop. S1 nil, S2 blank, S3 an unparsable value, S4 zero, S5 a negative, S6 a zero duration, S7 a rate that fits the pinned budget, S8 a rate that breaks the segment cap, S9 a budget where both caps are at risk in order, S10 the projection rounds up. Run must print `ALL_CHECKS_PASS n=10`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `assessHLSBitrate` on every check, `HLSBitrateAssessment`/`HLSCap`/`HLSBitrateRefusal` where the tests construct them, and **nothing that exists at the base** - `HLSCacheBudget.goravPinned` must not appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       BITRATE-tests.swift -o .build/197-tests
LD_LIBRARY_PATH=.build ./.build/197-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=10`, and a LEDGER line for `PROP-hls-bitrate`. The app-side call site is NOT_RUN on macOS and is marked so.
