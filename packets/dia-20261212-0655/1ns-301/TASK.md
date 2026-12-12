# 1ns-301 - the two counters that exist for the two faults they cannot see now count them where they happen

Block dia-20261212-0655. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55` for the session, plus 1ns-300 landed for the delivery file (chains on 1ns-300).

## Why this row

`SubtitleCueOutput.counters.skippedNonFiniteClock` and `.fencedSamples` (`SubtitleCueOutput.swift:24` and `:26`) are declared for exactly two faults: a non-finite clock sample and a sample from another session. Neither can ever fire on the path a session takes. `SubtitleCueProducer.sampleOutcome` refuses both conditions *above* its call to `output.sample`, and the producer is the output's only caller in the 146-file closure, so the two counters read zero for every sample a real playback can produce.

What that costs: when the film clock goes non-finite the subtitles freeze on the last cue, and the one place built to record the fault reports nothing. An empty counter is worse than no counter - it reads as coverage. The user sees frozen subtitles; the diagnostic surface says the clock was never bad.

## The rule this card pins

**A refusal is counted where it happens, and the batch answer stays.** `SubtitleCueProducer.sampleCounters` counts every sample by outcome: `delivered`, `steady`, and the five refusals the producer names (`closed`, `foreignSession`, `staleGeneration`, `nonFiniteFilmTime`, `sequenceExhausted`), with `refused` and `withoutBatch` derived. `SubtitleSidecarSession` exposes it as `cueSampleCounters`, so the host has one place to read what the session's samples did. No batch answer, guard order, or output counter changes: `sample` still answers a batch exactly when the outcome is `.delivered`.

## Required surface (two product-file patches, no new file)

1. `files/SubtitleCueDelivery.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleCueDelivery.swift` (base `files/SubtitleCueDelivery.base.swift`, sha256 `3ca9a70bb5d09075d510f0cae173893ce764d715459a4ef2346330c40933fe64`, 152 lines - this is 1ns-300 landed, so **300 must land first**; patched sha256 `14490ed73f9b4af8a0b0035a74ab490c4046db239b5261477f007c59f783e6e5`, 190 lines). It adds `public struct CueSampleCounters`, `public private(set) var sampleCounters`, and one increment per outcome inside `sampleOutcome`.
2. `files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base `files/SubtitleSidecarSession.base.swift`, sha256 `4d773f099d4737c7918a9362c50f56c3ac656d158254ea1b50e808c688e7ca70`, 177 lines, unchanged since `1351be55`; patched sha256 `fa3a8f7e85f4c956b8fbc0ee721e2b463bc3bd439e6743128b422327c22aa89d`, 181 lines). It adds `public var cueSampleCounters: SubtitleCueProducer.CueSampleCounters { producer.sampleCounters }` beside `generation`, which is the same pass-through shape.

Nothing else in either file changes: the guard order, `sample`, `advance`, `embedded`, `close`, `batch`, `SubtitleCueConsumer`, and every session method keep their bodies.

## The consumer (rule 50/52)

`call site: SubtitleSidecarSession.swift:24 (the host-facing pass-through beside generation)` and behind it the session's public `sample(session:generation:filmTime:)` at `:123`, which is the host's clock entry point. This is a **product-file patch**, not a new file.

## Tests

`files/SAMPCT-tests.swift` (sha256 `60b87bc8b9194c7575d20f7650d48ae1135739e9d11a0be1679c5bb347d5e6bd`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: a fresh producer has counted nothing; a delivered sample counts as delivered; a quiet frame counts as steady; a closed producer counts its refusal; another session's clock is counted; a stale generation is counted; a NaN film clock is counted where the fault happens; an infinite clock adds to the same count; `refused` is the sum of the five refusal counters; `withoutBatch` counts refusals and quiet frames; `sample` counts through the same counters so the nil answer and the count never disagree; and the counters belong to one producer, not to the type.

## Base

**Base red by construction: at least one diagnostic** (`CueSampleCounters` and `sampleCounters` do not exist at the base). Its text is whatever the run prints. `SubtitleCueProducer`, `CueSampleRefusal`, `CueSampleOutcome`, `SubtitleCueOutput`, `SubtitleController` and `SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC SAMPCT-tests.swift -o .build/301-tests
LD_LIBRARY_PATH=.build ./.build/301-tests
```

A/B required: **A** the base files in place compile to at least one diagnostic and make no binary; **B** the patched files in place build and print `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
