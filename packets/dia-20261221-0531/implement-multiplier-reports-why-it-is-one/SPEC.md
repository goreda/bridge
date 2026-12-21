# implement-multiplier-reports-why-it-is-one

Project: gorav. Kind: change.
Base: gorav 85b69cc6

**Which landed card this completes, and which surface it changes.** It completes none of the runtime cards: 0402 settled
`command`'s return value, which is a different member, and the shader-side cards (0331, 0417, 0445, 0520) do not touch this file.
This card changes `multiplier` and the state it reads.

**Scope: this patch touches `Sources/GorAVPlaybackCore/PhotonSharpRuntime.swift` only.**

**The ask, from the desk's own read of gorav main `85b69cc6` (05:31 +0300).** `multiplier` answers `1` for three different
situations: the adaptive flag is off, `sourceHeight` was never set, or `outputPictureHeight` was never set (`:58` one guard, one
answer). It also caps its answer twice without saying so (`:59` clamps to 0.5-2, `:60-61` caps further for small sources). A host
that asks "what multiplier" therefore cannot tell "the feature is off" from "the feature is on and the answer is 1", and cannot
tell a capped answer from an uncapped one. Nothing in the type reports which case it is in.

| what | value |
| --- | --- |
| the stored heights | `:55` `self.sourceHeight=sourceHeight;self.outputHeight=outputPictureHeight` |
| the property | `:57` `public var multiplier:Double` |
| the guard with one answer | `:58` `guard adaptive,let sh=sourceHeight,let oh=outputHeight else { return 1 }` |
| the first silent cap | `:59` `var m=clamp(sqrt(oh/sh),0.5,2)` |
| the small-source caps | `:60-61` `if sh<720 { m=min(m,0.675) }` and the two branches below it |
| the adaptive flag | `:33` default true, `:76` `setAdaptive` writes it |
| no answer distinguishes the cases | `multiplierState` appears zero times |

The scan scope, named: this file whole, 142 lines at `85b69cc6` (sha256
`0cd42dc18175eed329b2f4d1ee66e8ae9a20a136f8b15e18eba04f3949385e82`), searched for the answers the multiplier gives (1), the
silent caps in it (3) and the states that share the answer 1 (3). Nothing outside this file was searched.

## What the change must do

1. `multiplier` keeps its type and every answer it gives today: still `1` in the three guard states, still the capped value
   otherwise, so a host that only wants the number behaves as it does now.
2. The reason travels on a second, source-local member: `multiplierState`, answering `applied`, `not-adaptive`, `no-raster` or
   `capped` for the same call. A property on the runtime, not a second error type and not a change to `command`.
3. `setRaster`'s validation (`:54`) and `fileLoaded`'s reset (`:64-72`) stay as they are, and `fileLoaded` still does not touch the
   stored heights.

## What it must not break

The arithmetic at `:59-62`; the guard's answer of `1`; `setAdaptive` (`:76`); the `adaptive` default at `:33`; `setRaster`'s
`invalidRaster` throw (`:54`); `fileLoaded`'s reset; and `command`'s return contract exactly as 0402 left it.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `85b69cc6`, the acceptance tests named above, and one LEDGER row.
