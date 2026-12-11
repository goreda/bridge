# in2-193 v2 - mpv's saturation percentage becomes the module's own factor, once, and a value outside the band is refused

Block dia-20261212-0055. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7` **plus in2-191 v2 and in2-192 v2** (`73dfffea`).

**Converted form of in2-193**, same reason as 191 and 192: the original added `SaturationSelection.swift` beside the tree, and a new file alone is never LANDED (rule 52). This is a **product-file patch** to `ColorStage.swift` with its consumer named below.

## Why this row

Two vocabularies for one number. mpv speaks **percent** (`-100` desaturated, `0` unchanged, `+100` doubled); this module speaks a **factor** `0...2`, validated at `FrameUniformABI.swift:59` and again by `DisplayTarget`'s own guard (`ColorStage.swift:47`, `(0...2).contains(saturation)`). `ColorStage.plan` copies `target.saturation` into the plan at **`:236`**. Nothing converts between the two, so every caller would re-derive `1 + v/100` and each of them would get the edges wrong in its own way.

## The rule this card pins

**Convert once, and refuse outside the band instead of clamping.** A clamp hands the presenter a factor nobody asked for and reports it as the user's: `+130` would silently become `2.0`, which is a decision the config did not make. Both edges are inside: `-100` is exactly `0.0`, `+100` is exactly `2.0`; one step past either is a named refusal carrying the percentage.

Absent or empty is `nil` - the caller keeps the field's own default (`1.0`) and the module does not claim to have been told anything. A measured `0` percent is **not** an absence: it is factor `1.0`, unchanged.

## Required surface (patch, not a new file)

`files/ColorStage.patched.swift` replaces `Sources/GorAVPlaybackCore/ColorStage.swift` (base = **192's patched file**, `files/ColorStage.192-baseline.swift`, sha256 `73dfffea67c193189111dfdeb688608957c7a5e2f32aaa001e9ca14da2ab2ba7`, 200 lines; this card's output is `3572f7e53c1a86dec11531585e64038ccaa3b95a25d94f5ccc0a5e6edad659c6`, 239 lines). It adds, after `GamutMode`'s extension:

1. `public enum SaturationSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly `.notANumber(String)` and `.outOfBand(Double)`, each described so a caller can act on it.
2. `public enum SaturationSelection { public static func select(configuredPercent value: String?) -> Result<Double?, SaturationSelectionRefusal> }` - nil/empty → `.success(nil)`; a finite number → `1 + v/100`, accepted when it lands in `0...2`; a non-number → `.failure(.notANumber(token))`; a number outside the band → `.failure(.outOfBand(percent))`. Whitespace trimmed.

39 added lines, nothing else changed.

## The consumer (rule 50/52)

`call site: ColorStage.swift:236 (consumer: `saturation: target.saturation` in the plan the presenter packs) and ColorStage.swift:47 (the `0...2` guard the value must satisfy)`; `StageGeometry.swift:63` refuses an identity plan when `u.saturation != 1`, which is the same band seen from the other end.

S10 proves the factor reaches the plan; S11 proves a refusal produces no factor at all.

## Tests

`files/SATURATION-tests.swift`, **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: absent keeps the default; empty keeps it; `0`% is `1.0`; `-100`% is `0.0`; `100`% is `2.0`; `-101`% refused; `101`% refused; a non-number refused and named; `-50`% is `0.5`; the factor reaches the plan; a refused value yields no factor. The percentage strings are written without a leading plus so the card does not depend on how `Double(String)` treats a leading sign.

## Base

Base is 192's patched file. **Diagnostic guidance for this chain, corrected 2026-12-12 01:15: no packet predicts the text, the run records it.** Measured so far: 191 printed `type 'ToneMapCurve' has no member 'select'`, 192 printed `type 'GamutMode' has no member 'select'`, and 193's first attempt printed `has no member 'select'` **and** `invalid redeclaration of 'SaturationSelection'` - the type already exists in the tree. So: **at least one diagnostic, and its text is whatever the run prints.** `DisplayTarget`, `ColorStage`, `GamutMode` and `ToneMapCurve` exist at the base and must not appear as missing.

## Run

Standing three-module recipe (rule 42) with 192's file in place, then:

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC SATURATION-tests.swift -o .build/193-tests
LD_LIBRARY_PATH=.build ./.build/193-tests
```

## Definition of done

`PACKAGED: compiled, 11 checks pass` with the log; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: ColorStage.swift:47`, `call site: ColorStage.swift:236`. No policy row (rule 53).
