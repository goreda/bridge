# in2-209 - SINK-DOC-COPY: a release proof that can only be minted from the full conjunction, and a named refusal for every partial one

Block dia-20261212-1152. Module: GorAVPlaybackCore (the proof), call site `GorAVMacShell`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `SINK-DOC-COPY`, rank 2 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row

Measured at the pin, both copies read whole:

- `Sources/GorAVMacShell/AudioUnitSink.swift` - **94,024 B, 1,588 lines, git blob sha1 `[product blob]`**
- `docs/aul12/AudioUnitSink.swift` - **94,689 B, 1,603 lines, git blob sha1 `[product blob]`**
- the product file retires a generation, calls `ctx.detach()` at `:1317` and appends a teardown note ending `note: "disposeStatus=0 readersDrained=1"` - and **never releases the retained root**
- the docs copy carries the release on the clean path: an `r3.1 (AUL-12)` block that mints `ProviderReleaseProof.proven(after: ProviderReleaseEvidence(registrationID:generation:disposeStatus:readersDrained:producerWitnessed:receiptGeneration:))` and calls `registry.reclaim(rid, proof:)` only when the proof exists, with the ledger note carrying `releasedTombstone=`
- the copy is in **no target**: `aul12` appears in no manifest and nowhere else in the repo (the refill's absence proof, quoted as its measurement)

**Consumer, and what a user sees wrong:** the retained root is the audio unit and its registration. Never reclaiming it on the clean path keeps that root alive past close - the device stays claimed, another app cannot take it, and a second open can fail - and the ledger note says nothing about a release that did not happen. The docs copy is evidence of the fix, **not the fix site**: this card anchors the product file.

## The rule this card pins

**A proof, or the first condition that failed.** `ProviderReleaseProof` can only be produced by `proven(after:)`, and only when all four facts hold together: dispose returned noErr, admitted readers are zero, the producer witnessed this generation, and the receipt was taken from the same generation. A partial conjunction returns a refusal naming the condition and its value, judged in one fixed order - dispose, readers, witness, receipt - so a caller with several broken conditions gets a stable answer instead of whichever check ran first. Over the whole 16-case matrix exactly one combination mints.

The proof carries the registration and the generation it was minted for, so it cannot be replayed against another generation. The type has **no public initialiser**: a caller cannot forge one, which is what makes holding it mean something.

Neither copy is edited; nothing is released by this file.

## Required surface

New file `Sources/GorAVPlaybackCore/ProviderReleaseProof.swift`:

1. `public struct ProviderReleaseEvidence: Equatable, Sendable` with the six facts and a public initialiser.
2. `public enum ProviderReleaseRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.disposeFailed(status:)`, `.readersAttached(count:)`, `.producerUnwitnessed`, `.receiptFromAnotherGeneration(receipt:generation:)`; descriptions name the condition and its value.
3. `public struct ProviderReleaseProof: Equatable, Sendable` with `registrationID`, `generation`, **no public initialiser**, and `public static func proven(after:) -> Result<ProviderReleaseProof, ProviderReleaseRefusal>`.

## Tests

`files/PROVIDERRELEASE-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 the full conjunction mints and carries its registration and generation, S2 a non-noErr dispose is refused with its status, S3 attached readers are refused with their count, S4 an unwitnessed producer is refused, S5 a receipt from another generation is refused with both numbers, S6 with several conditions broken the first in the order is named, S7 the second condition is named when the first passes, S8 the last condition is named when the others pass, S9 every description names its condition and value, S10 over the 16-case matrix exactly one combination mints, S11 a proof is bound to its generation, S12 the proof is a value (same evidence, equal proofs; different registration, different proof).

**Desk check, measured:** `ProviderReleaseProof.swift` alone on Linux Swift **6.0.3** (toolchain reinstalled at 11:50 after the box reset) - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`.

**And the limit, stated because the refill says `desk_compilable NO`:** the product sink is macOS-only (`AppKit` + `CoreAudio`) and is compiled by no Linux target, so the **call-site acceptance is the lab's macOS build, not a desk number**. That row is `NOT_RUN (macOS)` and it means **not accepted**: this card is accepted for its Linux part only, and the sink's release row stays open until a Mac run exists.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `ProviderReleaseProof`, `ProviderReleaseEvidence` or `ProviderReleaseRefusal` fails to compile, and **nothing that exists at the base** - `AudioUnitSink` and its `PlaybackRegistry`/`RegistrationToken` surfaces - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       PROVIDERRELEASE-tests.swift -o .build/209-tests
LD_LIBRARY_PATH=.build ./.build/209-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the macOS call site that mints the proof before `registry.reclaim(rid, proof:)` and records `releasedTombstone` in the teardown note, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `SINK-DOC-COPY`.

**One row on this card is `NOT_RUN (macOS)`** (the call site), as stated above.
