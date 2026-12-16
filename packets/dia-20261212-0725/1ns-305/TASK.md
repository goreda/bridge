# 1ns-305 - a clock given before anything is loaded is accepted and remembered

Block dia-20261212-0725. Module: GorAVSubtitles. Size M1. Base pin: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` as 1ns-303v2 left it, sha256 `9f8c6ddec9eae3dc4e6d5e311f53441b4e4fbb7fc052af9dec756d6f44c37696` (194 lines). **Chains on 1ns-303v2 landing first** (patch 373), which chains on 1ns-301 and 1ns-302.

## Why this row - a product fault, not a diagnostic gap

`SubtitleSidecarSession.sample` guarded on `sourcePath != nil || !embeddedActive.isEmpty` **before** it remembered the clock:

```
guard !closed, sourcePath != nil || !embeddedActive.isEmpty, session == self.session,
      generation == producer.generation, filmTime.isFinite else { return }
self.filmTime = filmTime
```

So a session with no sidecar loaded yet never remembered a film time at all. `select()` renders by calling `sampleLastTime()`, which needs `filmTime`, and with `filmTime == nil` it does nothing. What this patch changes is the acceptance itself: the session holds its own clock from the first sample, before any source is loaded. It does not change what a selection renders - a source arrives only through `replaceSource`, which clears the clock by design (B11), so a selection after a source change still waits for a new sample, and this card claims nothing there.

The second half is the same fault seen from the other side: a host whose clock is broken keeps calling `sample` and gets nothing back, so the last rendered cue stays on screen. The remembered clock is what lets the next accepted sample inside the same source render at a real time; this card pins the recording of that clock, not a change to the render path.

## The rule this card pins

**The clock is remembered as soon as it is this session's own finite clock at the current generation.** `sample` keeps every refusal it had - a closed session, another session's clock, a non-finite clock and a stale generation are all still dropped, and none of them is remembered - but the "nothing loaded" condition no longer stops the clock from being remembered. A session with nothing loaded still samples nothing and still emits nothing; it simply remembers the time it was given.

Acceptance: with nothing loaded, one `sample` at t is accepted and the session holds t as its clock. Rendering at t is not the acceptance criterion here: a source arrives only through `replaceSource`, which clears the clock by design (B11), so what this card pins is the acceptance itself.

## Required surface (product-file patch, no new file)

`files/SubtitleSidecarSession.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleSidecarSession.swift` (base `files/SubtitleSidecarSession.base.swift`, `9f8c6dde`, 194 lines; patched sha256 `36be30926f7dd8c031ce04b4ea9816b26b06b10f17914e1c62a185d8d98a6a7a`, 199 lines). One function changes: `sample` reorders its guards to `closed` / same session / finite clock / current generation and then remembers the clock before the emit path. Everything else - `expireEmbedded`, `sampleLastTime`, `select`, `replaceSource`, `seekBegan`, the discovery answer, the counters - is untouched.

## The consumer (rule 50/52)

`call site: the host's clock tick and its subtitle selection (public API); the emit closure feeds the renderer`. This is a **product-file patch**, not a new file.

## Tests

`files/REMEMBER-tests.v3-generation.swift` (sha256 `a7299907534f9c6b1dc8876de9cab6987cc9e5cad28c5a6b06bdf79df5773ff9`, 8,883 B, 179 lines, the same version in both arms), **twelve** checks executed: **B arm `ALL_CHECKS_PASS n=12`, exit 0; A arm `FAILURES=1`, exit 1, red on B1 alone.** The counts are appearance counts, not batch counts, because `replaceSource` and `close` each deliver one reset batch. `files/REMEMBER-tests.v2.swift` (`e9916701`) and `files/REMEMBER-tests.swift` (`0926a42e`) stay in the packet as history and are not run.

The test builds its own temporary directories and passes a stub loader, so it needs no fixtures.

## Base

**The base compiles; the red is one check.** Measured with the v3 runner: patched arm 12 of 12, base arm red on B1 alone - `a clock given with nothing loaded is accepted and remembered` - because the base's `sample` refuses that clock and leaves the stored value nil. No failure in either arm is a compile error. Two earlier runners are recorded here so the numbers are read correctly: the first cut counted batches instead of appearances and printed nine identical failures on both arms, and v2 passed the silence checks (B2, B6, B7, B12) through stale-generation rejection - every `sample` call now passes `sN.generation`, so those checks pass because the rule holds, not because the generation was stale. B5 keeps `generation: 0` on purpose, since a stale generation is the thing it tests.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC REMEMBER-tests.v3-generation.swift -o .build/305-tests
LD_LIBRARY_PATH=.build ./.build/305-tests
```

A/B required: **A** the base file in place builds and the test prints a failure (B1) with no `ALL_CHECKS_PASS`; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line from each run.
