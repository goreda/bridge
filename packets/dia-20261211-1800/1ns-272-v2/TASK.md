# 1ns-272 v2 - PROP-pause: the pump's three pause facts as one typed reading, and absent is not "playing"

Block dia-20261211-1800. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`. **Supersedes `packets/dia-20261211-1735/1ns-272`.**

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why v2 exists, and the defect it corrects

Two defects, both the desk's.

1. **The v1 packet shipped no implementation.** The ops seat wrote `PauseReading.swift` from the specification. A card that never carried its own product file does not prove a product surface, whatever its checks did; from this round that verdict is `SPEC-RUN`, not `RUN-PROVEN`. v2 ships `files/PauseReading.swift`.
2. **The v1 test could not pass as written, and the way it was made to pass is the thing this desk forbids.** S6 compared `.failure(.nonFiniteWall(reported: .nan))` by **equality**. In IEEE arithmetic NaN is not equal to itself, so a synthesized `==` can never make that check true - and to get a green, a NaN-squashing `==` was added to the product. **That is bending the product to pass a test.** The test was wrong, not the product: the corrected S6 asserts the **case**, then checks the payload with `isNaN`, and never compares it by equality. **The NaN-squashing `==` is to be removed.**

## The rule this card pins

**Absent is `.unavailable`, not `.playing`.** Before a pump run exists nothing knows whether playback is paused, and a `false` would claim the product knows it is playing.

**And the facts must agree with each other.** `isPaused` with `pauseCount == 0` is a contradiction no pump produces, so it is a typed refusal; a negative count, a non-finite wall time and a negative wall time are refused the same way. The reading never repairs a fact it was given.

## Required surface

`files/PauseReading.swift`, carried whole, sha256 `b86b3a1b22c3f5833a9757362d1acdbf77a001bbce5ab7a2dee0b1a02e669a4d`, placed at `Sources/GorAVPlaybackCore/PauseReading.swift`:

1. `public struct PauseFacts: Equatable, Sendable` - `isPaused: Bool`, `pauseCount: Int`, `pausedWallSeconds: Double` - public memberwise initialiser.
2. `public enum PauseReading: Equatable, Sendable` - exactly `.unavailable`, `.paused(PauseFacts)`, `.playing(PauseFacts)`.
3. `public enum PauseRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.negativeCount(reported: Int)`, `.countContradictsState`, `.nonFiniteWall(reported: Double)`, `.negativeWall(reported: Double)`.
4. `public func readPause(facts: PauseFacts?) -> Result<PauseReading, PauseRefusal>` - `nil` is `.unavailable`; a negative count, a contradiction, a non-finite wall and a negative wall are refused in that order; otherwise the facts are carried unchanged.

**No custom `==` on `PauseRefusal` or `PauseReading` beyond the synthesized one.** A test must not need the product to redefine equality, and this one does not.

`PlaybackCore.swift` (`bf5e709b`, 1413 lines) is reference only, cited by line and sha (`isPaused` `:651`, `pauseCount` `:652`, `pausedWallSecondsTotal` `:653`); the card uses none of its symbols.

## Tests

`files/PAUSE-tests.swift`, **eleven** top-level `check(...)` statements, no loop, and **no equality comparison on a payload that can be NaN**: S6 asserts the case and then `reported.isNaN`. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`1351be55` with `PauseReading.swift` absent. **Predicted base red, per rule 39, with the diagnostic named:** `readPause` and `PauseReading`/`PauseFacts`/`PauseRefusal` as `cannot find ... in scope`. **Nothing else in the module may appear missing.**

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       PAUSE-tests.swift -o .build/272v2-tests
LD_LIBRARY_PATH=.build ./.build/272v2-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for `PROP-pause`. The file is already carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
