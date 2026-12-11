# 1ns-271 v2 - PROP-time-pos: the playhead position as a typed reading that belongs to a generation

Block dia-20261211-1800. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`. **Supersedes `packets/dia-20261211-1735/1ns-271`.**

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why v2 exists

The v1 packet specified the surface and shipped the tests, and **did not ship the implementation**. The ops seat wrote `TimePosReading.swift` from the specification and the twelve checks passed on the first attempt - which proves the specification is sharp, and does not prove anything about a product surface the desk never carried. **A card packet carries its implementation**; from this round the verdict for a card without one is `SPEC-RUN`, not `RUN-PROVEN`.

v2 therefore ships `files/TimePosReading.swift` and nothing else changes: the same rule, the same tests, the same base, the same commands.

## The rule this card pins

**A position read belongs to a generation, and another generation's read is refused.** A committed seek bumps the tracker's generation and clears its anchor, so a read against a stale generation describes a playhead that no longer exists; it is refused, and the refusal does not touch the tracker.

**And an absent position is `.none`, never `.double(0)`.** Zero is a real position - the first frame of a stream - so publishing it before the first frame would report a playhead the product does not have.

## Required surface

`files/TimePosReading.swift`, carried whole, sha256 `6cdd360d167dbd9c268133373ec223f9749d80b12e2aa7bd3caa3e246c4380cf`, placed at `Sources/GorAVPlaybackCore/TimePosReading.swift`:

1. `public struct TimePosReading: Equatable, Sendable` with exactly two members - `public let generation: Int`, `public let value: ObservationValue` - and a public memberwise initialiser.
2. `public enum TimePosRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case, `.staleGeneration(reported: Int, current: Int)`, whose `description` names both generations.
3. `public func readTimePos(tracker: inout PlayheadTracker, clockNow: Double, durationSeconds: Double?, expectedGeneration: Int) -> Result<TimePosReading, TimePosRefusal>` - a mismatched generation is refused **before the tracker is read**, a `nil` read becomes `.none`, a value becomes `.double(v)`, and the reading carries the tracker's generation.

`PlayheadPosition.swift` (`0376f99f`) and `ObservationSurface.swift` (`0c7a3bec`, 20 cases) are reference only and are not edited.

## Tests

`files/TIMEPOS-tests.swift`, **twelve** top-level `check(...)` statements, no loop: absent before the first frame; the anchor value; the advanced value; pause freezing; resume continuing; a committed seek bumping the generation and reading absent; a stale generation refused **with the tracker unchanged**; `.none` is not `.double(0)`; the duration cap; a backwards clock never lowering the value; the generation carried in the reading; the refusal naming both generations. Run must print `ALL_CHECKS_PASS n=12`.

## Base

`1351be55` with `TimePosReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readTimePos` and `TimePosReading`/`TimePosRefusal` as `cannot find ... in scope`. **`PlayheadTracker`, `ObservationProperty` and `ObservationValue` exist at the base and must not appear as missing.**

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       TIMEPOS-tests.swift -o .build/271v2-tests
LD_LIBRARY_PATH=.build ./.build/271v2-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=12`, the base compiler result separately, and a LEDGER line for `PROP-time-pos`. The file is already carried by this packet: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
