# 1ns-286 - an inverted cue is a named refusal, not an empty membership test

Block dia-20261212-0245. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleCue.swift` sha256 `e17bdc5004041b291bb4dabe44631524af285c52904e270ccd46b681bd85ec8e` (32 lines) - **the current file, not the stale base the 234-236 cards carry**.

## Why this row

`SubtitleCue.contains(seconds:)` answers `false` for an inverted cue at **every** instant, which is the same answer it gives for an instant outside a healthy cue. The file's own comment says it: "inverted cues hold nothing". A parser that produced `start > end` is a fault, and the module currently reports it as a cue that simply never shows. Two different facts, one signal - the shape this desk has been closing all night.

## The rule this card pins

**A window that is not a window is refused by name.** `window` returns the interval once it has been shown to be one, and refuses with `.inverted(start:end:)` or `.nonFinite(start:end:)` otherwise. Non-finite bounds get their own case because they make every comparison false for a different reason than an inversion does. A **zero-length** cue is not an inversion: `start == end` is a real (empty) window and is accepted, so the card does not quietly widen the refusal.

`contains(seconds:)` is **not changed** - the presenter hook may rely on it - so S10 pins the very fact that motivates the card: `contains` stays `false` where `window` refuses, and the two answers are now separable.

## Required surface (product-file patch, no new file)

`files/SubtitleCue.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleCue.swift` (base `files/SubtitleCue.base.swift`, `e17bdc50`, 32 lines; patched `d847546a8e8184f0b9725a5b9b2cd46ac305239babb4604ee59240d66d1f6e5d`). It adds:
- `public var window: Result<CueWindow, CueWindowRefusal>` on `SubtitleCue`;
- `public struct CueWindow` with `durationSeconds` and its own `contains(seconds:)`;
- `public enum CueWindowRefusal` with `.inverted(start:end:)` and `.nonFinite(start:end:)`, both described in words.

## The consumer (rule 50/52)

`call site: SubtitleCue.swift:29 (consumer: `contains(seconds:)`, the membership test the presenter hook calls) and SubtitleCue.swift:29 (producer: the same half-open interval, now readable as a value)`.

## Tests

`files/CUEWINDOW-tests.swift`, **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: a healthy cue has a window; an inverted cue is refused; the refusal names the inversion; a zero-length cue is still a window; an infinite bound is refused as non-finite; a NaN bound is refused; the window knows its duration; the window and the cue agree on membership; the end instant stays outside; `contains` stays false where `window` refuses; the two states never collapse.

## Base

**Base red by construction: at least one diagnostic** (`CueWindow`, `CueWindowRefusal` and `window` do not exist at the base). Its text is whatever the run prints - no packet in this chain predicts diagnostic text. `SubtitleCue`, `contains(seconds:)` and `text` exist at the base and must not appear as missing.

## Run

**The recipe is settled (gorav architect, 2026-12-12 03:57): four archives, and `GorAVSubtitles` is the fourth.** `Package.swift` declares it with 17 sources, no file under `Sources/GorAVSubtitles` imports `GorAVCore`, and it is already inside `GorAVPlaybackCore`'s dependency closure (146 files, 17 of them `GorAVSubtitles`).

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVSubtitles -o .build/libGorAVSubtitles.so -I .build -L .build -lGorAVCore $XCC Sources/GorAVSubtitles/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit -lGorAVSubtitles $XCC Sources/GorAVPlaybackCore/*.swift

swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVSubtitles -lGorAVNativeProbeKit -lGorAVCore $XCC CUEWINDOW-tests.swift -o .build/286-tests
LD_LIBRARY_PATH=.build ./.build/286-tests
```

The minimal form `-lGorAVSubtitles` alone is already proven on this line (`QUEUE-1NS.md:342`); the four-archive form above is what the architect settled on.

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: SubtitleCue.swift:29`, `call site: SubtitleCue.swift:29`. No policy row (rule 53).
