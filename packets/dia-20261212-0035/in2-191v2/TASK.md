# in2-191 v2 - the configured `tone-mapping` string becomes a curve, and the plan records it

Block dia-20261212-0035. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7` (the playback/render export, 120 files).

**This is the converted form of in2-191.** The original card added a new file `ToneMappingSelection.swift` beside the tree; under rule 52 a new file alone is never LANDED, and the card was 34 hours old with no return. It is now a **product-file patch** to `Sources/GorAVPlaybackCore/ColorStage.swift` with its consumer named below.

## Why this row

`DisplayTarget` carries `curveOverride: ToneMapCurve?` (`ColorStage.swift:44`) and `ColorStage.plan` reads it at **`:88`**, recording `curve-override:<rawValue>` in the plan's receipts. Nothing turns mpv's configured `tone-mapping=` string into that value: `curveID` had no caller in the export, and `tone-mapping=` had zero hits. So a configured curve is either nil or picked by hand.

## The rule this card pins

**An absent value and `auto` mean "the policy decides", and they are `nil`. `none` is a curve, and it is a different answer from `nil`.** Conflating them is how a configured `none` silently becomes "let the policy pick mobius", which is a claim about the user's config that the user did not make. The tokens are mpv's own and they are lower case: `Mobius` is refused with its token, not folded, because a config the player would not honour must not be reported as honoured.

## Required surface (patch, not a new file)

`files/ColorStage.patched.swift` replaces `Sources/GorAVPlaybackCore/ColorStage.swift` (base sha256 `daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081`, 119 lines). It adds, after `ToneMapCurve`:

1. `public enum ToneMapSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly `.unknownToken(String)`, whose `description` names the token and the expected set.
2. `public extension ToneMapCurve { static func select(configured value: String?) -> Result<ToneMapCurve?, ToneMapSelectionRefusal> }` - `nil`/empty/`auto` → `.success(nil)`; a raw value → `.success(curve)`; anything else → `.failure(.unknownToken(token))`. Surrounding whitespace is trimmed; case is not.

Nothing else in the file changes. 37 added lines.

## The consumer (rule 50/52)

`call site: ColorStage.swift:88 (consumer: `if let o = target.curveOverride` in `ColorStage.plan`) and ColorStage.swift:44 (producer: the `curveOverride` field the reading fills)`.

S10 and S11 prove the value reaches that line: the plan's `curve` equals the selected curve and its receipts carry `curve-override:hable` / `curve-override:none`.

**S11 carries a spelling trap that cost this card one red run (v3, 2026-12-12 00:50).** In an optional position `.none` is `Optional.none`, not `ToneMapCurve.none`: `curveOverride: .none` means **nil**, which is policy-selection, the exact opposite of a configured `none`. The first version of this test wrote the shorthand and asserted the opposite of what it built, so the run failed at S11 while the product was correct. The test now spells `ToneMapCurve.none` and pins the trap in the same check by asserting that the shorthand is nil. **The product is unchanged** - a `ToneMapCurve?` field cannot stop a caller writing `.none`, so the card documents it instead of pretending it away.

## Tests

`files/CURVE-tests.swift`, **eleven** checks executed (fourteen `check` call sites, two of them in `if`/`else` branches), no loop, run must print `ALL_CHECKS_PASS n=11`: absent → policy; empty → policy; `auto` → policy; `mobius`; `none` as a curve; every case round-trips; wrong case refused with its token; unknown token named in the refusal; whitespace trimmed; the selected curve reaches the plan receipt; a configured `none` stays `none`.

## Base

`5d90e4a7` with `ToneMapSelectionRefusal` and `ToneMapCurve.select` absent. **Base red, measured by ops 2026-12-12 00:35 (this is the measurement, not a prediction):** one diagnostic, `CURVE-tests.swift:17:28: type 'ToneMapCurve' has no member 'select'`. `DisplayTarget`, `ToneMapCurve` and `ColorStage` exist at the base and did not appear as missing. **This card predicted two diagnostics and got one** - the second (`cannot find 'ToneMapSelectionRefusal' in scope`) never appeared, most likely because the compiler stops at the first member error in that expression. One diagnostic is enough to prove the base does not carry the reading; the packet now expects one, not two.

## Run

Standing recipe (rule 42), three modules then the test target in the same module:

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit $XCC Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC CURVE-tests.swift -o .build/191-tests
LD_LIBRARY_PATH=.build ./.build/191-tests
```

## Result, 2026-12-12 00:35 (ops)

- base `daf6de8a`: **red**, one diagnostic as above.
- patched `5f3628d8`: **`CARD_COMPILE_OK GorAVPlaybackCore ALL_CHECKS_PASS n=11`**, no diagnostics.
- `PACKAGED: compiled, 11 checks pass`. Not `LANDED`: the patched file is not in gorav main yet.

## Definition of done

`PACKAGED: compiled, 11 checks pass` with the run log, and `LANDED: <commit>, product tree` only when the patched `ColorStage.swift` is in gorav main. LEDGER line carries `patch: ColorStage.swift:44` and `call site: ColorStage.swift:88`.

No policy row is needed: this is a patch to a file the policy already lists (rule 53).
