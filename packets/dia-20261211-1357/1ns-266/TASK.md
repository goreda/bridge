# 1ns-266 - PROP-container-fps: the container rate as a typed unavailable, so nothing fabricates a frame rate

Block dia-20261211-1357. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 7 of the backlog (`1ns-B17`), cut while 1ns-265 runs. The surface carries the case - `case containerFps = "container-fps"` at `ObservationSurface.swift:37` - and **nothing reads it**: 0 hits for `containerFpsReading`/`ContainerFpsReading`/`ContainerFpsRefusal` over 119 files. The architect table's own returns column for this row says `typed unavailable (.none) for every source until the demuxer stream frame rate is carried`, and its note says the card is a read, not a publish change.

**One correction the desk made at cut, and it is the reason this card's line differs from the table's:** the table names `ObservationSurface.swift:36`, but `:36` is `case dheight = "dheight"` and `containerFps` is **`:37`**. The same drift runs through the two sibling rows the backlog still carries: `estimatedVfFps` is `:38` (table `:37`) and `decoderFrameDropCount` is `:40` (table `:38`). The card pins the line the desk read.

**What this export cannot check, stated rather than assumed:** the table's absence line rests on `FFmpegSoftwareDecoder.swift` and `MediaInventory.swift`, and **neither is in the 119-file export**. The claim that no demuxer stream rate is carried is inherited from the architect table; what the desk checked itself is that no reader exists here and that the case is real at `:37`.

## Required surface

New file `Sources/GorAVPlaybackCore/ContainerFpsReading.swift`:

1. `public enum ContainerFpsReading: Equatable, Sendable` with exactly two cases: `.unavailable` and `.rate(Double)`.
2. `public enum ContainerFpsRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly five cases: `.empty`, `.notANumber(reported: String)`, `.notFinite(reported: String)`, `.nonPositive(reported: String)`, `.wrongShape(ObservationValue)`. `description` names the field and the value.
3. `public func containerFpsReading(_ value: ObservationValue) -> Result<ContainerFpsReading, ContainerFpsRefusal>`:
   - `.none` returns `.success(.unavailable)` - **the honest answer while no demuxer rate is carried, and never a fabricated `0`, `0.0` or `24`**
   - `.double(x)` and `.int(n)` are read directly; a string is trimmed first, then parsed
   - empty or whitespace-only string returns `.failure(.empty)`
   - an unparsable string returns `.failure(.notANumber(reported: <as passed>))`
   - a non-finite value returns `.failure(.notFinite(reported:))` (the order is parse, then finite, then positive, because `Double("nan")` parses)
   - zero or below returns `.failure(.nonPositive(reported:))` - a rate of zero describes no frames at all, so it is refused rather than reported
   - `.bool` and `.stringDict` return `.failure(.wrongShape(value))` - **a bool is never read as 1 or 0**

**Nothing else changes:** `ObservationSurface.swift` is reference only and is not edited. This card adds no property case; the case exists.

## Tests

`files/CONTAINERFPS-tests.swift`, **thirteen** top-level `check(...)` statements (S1-S13), no loops. S1 the unavailable, S2-S5 the four accepted shapes, S6-S8 the three non-positive shapes, S9 empty, S10 non-finite, S11 unparsable, S12 and S13 the two wrong shapes.

The run must print `ALL_CHECKS_PASS n=13`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

The base run is against the dependency closure of `GorAVPlaybackCore` at `1351be55` with this card's new file absent; `ObservationSurface.swift` exactly as `files/ObservationSurface.swift` (sha256 `0c7a3bec`, 163 lines).

**Predicted base red, stated precisely:** `containerFpsReading` is the missing name on all thirteen checks, and S6 to S13 add a member-access error naming `ContainerFpsRefusal` (`has no member 'nonPositive'`, `'empty'`, `'notFinite'`, `'notANumber'`, `'wrongShape'`). `ContainerFpsReading` should not appear in any error line, because the success comparisons are inferred from the call's own result type. If it does, the prediction is wrong and the desk corrects it next round.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       CONTAINERFPS-tests.swift -o .build/266-tests
LD_LIBRARY_PATH=.build ./.build/266-tests
```

Paste both build results and the run's own line.

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=13`, and a LEDGER line for `PROP-container-fps`. The gor call-site diff is NOT_RUN on macOS and is marked so; carrying the demuxer stream rate is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
