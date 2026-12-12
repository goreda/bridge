# 1ns-305 - a subtitle selected while the clock is not advancing renders at the clock already given

Block dia-20261212-0725. Module: GorAVSubtitles. Size M1. Base pin: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` as 1ns-303v2 left it, sha256 `9f8c6ddec9eae3dc4e6d5e311f53441b4e4fbb7fc052af9dec756d6f44c37696` (194 lines). **Chains on 1ns-303v2 landing first** (patch 373), which chains on 1ns-301 and 1ns-302.

## Why this row - a product fault, not a diagnostic gap

`SubtitleSidecarSession.sample` guarded on `sourcePath != nil || !embeddedActive.isEmpty` **before** it remembered the clock:

```
guard !closed, sourcePath != nil || !embeddedActive.isEmpty, session == self.session,
      generation == producer.generation, filmTime.isFinite else { return }
self.filmTime = filmTime
```

So a session with no sidecar loaded yet never remembered a film time at all. `select()` renders by calling `sampleLastTime()`, which needs `filmTime`; with `filmTime == nil` it does nothing. The result: pick a subtitle while the clock is not advancing - a paused film, or the frames between two ticks - and no cue appears until playback advances and a later sample is accepted. The viewer sees a subtitle choice that does nothing, and nothing anywhere says why.

The second half is the same fault seen from the other side: a host whose clock is broken keeps calling `sample` and gets nothing back, so the last rendered cue stays on screen. The remembered clock is the only thing that lets the next selection or the next accepted sample render at a real time.

## The rule this card pins

**The clock is remembered as soon as it is this session's own finite clock at the current generation.** `sample` keeps every refusal it had - a closed session, another session's clock, a non-finite clock and a stale generation are all still dropped, and none of them is remembered - but the "nothing loaded" condition no longer stops the clock from being remembered. A session with nothing loaded still samples nothing and still emits nothing; it simply remembers the time it was given.

Acceptance: with nothing loaded, one `sample` at t, then `replaceSource` and a selection whose cue covers t, the cue appears in that same selection, with no further sample.

## Required surface (product-file patch, no new file)

`files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base `files/SubtitleSidecarSession.base.swift`, `9f8c6dde`, 194 lines; patched sha256 `36be30926f7dd8c031ce04b4ea9816b26b06b10f17914e1c62a185d8d98a6a7a`, 199 lines). One function changes: `sample` reorders its guards to `closed` / same session / finite clock / current generation and then remembers the clock before the emit path. Everything else - `expireEmbedded`, `sampleLastTime`, `select`, `replaceSource`, `seekBegan`, the discovery answer, the counters - is untouched.

## The consumer (rule 50/52)

`call site: the host's clock tick and its subtitle selection (public API); the emit closure feeds the renderer`. This is a **product-file patch**, not a new file.

## Tests

`files/REMEMBER-tests.swift` (sha256 `0926a42e8bb308227545c0610a8b0cc09ae991ef079efe303c541f617984c2c4`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: a subtitle selected at a remembered clock renders at once (the acceptance criterion); without a clock given first the same flow emits nothing, so the check measures the change; another session's clock is not remembered; a non-finite clock is not remembered; a stale generation's clock is not remembered; a remembered clock outside the cue renders nothing; `seekBegan` clears the remembered clock; a sample inside the cue with a loaded source still emits exactly once; an embedded-only session still expires its cue at the clock; the remembering sample itself emits nothing; `replaceSource` clears the remembered clock; and a closed session remembers nothing.

The test builds its own temporary directories and passes a stub loader, so it needs no fixtures.

## Base

**Base red by construction: at least one diagnostic.** The base compiles, so the red is the test's: B1 and B2 assert the acceptance criterion and the base fails B1 (nothing renders after selection). Its text is whatever the run prints. `SubtitleSidecarSession`, `SubtitleCueBatch`, `SubtitleCueOutput`, `SubtitleController` and `SubtitleTrack` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC REMEMBER-tests.swift -o .build/305-tests
LD_LIBRARY_PATH=.build ./.build/305-tests
```

A/B required: **A** the base file in place builds and the test prints a failure (B1) with no `ALL_CHECKS_PASS`; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line from each run.
