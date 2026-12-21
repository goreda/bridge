# implement-bake-reports-its-rewrite-count

Project: gorav. Kind: change.
Base: gorav 85b69cc6

**Which landed card this completes, and which surface it changes.** It completes `implement-shader-bake-refusal` (0331), which
covers one failure of `bake` - a pattern that cannot be built - and it does not touch what 0331 and
`implement-emitglsl-typed-refusal` (0417) already change: the compute-marker refusal and `emitGLSL`'s result type stay exactly as
those cards leave them. This card changes `bake`'s result surface for the other failure: the pattern builds and rewrites nothing.
If a 0331 patch is applied first, this card adds a case to that result; if not, it carries the case it needs.

The ask, from the desk's own read of gorav main `85b69cc6` (04:45 +0300), in the shader/bake family: `bake` rewrites the
`PHOTON_SHARP_AMOUNT_CEIL` define by pattern and never asks how many rewrites it made. `stringByReplacingMatches` answers a
String, so a template that carries no such define - or two of them - comes back looking baked, and the only guard in the path is
the `//!COMPUTE` check at `:732`.

| what | value |
| --- | --- |
| the bake's return type | `:717` `-> String` |
| the pattern | `:718` `#define PHOTON_SHARP_AMOUNT_CEIL\s+-?[0-9.]+` |
| the failed-pattern path | `:720` returns its own input |
| the replacement | `:722` `stringByReplacingMatches(...)` |
| rewrites counted | none - `numberOfMatches` appears nowhere in `:717-723` |
| the one caller inside the file | `:729` `let main = bake(shaderTemplate)` |

The scan scope, named: this one file, `PhotonSharpShaderGenerator.swift`, 738 lines at `85b69cc6` (byte-identical to the
`4b651d8d` snapshot). The desk searched the bake path (`:717-723`) for a rewrite count: none. Nothing outside this file was
searched; `emitGLSL`'s callers and the runtime that writes the emitted shader are NOT_RUN on this side.

## What the change must do

1. `bake` reports how many defines it rewrote, in its result, so a caller can tell a bake that rewrote one define from a bake
   that rewrote none.
2. A template that does not carry exactly one `PHOTON_SHARP_AMOUNT_CEIL` line is a refusal, not a pass-through: the input is
   never returned as if it were baked.
3. Both routes carry that refusal - `emitGLSL(.main)` and `.temporal` - and a rewrite count other than one never reaches a caller
   as success.

## What it must not break

For the shipped template the output is byte-identical to today's and the count is one; the `//!COMPUTE` refusal keeps its exact
`#error` text and its place before either route returns (`:732`); `phase2` still appends only on the temporal route (`:735`); the
pattern and the replacement text at `:719` are unchanged; and `emitGLSL`'s result type is whatever 0417 leaves it as - this card
does not change it.

Acceptance is measurable in three parts: a template carrying one define bakes byte-identically to today's output and reports a
count of one; a template carrying no define, and a template carrying two, are refused rather than returned, on both routes; and the
shipped template's `emitGLSL(.main)` output and `emitGLSL(.temporal) == emitGLSL(.main) + phase2` are byte-identical to today's.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `85b69cc6`, the acceptance tests named above, and one LEDGER row.
