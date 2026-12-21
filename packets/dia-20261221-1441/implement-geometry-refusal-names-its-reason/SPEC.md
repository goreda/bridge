# implement-geometry-refusal-names-its-reason

Project: gorav. Kind: change.
Base: gorav 052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd

The file this card changes is `GorAVMetalPresenter/core/MetalRenderer.swift`, sha256 `b5b2d2d8155af0351ef8ec58edabefc376e405c4d2f72f0736b5dba07fde8aed`, 2806 lines; the patch must apply to exactly those bytes. It also reads `GorAVMetalPresenter/core/StagePass.swift`, sha256 `9d3a46b3644a4bf435a1cb2ea0a8a486e8e1a1272213df837979f9a84fcb3303`, 143 lines, which is not changed.

**Who calls this today (rule 172).** `encode` is called from the renderer's own present path (`MetalRenderer.swift:2143`) and its offscreen readback path (`:2544`), both product paths in the same file; the counters it feeds are public (`public struct RendererCounters`, `:179`). Reachable, so a product change.

**The ask, from the desk's read of the lane snapshot.**

| what | where |
| --- | --- |
| the throw | `StagePass.swift:135` `throw StagePassError.unsupportedParameters` - the only throw in `bindGeometry` |
| the swallow | `MetalRenderer.swift:2268` `} catch { return false }` |
| the present caller | `:2143` `guard encode(...) else { ... countersAdd { $0.presentErrors += 1 }; return .starved }` |
| the readback caller | `:2544` `guard encode(...) else { ... countersAdd { $0.readbackErrors += 1 }; return .failed }` |
| the counters | `RendererCounters` at `:179`, `presentErrors` at `:187`, incremented at five sites; `readbackErrors` at fifteen |

A frame whose stage geometry the shared vertex binding refuses is reported as the same anonymous refusal as a starved lease or a
pipeline that would not build: the reason is thrown, caught at `:2268`, and dropped. The counters are the product's own diagnostic
surface, so the reason can be carried there without touching any public answer.

**The rule this card implements, in one sentence.** A frame refused because its stage geometry is unsupported is counted as exactly
that, in its own counter, and nothing else about the refusal changes.

## What the change must do, and what it must not move

Two edits in `MetalRenderer.swift`, both named:

1. `RendererCounters` gains `public var geometryRefusals = 0`, next to `presentErrors`, with a comment naming the throw it counts.
2. `encode`'s catch is narrowed to `} catch StagePassError.unsupportedParameters { countersAdd { $0.geometryRefusals += 1 }; return false }`,
   followed by a bare `} catch { return false }` for anything else.

What does not move: `encode` stays `private` and keeps returning `Bool`; `presentErrors` and `readbackErrors` keep their meaning and
their increments (five and fifteen sites, unchanged); both call sites keep returning `.starved` and `.failed` exactly as they do; no
public answer changes shape. A refusal for another reason cannot reach the counter: the typed catch takes only
`StagePassError.unsupportedParameters`, the bare catch behind it counts nothing, and `bindGeometry` throws exactly one error today
(`StagePass.swift:135`, the only `throw` in that function).

## These checks are text arms, and the witness is the lab

**Metal runs on macOS. The desk runs Linux and cannot build or run this file.** Nothing in `run.sh` executes the renderer: the
7 checks on the patched bytes read the two source files and assert the shape of the change (the catch's typed case, the counter
field, `countersAdd`, the unchanged `encode` signature, the unchanged counter sites, the fallback catch), and the 4 baseline checks
assert that the pinned bytes carry the defect (one bare catch, no counter field, the counter sites at five and fifteen). The witness
for behaviour is the lab's own run; this card does not claim a run it did not make.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `refusal-not-counted` | payload | `the-refusal-is-counted`, `the-count-is-under-the-lock` |
| `field-not-in-counters` | payload | `the-counters-struct-carries-the-field` |
| `present-counter-reused` | payload | `the-refusal-is-counted`, `the-count-is-under-the-lock`, `the-counts-this-card-leaves-alone` |
| `every-error-is-a-geometry-refusal` | payload | `the-refusal-is-counted`, `the-count-is-under-the-lock`, `another-error-still-returns-false` |

The fourth arm is the hazard worth naming: a broad catch that counts every error as a geometry refusal. It is refused here, because a
counter that quietly counts two different things is worse than no counter.

## What it must not break

`encode`'s signature and its `Bool` answer, both call sites' `.starved` and `.failed` returns, the five `presentErrors` and fifteen
`readbackErrors` increments, the other catch's `return false`, and every public field of `RendererCounters`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-geometry-refusal-names-its-reason.patch`, applicable to the pinned `MetalRenderer.swift`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `b5b2d2d8155af0351ef8ec58edabefc376e405c4d2f72f0736b5dba07fde8aed`, the acceptance tests named above, and one LEDGER row.
