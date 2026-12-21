# implement-bake-reports-its-rewrite-count

Project: gorav. Kind: change.
Base: gorav 85b69cc6

**The base, stated plainly.** This card is cut on the 0331-applied generator, not on the product: gorav main is still `85b69cc6`
and its `PhotonSharpShaderGenerator.swift` is byte-identical to the `4b651d8d` snapshot (`1a596d38`), so the `ShaderRefusal`
contract below exists only in the file this packet ships (`bb1c95ab`, 29,357 bytes, 755 lines - `85b69cc6` plus
`implement-shader-bake-refusal.patch`, git apply clean, 29 insertions / 12 deletions). A patch that assumes this file is in the
product would be wrong; the patch this card asks for is applicable to the file in `files/slices/`.

**Which landed card this completes, and which surface it changes.** It completes `implement-shader-bake-refusal` (0331) on the one
failure 0331 does not cover, and it changes no type: `emitGLSL` keeps `Result<String, ShaderRefusal>` exactly as 0331 delivers it,
and `bake` keeps `Result<String, ShaderRefusal>`. There is no second enum and no new refusal type - the count rides inside
`ShaderRefusal` as one more case.

The ask, from the desk's own read of that file (04:49 +0300): `bake` rewrites the `PHOTON_SHARP_AMOUNT_CEIL` define by pattern
(`:713`) and never asks how many rewrites it made. `:733` answers `.success(...)` whatever the match count was, so a template with
no such define - or two of them - comes back as a success carrying text that was never baked.

| what | value |
| --- | --- |
| the refusal type | `:708` `ShaderRefusal`, cases `:709` `rewriteUnavailable` and `:710` `unexpectedComputeMarker(String)` |
| the pattern | `:713` `#define PHOTON_SHARP_AMOUNT_CEIL\s+-?[0-9.]+` |
| the public bake | `:724` `-> Result<String, ShaderRefusal>` |
| the internal seam | `:729` `bake(_:pattern:)` |
| a pattern that cannot be built | `:731` `.failure(.rewriteUnavailable)` |
| the rewrite | `:733` `.success(re.stringByReplacingMatches(...))` - no count |
| the public emitGLSL | `:739` `-> Result<String, ShaderRefusal>` |
| the compute refusal | `:747` `.failure(.unexpectedComputeMarker("#error unexpected //!COMPUTE in main template"))` |
| the success paths | `:750` `.success(main)`, `:751` `.success(main + phase2)` |

The scan scope, named: this one file, 755 lines, as shipped in `files/slices/`. The desk searched it for a rewrite count
(`numberOfMatches`) and for any refusal case naming one: none. Nothing outside this file was searched; `emitGLSL`'s callers and the
runtime that writes the emitted shader are NOT_RUN on this side.

## What the change must do

1. The bake counts its rewrites and a count other than one is a refusal: `ShaderRefusal` gains exactly one case for it, carrying
   the count it saw, and `bake` answers `.failure` with that case instead of `.success` when the template does not carry exactly
   one `PHOTON_SHARP_AMOUNT_CEIL` line.
2. Both routes carry it: `emitGLSL(.main)` and `.temporal` propagate the count refusal, and no shader text reaches a caller when
   the count is not one.
3. No type changes: `bake` and `emitGLSL` keep `Result<String, ShaderRefusal>`, the public `bake(_:)` stays default-only over the
   internal seam, and there is no second enum.

## What it must not break

The two existing cases keep their meanings and their payloads: `rewriteUnavailable` for a pattern that cannot be built (`:731`)
and `unexpectedComputeMarker` carrying the exact text `#error unexpected //!COMPUTE in main template` (`:747`); the shipped
template still bakes byte-identically and answers success, with `.temporal` equal to `.main` plus `phase2`; the pattern at `:713`
and the replacement text at `:730` are unchanged; and the compute check still runs on the common base, not on phase two (`:745`).

Acceptance is measurable in three parts: the shipped template answers success with byte-identical output on both routes, and
`.temporal` is `.main` plus `phase2`; a template carrying no define and one carrying two answer `.failure` with the count case
carrying 0 and 2 respectively, on both routes, and return no shader text; and the two existing refusal cases behave exactly as
they do today, `emitGLSL`'s and `bake`'s signatures are unchanged, and `ShaderRefusal` gains one case and no more.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the file shipped at `bb1c95ab` (gorav `85b69cc6` plus the 0331 patch), the acceptance tests named above, and one LEDGER row.
