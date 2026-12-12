# 1ns-234 v2 - mpv's `sub-pos` percentage becomes the normalized position `propose` takes, once

Block dia-20261212-0255. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleTypography.swift` sha256 `937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b` (219 lines) - **the current file**; the original 234 carried `493e4434`-era bases and could not apply.

## Why this row

Two vocabularies for one number. mpv speaks **percent of the screen height** for `sub-pos` (0 = top, 100 = bottom); `SubtitlePositionBounds.propose(safe:block:position:)` at `:168` speaks a **fraction of the available travel** and refuses anything outside `0...1` with `.invalidPosition`. Nothing converts between them, so every caller re-derives the division and each of them gets the edges wrong in its own way.

## The rule this card pins

**Convert once, and refuse outside the band instead of clamping.** A clamp puts the subtitle somewhere the user did not ask for and reports it as their choice. Both edges are inside: `0` is exactly `0.0`, `100` is exactly `1.0`; one step past either is a named refusal carrying the value. An absent or blank value is `nil` - the caller keeps its own default - and that is a different answer from a refusal.

## Required surface (product-file patch, no new file)

`files/SubtitleTypography.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleTypography.swift` (base `files/SubtitleTypography.base.swift`, `937c3bce`, 219 lines; patched `c96687f8443fbeee232bfa3c62d52c34609b9221bbbbbbcbb898e532f9df6364`, 257 lines). Inside `SubtitlePositionBounds` it adds:

1. `public enum PositionRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly `.notANumber(String)` and `.outOfRange(Double)`, both described so a caller can act on them.
2. `public static func normalized(configuredPercent value: String?) -> Result<Double?, PositionRefusal>` - nil/blank → `.success(nil)`; a finite number in `0...100` → `percent / 100`; a non-number → `.failure(.notANumber(token))`; outside the band → `.failure(.outOfRange(percent))`. Whitespace trimmed, case irrelevant because it is a number.

38 added lines, nothing else changed.

## The consumer (rule 50/52)

`call site: SubtitleTypography.swift:168 (consumer: `SubtitlePositionBounds.propose(safe:block:position:)`, which refuses a position outside 0...1 with `.invalidPosition`)`.

S9 proves the converted value is one `propose` accepts; S11 proves both edges are accepted by it; S10 proves a refusal produces no position at all.

## Tests

The test file is `files/POSITION-tests.swift`, sha256 `8227be5c9120f85d9499a9fefa0e91ad33d72ac93cd91bce7aeee4b60ce21a51`.

`files/POSITION-tests.swift` (sha256 ``), **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: absent keeps the default; blank keeps it; `0`% is `0.0`; `100`% is `1.0`; `50`% is `0.5`; `-1`% refused; `101`% refused; a non-number refused and named; the converted value is one `propose` accepts; a refused value yields no position; both edges are positions `propose` accepts.

## Base

**Base red by construction: at least one diagnostic** (`normalized`, `PositionRefusal` do not exist at the base). Its text is whatever the run prints - no packet in this chain predicts diagnostic text. `SubtitlePositionBounds`, `propose`, `SafeRectangle`, `SubtitleBlockRect` and `PlacementRefusal` exist at the base and must not appear as missing.

## Run

**The recipe is settled (gorav architect, 2026-12-12 03:57): four archives, and `GorAVSubtitles` is the fourth.** `Package.swift` declares it with 17 sources, no file under `Sources/GorAVSubtitles` imports `GorAVCore`, and it is already inside `GorAVPlaybackCore`'s dependency closure (146 files, 17 of them `GorAVSubtitles`).

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVSubtitles -o .build/libGorAVSubtitles.so -I .build -L .build -lGorAVCore $XCC Sources/GorAVSubtitles/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit -lGorAVSubtitles $XCC Sources/GorAVPlaybackCore/*.swift

swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVSubtitles -lGorAVNativeProbeKit -lGorAVCore $XCC POSITION-tests.swift -o .build/234-tests
LD_LIBRARY_PATH=.build ./.build/234-tests
```

The minimal form `-lGorAVSubtitles` alone is already proven on this line (`QUEUE-1NS.md:342`); the four-archive form above is what the architect settled on.

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: SubtitleTypography.swift:168`, `call site: SubtitleTypography.swift:168`. No policy row (rule 53).
