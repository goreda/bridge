# 1ns-273 - PROP-eof-reached: the pump's end reason becomes a surface reading, and only one terminal is an end of stream

Block dia-20261211-1808. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 11 of `BACKLOG-1NS.md`. The surface case `ObservationProperty.eofReached = "eof-reached"` is at `ObservationSurface.swift:28` in the 20-case enum, and the pump already knows **why** a run ended: `PumpEndReason` at `PlaybackCore.swift:221-226` has five cases (`none`, `endOfStream`, `sourceEnded`, `cancelled`, `failed(Int32)`) and `PumpStats.endReason` at `:516` carries it, with the file's own comment saying `.none` is "pre-finalization only; impossible after run()". Nothing maps that to the surface case, and a bare boolean would collapse four different terminals into "not eof".

## The rule this card pins

**"eof-reached" is true for exactly one terminal: `endOfStream`.** `sourceEnded`, `cancelled` and `failed` are runs that stopped; reporting any of them as an end of stream would say a stream ended where it was actually cut off. So the reading carries the reason instead of collapsing it.

**And a pump that has not finalized has no terminal**: `nil` or `"none"` is `.unavailable`, not `.notReached`, because nothing has ended and nothing has failed to end either. A `failed` reason without a code is refused rather than reported bare, and an unknown reason string is refused with the string as passed.

## Required surface

`files/EndOfStreamReading.swift`, carried whole, sha256 `377f3af0be4dcd8d45102e5ddf0047c44010ac1d8ef6c9244328b6bb6fe58c02`, placed at `Sources/GorAVPlaybackCore/EndOfStreamReading.swift`:

1. `public struct EndOfStreamFacts: Equatable, Sendable` - `reason: String`, `failureCode: Int32?` - public memberwise initialiser.
2. `public enum EndOfStreamReading: Equatable, Sendable` - exactly `.unavailable`, `.reached`, `.notReached(EndOfStreamFacts)`.
3. `public enum EndOfStreamRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.failureWithoutCode`, `.unknownReason(reported: String)`.
4. `public func readEndOfStream(endReason: String?, failureCode: Int32?) -> Result<EndOfStreamReading, EndOfStreamRefusal>` - `nil`/`"none"` is `.unavailable`; `"endOfStream"` is `.reached`; `"sourceEnded"`/`"cancelled"` are `.notReached` with the reason; `"failed"` requires a code; anything else is refused.

`PlaybackCore.swift` (`bf5e709b`, 1413 lines) and `ObservationSurface.swift` (`0c7a3bec`, 20 cases) are reference only and are not edited; the card takes plain values, so it uses no symbol from either.

## Tests

`files/EOF-tests.swift`, **twelve** top-level `check(...)` statements, no loop: absent; the `none` sentinel; `endOfStream`; `sourceEnded`; `cancelled`; `failed` with its code; `failed` without a code refused; an unknown reason refused; `.reached` is not `.notReached`; `.unavailable` is not `.reached`; the code carried with its sign; the refusal naming the value. Run must print `ALL_CHECKS_PASS n=12`.

## Base

`1351be55` with `EndOfStreamReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readEndOfStream` and `EndOfStreamReading`/`EndOfStreamFacts`/`EndOfStreamRefusal` as `cannot find ... in scope`. **Nothing that exists at the base may appear as missing.**

## Run

**Corrected 2026-12-11 20:12 after this card's run exposed the recipe below as broken.** The single-module glob failed with `no such module 'GorAVCore'`. The real order is three modules, each with the CAtomics module map, and the test compile needs the same `-Xcc` flags:

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so \
       $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so \
       -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so \
       -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit $XCC Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC \
       EOF-tests.swift -o .build/273-tests
LD_LIBRARY_PATH=.build ./.build/273-tests
```

This is the sequence the ops seat actually ran for this card (reported through main 20:11), not a reconstruction.

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=12`, the base compiler result separately, and a LEDGER line for `PROP-eof-reached`. The implementation is carried by this packet: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
