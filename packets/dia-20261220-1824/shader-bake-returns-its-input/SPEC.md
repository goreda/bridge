# shader-bake-returns-its-input

Project: gor. Kind: measure.

One claim: the shader bake has one failure mode and it is silent. `PhotonSharpShaderGenerator.swift:717` declares
`public static func bake(_ content: String) -> String` - not `throws`, not optional - and `:720` reads
`guard let re = try? NSRegularExpression(pattern: pattern) else { return content }`, so a pattern that cannot compile returns
the caller's own string unchanged. `emitGLSL` at `:728-737` then emits that unchanged text as the shader for both routes, and
the only `#error` it can produce is the `//!COMPUTE` guard at `:732`, which is a different condition.

| what | value |
| --- | --- |
| the entry point | `:717` `public static func bake(_ content: String) -> String {` |
| the pattern | `:718` a raw-string literal |
| the refusal | `:720` `else { return content }` |
| a flag, counter or error carried by the refusal | 0 (lines `:717-723`) |
| `bake` in `emitGLSL` | 1 call at `:729`, its result used for both routes (`:734`, `:735`) |

The question: when the rewrite cannot run, what distinguishes a baked shader from one returned as it came, for a caller of
this public API or for the witness that covers its contract?

## What this card does not say

It does not say the pattern is invalid: `:718` is a compile-time literal and the desk has not compiled it, so the refusal
may be unreachable in practice. It does not ask for a new error type, and it does not claim any shipped shader is wrong. It
reports that the refusal path returns the input, that nothing beside the return records it, and that the API's own signature
gives a caller no way to ask.

The scope is desk-read: the file ships whole (738 lines) at `4b651d8d`, with the whole-file sha256 in `files/pins.tsv`.
Reverse arms in `files/arms.tsv`: `arm1` returns an empty string at the refusal, `arm2` records the refusal in a flag.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
