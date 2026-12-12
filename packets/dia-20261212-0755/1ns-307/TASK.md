# 1ns-307 - a refused frame commit says why, and says whether retrying could ever help

**Acceptance, one sentence:** when a frame fails to commit the answer names the reason and carries `retryable`, so a caller that sees `false` can tell a permanent refusal (a ticket from another cell, a ticket already consumed, a frame whose pts or digest is not the admitted one) from a transient one and does not sit in a loop over a frozen picture.

Block dia-20261212-0755. Module: GorAVPlaybackCore. Size M1. Base pin: `Sources/GorAVPlaybackCore/PlaybackCore.swift` as 1ns-306 left it, sha256 `bf214e08591d8e9c9a2551b82c6ea3c79725d0c735ad2edac37135d836ac7c8a` (1482 lines), read from the landed tip. **Chains on 1ns-306 landing first** (patch 377).

## Why this row

`CancelCommit.commitFrame(_:framePTS:frameDigest:permit:assign:)` (`:468`) is the display commit: the one place a decoded frame becomes the picture. It answers `Bool` and collapses nine conditions into one `false`. A refused commit means the picture stays on the previous frame - the video freezes - and the caller cannot tell why: a cancel ACKed, a seek moved the revision, the ticket belongs to another cell, the ticket was already consumed, the pts or digest is not the admitted frame, or the display's own permit refused.

Four of those are permanent: repeating the call cannot change the answer. A caller that treats them as retryable sits in a loop over a frozen picture, which is exactly the failure class this desk exists to remove.

**Wiring (rule 58):** `reachable but not wired by gor; consumer is the sink contract` - `commitFrame` has no caller in the 146-file closure; the `FrameSink.show(_:admission:)` contract is where it is consumed, and that sink lives outside the closure.

## The surface

`files/PlaybackCore.patched.swift` replaces `Sources/GorAVPlaybackCore/PlaybackCore.swift` (base `files/PlaybackCore.base.swift`, `bf214e08`, 1482 lines; patched sha256 `d4ff48b79a635646c80c156446e4a0a3605994c7e9112cf1865cc1d849dd0588`, 1551 lines). It adds:

1. `public enum CancelCommit.FrameCommitRefusal: Equatable, Sendable, CustomStringConvertible` with nine cases and `var retryable: Bool`;
2. `public func commitFrameOutcome(...) -> Result<Void, FrameCommitRefusal>` - same section, same checks, same order, same mutations, and a refused commit still never burns its ticket;
3. `commitFrame(...)` kept with its exact signature, now one line: `true` only when the named form succeeds. **No caller outside this file changes.**

## Refusal -> condition -> retryable

```
cellUnavailable          cell == nil (torn down)                 retryable
reentrant                commit attempted inside the section     retryable
cancelled                cancel/seek ACKed before the commit    retryable
revisionMoved            ticket admitted under an older revision retryable
permitRefused            the caller's own permit said no         retryable
foreignTicket            ticket issued by another commit cell    PERMANENT
ticketAlreadyConsumed    ticket already consumed by a commit     PERMANENT
wrongFramePTS            pts is not the admitted frame's pts     PERMANENT
wrongFrameDigest         digest is not the admitted frame's      PERMANENT
```
Test coverage: seven arms are constructed through `CancelCommit(testSeedAdmissions:revision:)`, `tryAdmit`, `bumpRevision` and `requestCancel`. `cellUnavailable` and `reentrant` cannot be constructed from outside the type - marked so, not faked.

## Tool fix riding this commit

`tools/check-signature-labels.py` could not parse a parameter list containing a closure type: its `split_top` treated the `>` of `->` as a generic close, so every parameter after `permit: (() -> Bool)?` was swallowed and the recipe conformance check reported a false mismatch on both functions. The arrow is now skipped, and `tools/tests/signature-labels/` carries the fixture: the declaration plus three call sites, of which the third omits a non-trailing default and must still print one MISMATCH. A false verdict from the desk's own checker is worse than no check.

## Tests

`files/COMMIT-tests.swift` (sha256 `ea2af0c577ae384e67959ecb86dc01ad60f2ecc73747d7614337eee32a7b9d75`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: a valid commit succeeds and runs the assignment; a consumed ticket is permanent; a wrong frame time is permanent; a wrong digest is permanent; a moved revision is transient; a cancelled cell is transient; a refused permit is transient; a foreign ticket is permanent; the boolean answer is true exactly on success; the five transient refusals are retryable and the four permanent ones are not; a refused commit never burns its ticket; and the nine refusals are nine different answers.

## Base

**Base red by construction: at least one diagnostic** (`FrameCommitRefusal` and `commitFrameOutcome` do not exist at the base). Its text is whatever the run prints. `CancelCommit`, `AdmissionTicket`, `tryAdmit`, `bumpRevision`, `requestCancel` and `commitFrame` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/CaptureStats/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVCore \$XCC COMMIT-tests.swift -o .build/307-tests
LD_LIBRARY_PATH=.build ./.build/307-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
