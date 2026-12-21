# implement-emitglsl-typed-refusal

Project: gorav. Kind: change.
Base: gorav 85b69cc6

The ask, from the desk's own read of gorav main `85b69cc6` (04:17 +0300), in the shader/bake family: `emitGLSL` answers a
`String`, and its one refusal - a main template that carries a `//!COMPUTE` block - is returned as shader source: the literal
`#error unexpected //!COMPUTE in main template` at `:732`. A caller that writes what it gets to `photon-sharp.glsl` writes a file
that is not a shader, and nothing in the type says so. The one caller in the repo reads the String at
`Sources/photon-sharp-tests/main.swift:29` and `:30`.

**Relation to the 0331 card.** `implement-shader-bake-refusal` (0331) asked for the bake path's refusal and for both routes to
surface it; its delivery is not in gorav main - the generator at `85b69cc6` is byte-identical to the `4b651d8d` snapshot. This
card supersedes 0331 for the `emitGLSL` surface and does not touch `bake`: the patch is cut against the file as shipped. If a
0331 patch is applied first, this card's patch is rebased on it and the generator half is taken from it, so the two never compete
for the same lines.

| what | value |
| --- | --- |
| the return type | `:728` `public static func emitGLSL(route: SharpRoute = .main) -> String {` |
| the refusal returned as text | `:732` `if main.contains("//!COMPUTE") { return "#error unexpected //!COMPUTE in main template" }` |
| the main route | `:734` `case .main: return main` |
| the temporal route | `:735` `case .temporal: return main + phase2` |
| the caller (evidence, not a patch target) | `Sources/photon-sharp-tests/main.swift:29`, `:30` |

The scan scope, named: `PhotonSharpShaderGenerator.swift` whole, 738 lines at `85b69cc6`, and the one caller found by searching
the repository for `emitGLSL` (`Sources/photon-sharp-tests/main.swift`, lines 25-35 shipped). Nothing else was searched; the
runtime that consumes the emitted shader is NOT_RUN on this side.

## What the change must do

1. The compute-marker refusal is a case of a typed result, carrying the exact text `#error unexpected //!COMPUTE in main template`,
   and `emitGLSL` no longer returns shader source on that path.
2. Both routes answer the typed result: a caller that wants the shader text has to ask for the success case, so no caller can
   write a refusal to a file by accident.
3. The caller is the desk's, not this patch's: `Sources/photon-sharp-tests/main.swift:29`/`:30` read a String today and will not
   compile against the new type. That two-line adaptation ships with the desk's own landing, after this patch, and the lab leaves
   those lines exactly as shipped.

## What it must not break

For the shipped template, `emitGLSL(.main)` is byte-identical to today's, `emitGLSL(.temporal)` still equals `emitGLSL(.main) +
phase2`, and the refusal text keeps its exact bytes. `bake` is untouched; `SharpRoute` keeps its two cases; the `//!COMPUTE`
check still runs before either route returns; no new public parameter appears; and the shipped caller lines are not edited by this
patch.

Acceptance is measurable in three parts: a template carrying `//!COMPUTE` makes both routes answer the refusal case, with the
exact `#error` text inside it and no shader source returned; the shipped template's `.main` output and `.temporal == .main +
phase2` are byte-identical to today's; and the generator's public surface answers the typed result on both routes while the caller's two
shipped lines are left untouched for the desk's adaptation.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `85b69cc6`, the acceptance tests named above, and one LEDGER row.
