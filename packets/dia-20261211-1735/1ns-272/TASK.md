# 1ns-272 - PROP-pause: the pump's three pause facts become one typed reading, and absent is not "playing"

Block dia-20261211-1735. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 3 of `BACKLOG-1NS.md`. The surface case `ObservationProperty.pause = "pause"` is at `ObservationSurface.swift:27` in the 20-case enum, and the pump carries three pause facts next to each other at `PlaybackCore.swift:651-653` (sha256 `bf5e709b`, 1413 lines): `isPaused`, `pauseCount`, `pausedWallSecondsTotal`. Nothing turns them into a surface reading, and the surface case is a **boolean** while the pump knows more than one bit.

## The rule this card pins

**Absent is unavailable, not "playing".** Before a pump run exists, nothing knows whether playback is paused; reporting `false` there would say the product knows it is playing. So the reading has three shapes - `unavailable`, `paused`, `playing` - and only the last two carry facts.

**And the facts must agree with each other.** `isPaused == true` with `pauseCount == 0` is a contradiction no pump produces, so it is a typed refusal rather than a report; a negative count, a non-finite wall time or a negative wall time are refused the same way. The reading never repairs a fact it was given.

## Required surface

New file `Sources/GorAVPlaybackCore/PauseReading.swift`:

1. `public struct PauseFacts: Equatable, Sendable` with exactly three members - `public let isPaused: Bool`, `public let pauseCount: Int`, `public let pausedWallSeconds: Double` - and a public memberwise initialiser.
2. `public enum PauseReading: Equatable, Sendable` with exactly three cases: `.unavailable`, `.paused(PauseFacts)`, `.playing(PauseFacts)`.
3. `public enum PauseRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly four cases: `.negativeCount(reported: Int)`, `.countContradictsState`, `.nonFiniteWall(reported: Double)`, `.negativeWall(reported: Double)`. `description` names the field and the value.
4. `public func readPause(facts: PauseFacts?) -> Result<PauseReading, PauseRefusal>`:
   - `nil` -> `.success(.unavailable)`
   - `pauseCount < 0` -> `.failure(.negativeCount(reported:))`
   - `isPaused && pauseCount == 0` -> `.failure(.countContradictsState)`
   - `pausedWallSeconds` not finite -> `.failure(.nonFiniteWall(reported:))`; negative -> `.failure(.negativeWall(reported:))`
   - otherwise `isPaused ? .success(.paused(facts)) : .success(.playing(facts))`, carrying the facts unchanged

`PlaybackCore.swift` is **reference only** and is not edited; the file is not carried here because the card needs none of its symbols - the three facts are cited by line and sha instead (`651-653`, `bf5e709b`).

## Tests

`files/PAUSE-tests.swift`, **eleven** top-level `check(...)` statements, no loop: nil is `.unavailable`; paused with one recorded pause; playing with none; paused with a zero count refused; a negative count refused; a non-finite wall refused; a negative wall refused; the facts carried unchanged on the paused path; the facts carried unchanged on the playing path; `.unavailable` is not `.playing`; the refusal's description names the field. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`1351be55` with the new file absent. **Predicted base red, per rule 39, stated with the diagnostic:** `readPause` on every check and `PauseReading`/`PauseFacts`/`PauseRefusal` where the tests construct them, each as `cannot find ... in scope`. **Nothing else in the module may appear missing** - if the base red names a symbol that exists at `1351be55`, the base was built wrong.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       PAUSE-tests.swift -o .build/272-tests
LD_LIBRARY_PATH=.build ./.build/272-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=11`, and a LEDGER line for `PROP-pause`. The app-side call site is NOT_RUN on macOS and is marked so.
