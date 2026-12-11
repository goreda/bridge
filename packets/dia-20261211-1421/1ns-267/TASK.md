# 1ns-267 - PROP-estimated-vf-fps and PROP-decoder-frame-drop-count: two rows, one seam, and the count's zero is a value

Block dia-20261211-1421. Module: GorAVPlaybackCore. Size M1. Base: **on top of your own 1ns-266 return**, `ContainerFpsReading.swift` sha256 `673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e`, which is not in gorav `1351be55` yet.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why these two rows are one card

Ranks 8 and 9 of the backlog (`1ns-B18`, `1ns-B19`). Both are the same seam: **the surface's typed-unavailable rows with no source behind them**, both read off an `ObservationValue`, and both land in the reader you wrote for 1ns-266. Cutting them as two more copy-of-266 cards would be padding, and the C merge rule says two rows that land in one function are one card. So this card extends `ContainerFpsReading.swift` and adds **no second rate type**: `estimatedVfFpsReading` returns the same `Result<ContainerFpsReading, ContainerFpsRefusal>`.

**The surface carries both cases and nothing reads either:** `estimatedVfFps = "estimated-vf-fps"` at `ObservationSurface.swift:38` and `decoderFrameDropCount = "decoder-frame-drop-count"` at `:40`, with `frameDropCount` at `:39` between them. **The architect table's lines for these two rows are one and two lines short** (`:37` and `:38`); the drift is recorded in `BACKLOG-1NS.md` and the card pins the lines read.

## The rule this card exists to pin

**A rate of zero is refused. A count of zero is a value.** They are different kinds of number and the card refuses to treat them alike:

- a rate of `0` says "no frames per second", which describes nothing, so it is `.nonPositive`;
- a count of `0` says "no frames were dropped", which is exactly what a healthy decoder reports, so it is `.success(.count(0))`.

A card that refused a zero drop count would report a healthy decoder as an error, and one that accepted a zero rate would report a stalled source as a measured one.

## Required surface

In `Sources/GorAVPlaybackCore/ContainerFpsReading.swift`, **no new rate types**:

1. `public func estimatedVfFpsReading(_ value: ObservationValue) -> Result<ContainerFpsReading, ContainerFpsRefusal>` - **exactly the same rules and the same order as `containerFpsReading`**, so the two properties cannot drift. Factor the shared path into one private helper used by both; the card does not care how you factor it, only that one path serves both.
2. `public enum FrameDropCountReading: Equatable, Sendable` with exactly two cases: `.unavailable` and `.count(Int64)`.
3. `public enum FrameDropCountRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly four cases: `.empty`, `.notAnInteger(reported: String)`, `.negative(reported: String)`, `.wrongShape(ObservationValue)`.
4. `public func decoderFrameDropCountReading(_ value: ObservationValue) -> Result<FrameDropCountReading, FrameDropCountRefusal>`:
   - `.none` -> `.success(.unavailable)`
   - `.int(n)`: `n >= 0` -> `.success(.count(n))`; `n < 0` -> `.failure(.negative(reported: String(n)))`
   - a string: trim; empty -> `.failure(.empty)`; parses as an integer and is `>= 0` -> `.success(.count(n))`; parses and is `< 0` -> `.failure(.negative(reported: <as passed>))`; does not parse -> `.failure(.notAnInteger(reported: <as passed>))`
   - `.double`, `.bool`, `.stringDict` -> `.failure(.wrongShape(value))` - **a `2.0` is never truncated into a count of 2**

**Do not read `PumpStats`.** The architect table's own note says the pump's dropped count is not the decoder's; the decoder-level counter has no source in the export, so this reading stays `.unavailable` until one exists, and that is the honest answer, not a placeholder.

## Tests

`files/RATE-tests.swift`, **fifteen** top-level `check(...)` statements (S1-S15), no loop. S1-S7 the rate side including the refused zero; S8-S14 the count side including **S9, zero is a count**; **S15 the anti-drift assertion** - both rate readers must return identical results for a fixed list of ten shapes, so a future edit to one path cannot silently leave the other behind.

The run must print `ALL_CHECKS_PASS n=15`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

The base for this card is your own 1ns-266 file, `files/ContainerFpsReading.swift` (sha256 `673bb786`), **which is not in `1351be55`** - 1ns-266 has not landed. So:

- **card run**: the module glob with this card's extended `ContainerFpsReading.swift`.
- **base run**: the module glob with **1ns-266's file as returned** (no `estimatedVfFpsReading`, no count reader) - which is the base for the *new* symbols only.

**Predicted base red, per rule 39:** `estimatedVfFpsReading` and `decoderFrameDropCountReading` on the checks that call them, `FrameDropCountReading` and `FrameDropCountRefusal` where the test names those types directly (S8-S14 construct them in `.success(...)`/`.failure(...)` comparisons), and **no name that already exists at that base** - `ContainerFpsReading` and `ContainerFpsRefusal` must not appear in any red line, because 1ns-266 already provides them. That last clause is the check that matters here: if `ContainerFpsReading` shows up missing, the base you built is wrong, not the card.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       RATE-tests.swift -o .build/267-tests
LD_LIBRARY_PATH=.build ./.build/267-tests
```

## Definition of done

Return `ContainerFpsReading.swift` whole (extended), the test file whole, the run log with `ALL_CHECKS_PASS n=15`, and a LEDGER line for `PROP-estimated-vf-fps` and `PROP-decoder-frame-drop-count`. The gor call-site diff is NOT_RUN on macOS and is marked so; carrying either source is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base file you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
