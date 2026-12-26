# in2-198 - PROP-frame-drop-count, PROP-mistimed-frame-count, PROP-vo-delayed-frame-count: three drop rows become one typed, monotonic reading

Block dia-20261212-1104. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `CaptureStats/CaptureStats.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 8 of `BACKLOG-IN2TINCT.md`. The module keeps presenter counters in `CaptureCounter` - eighteen cases, all presenter-side - and nothing for the three decoder rows the lab reports. Measured at the base:

- `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift`, 3,269 B, 74 lines, blob `[product blob]`, sha256 `5c3137980915d12e…`
- `CaptureCounter` (`:4-11`) has `uploads`, `visibleUploads`, `noPixels`, … `ticketRefusals` and **no** decoder drop case
- grep across the export: no `dropCount`, no `mistimed`, no `delayedFrame` anywhere

So a decoder drop count has nowhere to land, and the three rows are the ones the lab's own report names. This is the rank-8 row, and it is the only row of the three still cut-ready whose acceptance is **entirely measurable on Linux**: it has no app-side call site.

## The rule this card pins

**Three counters, one reading, and a counter never goes backwards.** A drop counter that regresses is a named refusal carrying both numbers, not a fresh reading - the same rule the module already applies to its snapshot clock at `CaptureStats.swift:32-33` (`nonIncreasingTime`). A measured zero is present as zero; an absent counter is refused by name and is never read as zero.

The counters are **not** added to `CaptureCounter`: adding cases to a public enum changes a surface this card does not own, and a reader of that enum would then have to know which of its cases are presenter-side and which are decoder-side.

## Required surface

New file `Sources/GorAVPlaybackCore/DecoderDropCounters.swift`:

1. `public struct DecoderDropCounters: Equatable, Sendable` with exactly three members - `decoderDropped`, `mistimed`, `voDelayed`, all `UInt64` - and a public memberwise initialiser.
2. `public enum DecoderDropRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly seven cases: `.empty(field:)`, `.notANumber(field:reported:)`, `.negative(field:reported:)`, `.regressed(field:previous:current:)`, `.invalidTimestamp`, `.differentSession`, `.nonIncreasingTime`. `description` names the field and the value where there is one.
3. `public func parseDropCounter(_ raw: String?, field: String) -> Result<UInt64, DecoderDropRefusal>`: absent or blank -> `.empty`; trim, then a leading `-` -> `.negative`; digits only -> the value (so `0` is a measured zero); anything else -> `.notANumber` carrying the string as passed after the trim.
4. `public func readDropCounters(frameDrops:mistimed:voDelayed:) -> Result<DecoderDropCounters, DecoderDropRefusal>`: the three rows as one reading, read in that order, **first refusal wins and names its own field** (`decoder-frame-drop-count`, `decoder-mistimed-frame-count`, `vo-delayed-frame-count`).
5. `public func advancing(_ previous: DecoderDropCounters, to next: DecoderDropCounters) -> Result<DecoderDropCounters, DecoderDropRefusal>`: a smaller value is `.regressed` with both numbers; an equal value is not a regression.
6. `public struct DecoderDropReport: Equatable, Sendable` with `sessionID: UUID`, `monotonicSeconds: Double`, `counters: DecoderDropCounters`, plus `public func report(_:after:at:session:) -> Result<DecoderDropReport, DecoderDropRefusal>`: non-finite or negative time -> `.invalidTimestamp`; a different session -> `.differentSession`; a time that does not advance -> `.nonIncreasingTime`; a regressed counter -> the `.regressed` refusal from `advancing`.

`CaptureStats.swift` is reference only and is not edited.

## Tests

`files/DROPS-tests.swift`, **twelve** checks, no loop, `ALL_CHECKS_PASS n=12`:
S1 absent, S2 blank, S3 measured zero, S4 trimmed, S5 negative named, S6 non-numeric named, S7 the three rows as one reading, S8 first refusal names its field, S9 regression carries both numbers, S10 equal is not a regression, S11 another session refused, S12 non-increasing time refused and a real advance accepted with its counters.

**Desk check, measured (rule 64):** the new file and the runner were compiled and run on Linux Swift 6.0.3 against a one-file module built from `DecoderDropCounters.swift` alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The lab still runs the full-module recipe below; the desk's run proves the card's own files, not the module.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check that names `parseDropCounter`, `readDropCounters`, `advancing`, `DecoderDropCounters`, `DecoderDropReport` or `DecoderDropRefusal` fails to compile, and **nothing that exists at the base** - `CaptureCounter`, `CaptureStatsSnapshot`, `CaptureStatsError` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       DROPS-tests.swift -o .build/198-tests
LD_LIBRARY_PATH=.build ./.build/198-tests
```

## Definition of done

Return the new file whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `PROP-frame-drop-count`, `PROP-mistimed-frame-count` and `PROP-vo-delayed-frame-count` naming all three rows, since the card is one reading reaching three rows.

**Every acceptance line on this card is measured on Linux.** There is no app-side call site and therefore no `NOT_RUN (macOS)` row: nothing on this card waits for a Mac.
