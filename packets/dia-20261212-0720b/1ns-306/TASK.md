# 1ns-306 - a refused video-source replacement says why, and the boolean answer stays

**Acceptance, one sentence:** when gor swaps the video source and the replacement is refused, the reason is named in the answer - the seven guards that today answer one bare `false` become eleven named refusals that a single log line can carry.

Block dia-20261212-0720b. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/PlaybackCore.swift` sha256 `bf5e709bcf79be5f02a0800c3f56589f18b04088788e88a9d6585f4140ef5c77` (1413 lines). No landed card has touched this file (checked in the packets tree).

## Why this row

`PlaybackCore.replaceVideoSource(_:atFilmTime:validating:)` (`:586`) is the host's entry for swapping the video source, and it answers `Bool`. Its seven guards carry eleven conditions and collapse every one of them into `false`: a replacement already in flight, a seek barrier in flight, an unusable target time, a paused pump, no film time yet, a target already behind the clock, cancellation, a revision that moved because a seek raced the swap, the caller's own admission closure refusing, an exhausted seek counter, and a revision at its ceiling. Six of those are transient and worth retrying; two are permanent. Today a caller cannot tell them apart.

What the owner sees: gor swaps the video and gets `false`. Nothing says whether it was busy, whether the clock never reached the target, whether a seek raced it, or whether its own admission check said no - so the log line says a swap failed and no more.

**Wiring (rule 58):** the file carries no wiring note for this entry, and nothing in the 146-file closure calls it. Bucket: **wiring unknown** - not dead. gor's own video swap is the intended caller.

## Site -> case mapping (one line per condition, no invented cases)

```
:589  videoReplacementPending                 -> .busyReplacement            constructible (second call while the first waits)
:589  seekBarrierInFlight                     -> .seekBarrierInFlight        NOT constructible (set only inside run()'s seek path)
:595  !time.isFinite                          -> .invalidTarget(Double)      constructible
:595  paused                                  -> .paused                     constructible (pause() before the call)
:595  currentFilmTime == nil                  -> .noFilmTime                 constructible (fresh core)
:595  currentFilmTime > time                  -> .targetBehindClock(current:target:)  NOT constructible (the anchor is private)
:597  Task.isCancelled | commit.isCancelled   -> .cancelled                  constructible but fragile (cancel a waiting call)
:597  paused (mid-wait)                       -> .paused                     same name as :595, not a separate arm in the test
:598  revision moved                          -> .revisionMoved(expected:actual:)     NOT constructible (no suspension point to race)
:599  currentFilmTime nil (mid-wait)          -> .noFilmTime                 NOT constructible (the anchor cannot vanish there)
:603  Task.sleep threw                        -> .cancelled                  same cancellation arm
:606  Task.isCancelled                        -> .cancelled                  same cancellation arm
:606  seekBarrierInFlight                     -> .seekBarrierInFlight        NOT constructible
:607  revision moved                          -> .revisionMoved(...)         NOT constructible
:607  validating() false                      -> .validationRefused          constructible
:610  bumpRevision threw                      -> .seekExhausted              constructible (CancelCommit seeded at 0x7FFFFFFF)
:612  presentationRevision == UInt64.max      -> .revisionExhausted          NOT constructible (private, and init takes it from the commit)
```

## Required surface (product-file patch, no new file)

`files/PlaybackCore.patched.swift` replaces `Sources/GorAVPlaybackCore/PlaybackCore.swift` (base `files/PlaybackCore.base.swift`, `bf5e709b`, 1413 lines; patched sha256 `bf214e08591d8e9c9a2551b82c6ea3c79725d0c735ad2edac37135d836ac7c8a`, 1482 lines). It adds:

1. `public enum PlaybackCore.VideoReplacementRefusal: Equatable, Sendable, CustomStringConvertible` with the eleven cases above;
2. `public func replaceVideoSourceOutcome(_:atFilmTime:validating:) async -> Result<Void, VideoReplacementRefusal>`, the same guards in the same order with the same mutations (`videoReplacementPending`, `videoReplacementTime`, `defer`, the wait loop, the revision bump, the `source = replacement` reset);
3. `replaceVideoSource(_:atFilmTime:validating:)` kept with its exact signature, now `true` only when the named form succeeds.

No other line of the file changes.

## Tests

`files/REPLACE-tests.swift` (sha256 `aef929163e512b3070db3c241bc0f42a4f408c341bcd2fe27da01d15ffb0ab6a`) with its doubles in `files/STUBS.swift` (sha256 `d6a4be817d5ed00de8a7bde1ca086e05e4efb757f854536efc971684b19df28b`), **ten** checks executed, `ALL_CHECKS_PASS n=10`: a replacement with no target time succeeds; a NaN target is `.invalidTarget`; an infinite target is `.invalidTarget`; a paused pump is `.paused`; a pump with no film time is `.noFilmTime`; a refusing admission closure is `.validationRefused`; a saturated seek counter is `.seekExhausted`; the boolean answer is true exactly on success; a refusal leaves the core usable; and the five reachable refusals are five different answers.

The stubs live in their own file so the conformance checker reads the test as call sites only.

## Base

**Base red by construction: at least one diagnostic** (`VideoReplacementRefusal` and `replaceVideoSourceOutcome` do not exist at the base). Its text is whatever the run prints. `PlaybackCore`, `FrameSource`, `FrameSink`, `PlaybackClock`, `CancelCommit` and `AVSyncDecider` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/CaptureStats/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVCore \$XCC STUBS.swift REPLACE-tests.swift -o .build/306-tests
LD_LIBRARY_PATH=.build ./.build/306-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=10`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
