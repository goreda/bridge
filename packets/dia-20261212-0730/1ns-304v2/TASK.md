# 1ns-304v2 - a host clock sample answers instead of returning nothing

**A/B carried only by the patched run; the base arm is compile-blocked.** The A-arm support file this card asked for cannot be built: with `SubtitleCueSampleRefusal`, `SubtitleSidecarSampleAnswer` and an answer-returning `sample(...)` added in support code, the module builds rc 0 but the test does not compile - 28 errors, the first `ambiguous use of 'sample(session:generation:filmTime:)'`, because the base `sample` returns `Void` and the support copy adds a second function with the same signature. So the base arm cannot be made to build without touching a product file, and this card's A/B is the patched run only. Measured with runner `files/SAMPLE-tests.v3.swift` (sha256 `60705e461e53f5f15659c9ef8798c54161d9a2a36eeb44c16b1b58476604a03f`, 7,828 B, 163 lines), session `162e20a3`: module rc 0, runner build rc 0, `ALL_CHECKS_PASS n=12`, exit 0. Two expectations were corrected in that runner - S3's silent frame inside the cue at 1.6, and S5's expected generation after `seekBegan` - and both were errors in this card's own text, not in the product.

Block dia-20261212-0730. Module: GorAVSubtitles. Size M1. Base pin: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` as 1ns-305 left it, sha256 `36be30926f7dd8c031ce04b4ea9816b26b06b10f17914e1c62a185d8d98a6a7a` (199 lines). **Chains on 1ns-305 landing first** (patch 375), which chains on 1ns-303v2 (373), 1ns-302 (371) and 1ns-301 (370).

(The naming card was first cut against the 303v2 base as `packets/dia-20261212-0720/1ns-304`; that cut was never sent, and it is superseded by this one, which is cut against the behaviour card it must land after - both rewrite `sample`, so only one ordering can land.)

## Why this row

`SubtitleSidecarSession.sample(session:generation:filmTime:)` is the host's clock entry point and it answers `Void`. Its body drops the sample in five places, and `sampleLastTime()` throws the producer's own answer away with `guard let batch = ... else { return }`. After 1ns-301 the producer counts every refusal, but a count is not an answer: the host that just ticked cannot learn that this tick was discarded. After 1ns-305 the clock is remembered even when nothing is loaded, but the host still gets no word back - so a host cannot log which of its ticks were refused, and cannot tell a quiet frame from a dropped one.

## The rule this card pins

**A sample answers.** `sample` returns `SubtitleSidecarSampleAnswer`: `.delivered(SubtitleCueBatch)`, `.steady`, or `.refused(SubtitleCueSampleRefusal)` with `.closed`, `.nothingLoaded`, `.foreignSession(UInt64)`, `.staleGeneration(expected:actual:)`, `.nonFiniteFilmTime(Double)`, `.sequenceExhausted`. Guard order, remembered clock, embedded expiry and emit path are 1ns-305's, unchanged: the answer is the same decision, named. `.nothingLoaded` means nothing was sampled - the clock is still remembered, so the next selection renders at that time.

## Required surface (product-file patch, no new file)

`files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base `files/SubtitleSidecarSession.base.swift`, `36be3092`, 199 lines; patched sha256 `162e20a3e8f80aff589ba8cdf9f2d75fee6a2964ff43579f48157a6d0a17f2cf`, 265 lines). It adds:

1. `public enum SubtitleCueSampleRefusal: Equatable, Sendable, CustomStringConvertible` with the six cases above;
2. `public enum SubtitleSidecarSampleAnswer: Equatable, Sendable` with `.delivered`, `.steady`, `.refused`, and `batch` / `refusal` accessors;
3. `sample(...)` returning the answer, marked `@discardableResult`, taking the sidecar path's answer from `producer.sampleOutcome`.

Nothing else changes; 1ns-305's remembered clock, 1ns-301's `cueSampleCounters` and 1ns-303v2's `discovery` and `.unreadable` answers are untouched.

## The consumer (rule 50/52)

`call site: the host's clock tick (public API); the emit closure feeds the renderer`. This is a **product-file patch**, not a new file.

## Tests

`files/SAMPLE-tests.swift` (sha256 `1f8f22f64cbe0feb7e1cbf20b8c4011eb3f482e7305ec48bc5eedeed4018d045`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: nothing loaded is refused by name and emits nothing; a sample inside the cue delivers a batch and emits it; a quiet frame is steady and emits nothing more; another session's clock is refused with the session it saw; a stale generation is refused with expected and actual; a NaN clock is refused and emits nothing; a closed session is refused by name; an embedded-only session accepts the clock and answers steady; the answer is `.delivered` exactly when the emit closure received a batch; the delivered batch is the batch the closure received; a stale generation emits nothing; a non-finite clock emits nothing.

The test builds its own temporary directories and passes a stub loader, so it needs no fixtures.

## Base

**The base arm is compile-blocked, and that is stated at the top of this card.** The support file was attempted and cannot be built: `SubtitleCueSampleRefusal` and `SubtitleSidecarSampleAnswer` compile, but an answer-returning `sample(...)` beside the base's `Void`-returning one makes the call ambiguous, 28 errors, so the base arm cannot build without a product-file change. This card therefore does not claim a red base arm at all; its evidence is the patched run. `SubtitleSidecarSession`, `SubtitleSidecarSelection`, `SubtitleSidecarRefusal`, `SubtitleCueBatch` and `SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC SAMPLE-tests.swift -o .build/304v2-tests
LD_LIBRARY_PATH=.build ./.build/304v2-tests
```

A/B required: **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. The A arm is compile-blocked as stated at the top; do not substitute a product-file change to make it build. Report the environment, the build exit code, the run exit code and the verbatim count line.
