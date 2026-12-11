# in2-192 v2 - the configured gamut value becomes a `GamutMode`, and the plan carries it

Block dia-20261212-0040. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7` **plus in2-191 v2** (`5f3628d8`).

**Converted form of in2-192**, same reason as 191: the original added `GamutSelection.swift` beside the tree, and a new file alone is never LANDED (rule 52). This is a **product-file patch** to `ColorStage.swift` with its consumer named below.

## Why this row

`DisplayTarget.gamut: GamutMode` (`ColorStage.swift:78`, two cases) is set by the caller and defaults to `.perceptual`; `ColorStage.plan` copies it into `ToneMapPlan` at **`:197`** (`gamut: target.gamut`), which is the value the presenter's uniform packing reads. Nothing turns a configured gamut string into that field: the two spellings live in two vocabularies (`relative` in the profile, `relativeColorimetric` in the module) and neither has a reader.

## The rule this card pins

**An absent or empty value keeps the caller's default; `auto` is refused by name; both spellings of the second mode are the same mode; case is preserved.** `auto` is not "nothing configured": the player negotiated it, and answering `perceptual` would report a choice nobody made. Two spellings are accepted because two sources produce them, and refusing either would make one caller guess at the other's vocabulary.

**Spelling trap, carried from in2-191:** in an optional position `.none` is `Optional.none`. `GamutMode` has no `none` case today so the trap cannot bite, but a future `none` case would make `gamut: .none` mean "keep the default" - the card records it so the day it happens costs nothing.

## Required surface (patch, not a new file)

`files/ColorStage.patched.swift` replaces `Sources/GorAVPlaybackCore/ColorStage.swift` (base = **191's patched file**, `files/ColorStage.191-baseline.swift`, sha256 `5f3628d81dd6219013ff1a610540a20e353187dd3742282b2fdc8802146c4232`, 156 lines; this card's output is `73dfffea67c193189111dfdeb688608957c7a5e2f32aaa001e9ca14da2ab2ba7`, 200 lines). It adds, after `GamutMode`:

1. `public enum GamutSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly `.auto` and `.unknownToken(String)`, both described in words a caller can act on.
2. `public extension GamutMode { static func select(configured value: String?) -> Result<GamutMode?, GamutSelectionRefusal> }` - nil/empty → `.success(nil)`; `auto` → `.failure(.auto)`; `perceptual` → itself; `relative` and `relativeColorimetric` → `.relativeColorimetric`; anything else → `.failure(.unknownToken(token))`. Whitespace trimmed, case preserved.

44 added lines, nothing else changed.

## The consumer (rule 50/52)

`call site: ColorStage.swift:197 (consumer: `gamut: target.gamut` in the ToneMapPlan the presenter packs) and ColorStage.swift:78 (producer: the `gamut` field)`.

S10 proves the selected mode reaches the plan.

## Tests

`files/GAMUT-tests.swift`, **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`: absent keeps the default; empty keeps it; `auto` refused by name; `perceptual`; `relative`; `relativeColorimetric`; wrong case refused as passed; unknown token named; whitespace trimmed; the mode reaches the plan; `auto` and absent are different answers.

## Base

Base is 191's patched file: **red with one diagnostic**, `type 'GamutMode' has no member 'select'` (and `cannot find 'GamutSelectionRefusal' in scope` may or may not appear - the compiler stops at the first member error, measured on 191). `GamutMode`, `DisplayTarget` and `ColorStage` exist at the base and must not appear as missing.

## Run

Standing three-module recipe (rule 42) with 191's file in place, then:

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC GAMUT-tests.swift -o .build/192-tests
LD_LIBRARY_PATH=.build ./.build/192-tests
```

## Definition of done

`PACKAGED: compiled, 11 checks pass` with the log; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: ColorStage.swift:78`, `call site: ColorStage.swift:197`. No policy row (rule 53: patch to a listed file).
