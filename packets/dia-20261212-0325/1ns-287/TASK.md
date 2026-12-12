# 1ns-287 - the scale adjustment's `nil` becomes three named refusals

Block dia-20261212-0325. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleTypography.swift` sha256 `937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b` (219 lines, the current file).

## Why this row

`SubtitleTypography.adjustedScale(current:delta:reset:)` at `:20` answers `Double?`, and it answers `nil` for **three different faults**: a non-finite input, a target below `minScale` (0.1), a target above `maxScale` (10.0). A caller that shows the user "scale unchanged" cannot say which one happened, and a caller that logs it logs nothing useful. Three facts, one signal - the same shape as the cue window card, in the same file.

## The rule this card pins

**Each fault keeps its own name.** `.nonFinite(current:delta:)`, `.belowMinimum(target:)`, `.aboveMaximum(target:)`, each described in words that name the bound and the value. The accepted path **delegates to `adjustedScale`**, so the reading and the function it replaces can never disagree about what is accepted - S10 asserts that agreement on four inputs.

The range itself is unchanged: `0.1` and `10.0` are inside, `reset` still returns the default, and a non-finite sum is still refused rather than clamped.

## Required surface (product-file patch, no new file)

`files/SubtitleTypography.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleTypography.swift` (base `files/SubtitleTypography.base.swift`, `937c3bce`, 219 lines; patched `0019e4980c3708a6617cb9d24bb6a9bfc45632c744693351255f8f5a09935db5`, 264 lines). Inside `SubtitleTypography` it adds:

1. `public enum ScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible` with the three cases above.
2. `public static func adjustedScaleReading(current:delta:reset:) -> Result<Double, ScaleRefusal>` - names the fault, delegates to `adjustedScale` for the accept path, and keeps a last-resort branch so a future change to `adjustedScale` cannot turn into a silent `nil` here.

45 added lines. `adjustedScale` itself is **not changed**: existing callers keep their behaviour.

## The consumer (rule 50/52)

`call site: SubtitleTypography.swift:30 (consumer: `renderedFontSize(scale:)`, which turns an accepted scale into the point size the presenter renders)` and `:20 (producer: `adjustedScale`, the function whose nil this reading replaces)`.

S11 proves the accepted scale is the one the renderer turns into a point size.

## Tests

`files/SCALE-tests.swift` (sha256 `8921d122dd50660705e9e458f6c606cef2a6da5a4b5d96a77182b36682a1cdfb`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: an add inside the range; reset returns the default; the minimum is inside; the maximum is inside; below the minimum is named; above the maximum is named; a non-finite delta; a NaN current; the refusal says which bound was crossed; the reading agrees with `adjustedScale` where it accepts; the accepted scale renders at the base size.

S5 and S6 compare **ranges**, not literal sums, so binary rounding of `0.2 - 0.5` cannot make the check lie.

## Base

**Base red by construction: at least one diagnostic** (`ScaleRefusal`, `adjustedScaleReading` do not exist at the base). Its text is whatever the run prints. `adjustedScale`, `renderedFontSize`, `defaultScale`, `minScale`, `maxScale` and `baseCueFontSize` exist at the base and must not appear as missing.

## Run

```
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles $XCC SCALE-tests.swift -o .build/287-tests
LD_LIBRARY_PATH=.build ./.build/287-tests
```

`GorAVSubtitles` needs its own recipe line; add `-lGorAVCore` if it depends on it.

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: SubtitleTypography.swift:20`, `call site: SubtitleTypography.swift:30`. No policy row (rule 53).
