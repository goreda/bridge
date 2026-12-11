# 1ns-271 - PROP-time-pos: the playhead position becomes a typed reading that belongs to a generation

Block dia-20261211-1735. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 1 of `BACKLOG-1NS.md`, the first of the ten `ObservationProperty` rows. The arithmetic exists and the surface case exists, and **nothing joins them**: `ObservationProperty.timePos = "time-pos"` is at `ObservationSurface.swift:25` in a 20-case enum, and `PlayheadTracker` (`PlayheadPosition.swift:21-89`, sha256 `0376f99f`) already computes the position with `read(clockNow:durationSeconds:)` at `:75`, returning `nil` before the first frame of a generation and never publishing a non-finite value. Grep over the whole closure: no `TimePosReading`, no reader that turns that `Double?` into an `ObservationValue`.

## The rule this card pins

**A position read belongs to a generation, and another generation's read is refused.** A seek bumps the tracker's generation and clears the anchor, so a position read against a stale generation describes a playhead that no longer exists. The reading therefore carries the generation it was taken at, and a caller that asks for a different one gets a typed refusal rather than a number.

**And an absent position is `.none`, never `.double(0)`.** Zero is a real position - the first frame of a stream - so publishing it before the first frame would report a playhead the product does not have.

## Required surface

New file `Sources/GorAVPlaybackCore/TimePosReading.swift`:

1. `public struct TimePosReading: Equatable, Sendable` with exactly two members - `public let generation: Int` and `public let value: ObservationValue` - and a public memberwise initialiser.
2. `public enum TimePosRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case: `.staleGeneration(reported: Int, current: Int)`. `description` names both generations.
3. `public func readTimePos(tracker: inout PlayheadTracker, clockNow: Double, durationSeconds: Double?, expectedGeneration: Int) -> Result<TimePosReading, TimePosRefusal>`:
   - `tracker.generation != expectedGeneration` -> `.failure(.staleGeneration(reported: expectedGeneration, current: tracker.generation))`, and **the tracker is not touched**
   - otherwise call `tracker.read(clockNow:durationSeconds:)`; `nil` -> `.success(TimePosReading(generation: tracker.generation, value: .none))`
   - a value -> `.success(TimePosReading(generation: tracker.generation, value: .double(v)))`

`PlayheadPosition.swift` and `ObservationSurface.swift` are reference only and are not edited.

## Tests

`files/TIMEPOS-tests.swift`, **twelve** top-level `check(...)` statements, no loop: before the first frame `.none` at generation 0; the first frame's value; a later clock's value; pause freezing it; resume continuing; a committed seek bumping the generation and reading `.none`; a stale expected generation refused **and the tracker unchanged by the refusal**; `.none` is not `.double(0)`; the duration cap; a backwards clock never lowering the value; the generation carried in the reading; the refusal's description naming both generations. Run must print `ALL_CHECKS_PASS n=12`.

## Base

`1351be55` with the new file absent. **Predicted base red, per rule 39, and stated with the diagnostic:** `readTimePos` on every check and `TimePosReading`/`TimePosRefusal` where the tests construct them, each as `cannot find ... in scope`. **`PlayheadTracker`, `ObservationProperty` and `ObservationValue` exist at the base and must not appear as missing** - if any of them does, the base was built wrong.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       TIMEPOS-tests.swift -o .build/271-tests
LD_LIBRARY_PATH=.build ./.build/271-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `PROP-time-pos`. The app-side call site is NOT_RUN on macOS and is marked so.
