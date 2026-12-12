# 1ns-233 v2 - mpv's margins become the safe rectangle's inset, once, and a margin that leaves no area is refused

Block dia-20261212-0310. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleTypography.swift` sha256 `937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b` (219 lines) - **the current file**; the original 233 carried a stale base.

## Why this row

mpv's `sub-margin-x` / `sub-margin-y` are distances from the screen edges; the module's placement math speaks a `SafeRectangle`, built by hand at every call site. Nothing applies the margins to it, so every caller subtracts twice and each of them decides on its own what to do when the margins meet.

## The rule this card pins

**Apply the inset once, and refuse a margin that leaves no area.** A margin that meets or crosses is `.noSafeArea(axis:available:)` carrying the axis and what was left, **never a clamp**: a one-pixel safe area is not a safe area, it is a silent substitution, and `SafeRectangle`'s own `width > 0` rule would otherwise turn it into a `nil` that says nothing. A **negative** margin is refused as `.negative(_)` because a margin is a distance from the edge, not a signed adjustment. Absent or blank is `0`, which is the mpv default.

## Required surface (product-file patch, no new file)

`files/SubtitleTypography.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleTypography.swift` (base `files/SubtitleTypography.base.swift`, `937c3bce`, 219 lines; patched `b18778687b63f5fa27be02203723ea3bc1b01fe0da5fd1ffb461090243462f0e`, 270 lines). It adds:

1. `public enum MarginRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.notANumber(String)`, `.negative(String)`, `.noSafeArea(axis: String, available: Double)`, each described in words a caller can act on.
2. `public func insetBy(marginX: String?, marginY: String?) -> Result<SafeRectangle, MarginRefusal>` on `SafeRectangle` - parses each margin (blank/nil = 0), refuses a non-number or a negative, subtracts twice on each axis, and refuses when an axis has nothing left before building the rectangle.

51 added lines, nothing else changed.

## The consumer (rule 50/52)

`call site: SubtitleTypography.swift:168 (consumer: `SubtitlePositionBounds.propose(safe:block:position:)`, which takes the `SafeRectangle` this produces)` and `:91 (producer: `SafeRectangle` itself)`.

S10 proves the inset is a safe rectangle `propose` accepts; S11 proves a refusal yields no rectangle.

## Tests

`files/MARGIN-tests.swift` (sha256 `324f41433f51d83b0dd7b733796cf8e7dcf2c879130ef2916c356c935a408445`), **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: no margins leaves the screen alone; marginX removed from both sides; marginY from top and bottom; both applied once; meeting margins refused with `available: 0`; crossing margins refused with the negative remainder; a negative margin refused; a non-number refused and named; a blank margin is no margin; the inset is a rectangle `propose` accepts; a refusal yields no rectangle.

## Base

**Base red by construction: at least one diagnostic** (`insetBy`, `MarginRefusal` do not exist at the base). Its text is whatever the run prints. `SafeRectangle`, `SubtitleBlockRect`, `SubtitlePositionBounds`, `propose` and `PlacementRefusal` exist at the base and must not appear as missing.

## Run

```
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles $XCC MARGIN-tests.swift -o .build/233-tests
LD_LIBRARY_PATH=.build ./.build/233-tests
```

`GorAVSubtitles` needs its own recipe line (not one of the standing three modules); add `-lGorAVCore` if it depends on it.

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: SubtitleTypography.swift:91`, `call site: SubtitleTypography.swift:168`. No policy row (rule 53).
