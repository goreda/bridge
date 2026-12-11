# 1ns-256 - PROP-avsync: a typed A/V offset reading against the master the core actually implements

Block dia-20261211-0445. Module: GorAVPlaybackCore. Size M2. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## What the row is

mpv reports the A/V difference as a signed number of seconds (positive = audio ahead
of video) and it reports it against whatever sync master is active. gorav's core has
the master seam already - `SyncMaster` and `AVSyncDecider` live in `PlaybackCore.swift`
- but it has no reading: nothing in the module can say "this session is 40 ms out,
measured against the clock" as a value.

**This card orders the existing `SyncMaster` enum. Do not introduce a second master
enum, a second decider, or a parallel notion of "clock".** The refusal case below is
the whole point of the card and it is built out of the case the module already carries:
`SyncMaster.audioNotImplemented` is the module's own NOT_IMPLEMENTED marker (see the
comment above it in `PlaybackCore.swift`), and the reading must refuse it rather than
quietly measuring against `.clock`, which would let a shell report an audio-mastered
sync figure the core cannot produce.

## Required surface

In `PlaybackCore.swift`, alongside `SyncMaster` and `AVSyncDecider`:

1. `public struct AVSyncReading: Sendable, Equatable` with `public let seconds: Double`
   (signed, positive = audio ahead of video) and `public let master: SyncMaster`.
   `public init(seconds: Double, master: SyncMaster)`.
2. `public var isAudioAhead: Bool` on it: `seconds > 0`; zero is not ahead.
3. `public enum AVSyncRefusal: Error, Equatable, Sendable, CustomStringConvertible` with
   exactly two cases: `.nonFiniteSeconds(value: Double)` and `.audioMasterNotImplemented`.
   `description` names the field and the value, in the same style as the module's other
   refusals.
4. `public func avSyncReading(seconds: Double, master: SyncMaster) -> Result<AVSyncReading, AVSyncRefusal>`
   - non-finite `seconds` (NaN, +inf, -inf) -> `.nonFiniteSeconds(value: seconds)`
   - `master == .audioNotImplemented` -> `.audioMasterNotImplemented`
   - otherwise `.success`. Check the finite test before the master test so a NaN against
     the unimplemented master reports the NaN.

No clock, no timer, no frame call site, no shell coupling. Pure function and value.

## Tests

`files/AVSYNC-tests.swift`, seven top-level `check(...)` statements (S1-S7), no loops.
The run must print `ALL_CHECKS_PASS n=7`; a zero-check green is refused.

## Base

`files/base-PlaybackCore.swift` is the file at pin `1351be55`, sha256
`bf5e709bcf79be5f02a0800c3f56589f18b04088788e88a9d6585f4140ef5c77`. The base run is red because `AVSyncReading`, `AVSyncRefusal` and
`avSyncReading` do not exist yet; the compiler must name all three.

## Definition of done

Return the changed file(s) whole, the test fragment, the run log with
`ALL_CHECKS_PASS n=7`, and a LEDGER line. The gor call-site diff is NOT_RUN on macOS
(the desk runs on macOS and cannot build gor); say so on the card, do not fake it.
