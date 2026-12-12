# 1ns-300 - a sample that delivers no subtitle says why, instead of looking like a quiet frame

Block dia-20261212-0650. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleCueDelivery.swift` sha256 `8f8d3906f5affce5fbdff864be0ad8f6b54fc8de58e5d72363645b5687e2e779` (96 lines).

## Why this row

`SubtitleCueProducer.sample(session:generation:filmTime:controller:)` answers `nil` for five different conditions in one guard chain: the producer was closed, the sample carried another session's clock, the sample carried a seek generation the producer has already left, the film clock was NaN or infinite, and the batch sequence was exhausted. `nil` is also the answer for a frame where nothing changed.

Its only caller is `SubtitleSidecarSession.sampleLastTime` (`SubtitleSidecarSession.swift:168`): `guard let filmTime, let batch = producer.sample(...) else { return }`. So when the film clock goes non-finite or the generation moves on, the session, the presenter and the screen see exactly the same thing they see on a quiet frame: no batch, no change, and no record. What the viewer sees is subtitles that stop changing and stay on the last cue, with nothing anywhere saying the samples were refused.

**Found while cutting, deliberately not changed:** `SubtitleCueOutput.counters.skippedNonFiniteClock` and `.fencedSamples` (`SubtitleCueOutput.swift:24` and `:26`) cannot fire on the real path. The producer refuses both conditions above the call to `output.sample` (`SubtitleCueDelivery.swift:30`), and the producer is the output's only caller, so the two counters that exist for exactly these two faults can never see them. This card names the refusals; it does not wire the counters, because that would change what the output reports.

## The rule this card pins

**A producer sample that delivers no batch names the reason, and the batch answer stays.** `sampleOutcome(session:generation:filmTime:controller:)` returns `CueSampleOutcome` - `.delivered(SubtitleCueBatch)`, `.steady`, or `.refused(CueSampleRefusal)` - and `sample` keeps its signature and returns a batch exactly when the outcome is `.delivered`. A quiet frame stays `.steady` and is not a refusal; every refusal carries the value that caused it.

## Required surface (product-file patch, no new file)

`files/SubtitleCueDelivery.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleCueDelivery.swift` (base `files/SubtitleCueDelivery.base.swift`, `8f8d3906`, 96 lines; patched `3ca9a70bb5d09075d510f0cae173893ce764d715459a4ef2346330c40933fe64`, 152 lines). It adds:

1. `public enum SubtitleCueProducer.CueSampleRefusal: Equatable, Sendable, CustomStringConvertible` with `.closed`, `.foreignSession(UInt64)`, `.staleGeneration(expected:actual:)`, `.nonFiniteFilmTime(Double)`, `.sequenceExhausted`.
2. `public enum SubtitleCueProducer.CueSampleOutcome: Equatable, Sendable` with `.delivered(SubtitleCueBatch)`, `.steady`, `.refused(CueSampleRefusal)` and `var batch: SubtitleCueBatch?`.
3. `public mutating func sampleOutcome(...)`, and `sample(...)` rewritten to delegate to it and return `.batch`. The guard order, the output sampling and the batch sequence are unchanged; `advance`, `embedded`, `close`, `batch` and `SubtitleCueConsumer` are untouched.

## The consumer (rule 50/52)

`call site: SubtitleSidecarSession.swift:168` (the film-clock observer that samples the producer and emits the batch), and behind it the presenter that consumes `SubtitleCueBatch`. This is a **product-file patch**, not a new file.

## Tests

`files/SAMPOUT-tests.swift` (sha256 `ea0a4a11d701e10011f534bd55f5e40e9edc46a84ab4caaf9703bc73e2787b50`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: a valid sample delivers a batch; the batch carries its session, generation, first sequence and one appear event; a frame with no cue is steady; steady means no batch; a closed producer refuses by name; another session's clock is refused with the session it saw; a stale generation is refused with expected and actual; a NaN film clock is refused (matched by case, because NaN is not equal to itself); an infinite film clock is refused too; `sample` answers a batch exactly when the outcome is `.delivered` across all five inputs; a non-finite clock is refused rather than reported as a quiet frame; and `advance()` moves the generation so the old one is refused as stale.

## Base

**Base red by construction: at least one diagnostic** (`CueSampleRefusal` and `CueSampleOutcome` do not exist at the base). Its text is whatever the run prints. `SubtitleCueProducer`, `SubtitleCueBatch`, `SubtitleCueConsumer`, `SubtitleCueOutput`, `SubtitleController` and `SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore $XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore $XCC SAMPOUT-tests.swift -o .build/300-tests
LD_LIBRARY_PATH=.build ./.build/300-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
