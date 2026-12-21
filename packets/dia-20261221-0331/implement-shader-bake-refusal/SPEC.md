# implement-shader-bake-refusal

Project: gorav. Kind: change.
Base: gorav c09103c4

The ask, from the `shader-bake-returns-its-input` return (20 Dec, DISPATCH 849 / placed 226): `bake` at `:717-723` returns a
string, and the guard at `:720` returns its own input when `NSRegularExpression` cannot be constructed - so a bake that never
ran is indistinguishable from a bake that ran and changed nothing. The lab's words: unchanged output alone is not proof of
failure; no regex failure, shader compilation or route behaviour was observed. `emitGLSL` bakes one shared base at `:729`, can
refuse a missing compute marker at `:732`, and appends `phase2` only for the temporal route at `:735`.

| what | value |
| --- | --- |
| the guard that absorbs the failure | `:720` `guard let re = try? ... else { return content }` |
| the bake's return type | `:717` `-> String` |
| the replacement text | `:719` `PhotonSharpShaderGenerator.amountClampMax` |
| the one caller inside the file | `:729` `let main = bake(shaderTemplate)` |
| the refusal that does exist | `:732` the `//!COMPUTE` marker returns `#error unexpected //!COMPUTE in main template` |
| the two routes | `:734` main, `:735` temporal (`main + phase2`) |

The scan scope, named: this one file, `PhotonSharpShaderGenerator.swift`, 738 lines, read at gorav main `c09103c4` and
byte-identical to the `4b651d8d` snapshot the earlier card used (sha256 `1a596d389891e825941971244b29ddeff6e43e2c773294bd3c7fc6ebed5c3d59`). The desk searched the bake path (`:717-737`) for
a refusal type or a `throws` clause: none. Nothing outside this file was searched; callers outside it are NOT_RUN on this side.

## What the change must do

1. A bake whose pattern cannot be constructed is reported as a refusal, not returned as the bake. `bake` stops returning the
   input on that path: the failure is a case the caller must handle, and the input is never a bake result.
2. The refusal is testable without a broken build: `bake` takes its pattern from a seam a test can drive with a pattern that
   cannot compile, so the failure path has a test rather than a comment.
3. Both routes report the refusal: `emitGLSL(.main)` and `emitGLSL(.temporal)` surface it instead of returning a template that
   was never baked, and the `//!COMPUTE` refusal keeps its exact text.

## What it must not break

For the shipped template the output is byte-identical to today's: `bake(shaderTemplate)` returns the same bytes, and
`emitGLSL(.temporal)` still equals `emitGLSL(.main) + phase2`. The replacement text at `:719` keeps the 128.0 clamp through
`amountClampMax`; the `//!COMPUTE` branch at `:732` returns exactly `#error unexpected //!COMPUTE in main template`; the public
signature's meaning (one string in, one bake out) survives as one case of the new return type; and `bake` stays default-only,
with no new public parameter for the pattern.

Acceptance is measurable in three parts: a bake driven with a pattern that cannot compile returns the refusal case and never
the input, for both `emitGLSL` routes; the shipped template's `bake` output and `emitGLSL(.temporal) == emitGLSL(.main) +
phase2` are byte-identical to today's; and the `//!COMPUTE` branch still returns its exact `#error` text.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `c09103c4`, the acceptance tests named above, and one LEDGER row.
