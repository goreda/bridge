# in2-193 v3 - the configured saturation, bound to the module's own selection

Block dia-20261212-0055. Module: GorAVPlaybackCore. Size M1. Base pin: gorav delivery `03220478`, `ColorStage.swift` `73dfffea` (200 lines), `StageGeometry.swift` `dc2a3b5d` (382 lines, delivery end `593298b4`).

## Why this version exists

v2 declared its own `SaturationSelection` and its own refusal. The compile check came back red: `ColorStage.swift:50:13: invalid redeclaration of 'SaturationSelection'`, then `StageGeometry.swift:203:61: 'SaturationSelection' is ambiguous for type lookup`. **The type already exists in the tree** - `public struct SaturationSelection` at `StageGeometry.swift:177`, `selectSaturation` at `:203`, `SaturationRefusal` at `:184` - brought by the merged HDR StageGeometry card.

So this card **declares nothing**. Its whole job is the `ColorStage` side: bind the configured value to the factor `DisplayTarget.saturation` takes, through the module's own `selectSaturation`, so `ColorStage.plan`'s consumer at `:236` gets a value the module's own band already accepts.

## The rule this card pins

**No configured value (or a blank one) is `nil`** - the caller keeps the plan default of `1.0`, and that is a different answer from a refusal. **A refusal travels unchanged**: `-101` and `101` are `.outOfBand(reported:)` carrying the string that was read, never a clamp, because a clamp hands the presenter a factor nobody asked for. **The conversion happens once**, inside `selectSaturation`; this seam only maps `.empty` to `nil` and passes everything else through, so the two cannot drift.

## Required surface (patch, not a new file)

`files/ColorStage.patched.swift` replaces `Sources/GorAVPlaybackCore/ColorStage.swift` (base `files/ColorStage.192-baseline.swift`, sha256 `73dfffea67c193189111dfdeb688608957c7a5e2f32aaa001e9ca14da2ab2ba7`, 200 lines; this card's output sha256 `76d4206fc69feff11cc74c52846e42fd0381da610dbf9305453483079c41ef75`, 226 lines). It appends one extension:

`public extension ColorStage { static func saturationFactor(configured: String?) -> Result<Double?, SaturationRefusal> }` - `.success(selection.factor)` on success, `.success(nil)` for `.empty`, every other refusal unchanged.

26 added lines. **No type, no enum, no refusal of its own.**

## The consumer (rule 50/52)

`call site: ColorStage.swift:236 (consumer: `saturation: target.saturation` in the plan the presenter packs) and ColorStage.swift:47 (the `0...2` guard the factor must satisfy)`; the selection itself is `StageGeometry.swift:203`.

S10 proves the factor reaches the plan; S11 proves the seam and `selectSaturation` agree, so nothing is re-derived.

## Tests

`files/SATURATION-tests.swift`, **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: absent keeps the default; blank keeps it; `0`% is `1.0`; `-100`% is `0.0`; `100`% is `2.0`; `-101`% refused with its value; `101`% refused with its value; a non-number refused and named; `-50`% is `0.5`; the factor reaches the plan; the seam and `selectSaturation` agree.

`files/StageGeometry.593298b4.swift` is carried **whole** as the reference the card binds to (sha256 `dc2a3b5d14aea6d35c0bf1227c3c6d0b4754bbf6fa8b6fcffb2fa3c5bd6fb3a4`, 382 lines). It is **not** edited and **not** part of the patch.

## Base

Base = `ColorStage.swift` `73dfffea` with `StageGeometry.swift` `dc2a3b5d` in place. **Diagnostic guidance: no packet predicts the text; the run records it.** Measured on this chain so far: 191 printed `type 'ToneMapCurve' has no member 'select'`, 192 printed `type 'GamutMode' has no member 'select'`, and 193's v2 attempt printed `has no member 'select'` **and** `invalid redeclaration of 'SaturationSelection'`. Expect **at least one** diagnostic on the base; its text is whatever the run prints.

## Run

Standing three-module recipe (rule 42) with `StageGeometry.swift` `dc2a3b5d` and `ColorStage.swift` `73dfffea` in place, then:

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC SATURATION-tests.swift -o .build/193-tests
LD_LIBRARY_PATH=.build ./.build/193-tests
```

## Result, 2026-12-12 01:19 (ops)

- **A base RED, measured:** `SATURATION-tests.swift:19:26` - `ColorStage` has no member `saturationFactor`. The test looks at a member the base does not have, which is what a base run is for.
- **B patched GREEN:** `CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`, no diagnostics.
- **LANDED: delivery `7aadee28`.** `PACKAGED: compiled, 11 checks pass` and `LANDED: 7aadee28, product tree`.

## Definition of done

`PACKAGED: compiled, 11 checks pass` with the log; `LANDED` only when the patched `ColorStage.swift` is in gorav main. LEDGER: `patch: ColorStage.swift:47`, `call site: ColorStage.swift:236`, selection `StageGeometry.swift:203`. No policy row (rule 53).
