# implement-aspect-fit-publishes-one-fit

Project: gorav. Kind: change. **Preparation (rule 172): nothing in the product calls this type today.**
Base: gorav 052d96f6f

**Who calls this today (rule 172).** Nobody in the product. Across the whole vendored gorav tree the only references to
`AspectFit` are `Sources/photon-measurement-tests/main.swift` (AF1-AF5) and one comment in `GorAVSubtitles/SubtitlePlan.swift:500`;
no source in the app or presenter path constructs it. The card is preparation, accepted as such: it keeps a published value pair
honest for the day a caller appears, and it is not a product change.

The file this card reads is `Sources/GorAVMetalPresenter/core/AspectFit.swift`, sha256 `ab801e88906ef010ed3b92cf7e3603a012a2076e8f869edfa37c9023d005f467`, 65 lines; the patch must apply to
exactly those bytes.

**The crop rule is absolute and untouched.** Every source gets the same fit logic, the image is never cropped, and a manual crop is
never overridden. This card does not change any value a crop consumes: no crop path reads `AspectFit` (the scan above), and the two
numbers it does change - the rect's origin and the published half-extents - are the type's own answer, not a crop input.

**The ask, from the desk's read of `AspectFit.swift` at `052d96f6f`.**

| what | where |
| --- | --- |
| the fit scale | `:49` `let s = min(Double(drawableW) / Double(frameW), Double(drawableH) / Double(frameH))` |
| the unrounded fit | `:50-51` `fitW`, `fitH` |
| the rect's origin | `:52-53` `x = (drawableW - fitW) / 2`, `y = (drawableH - fitH) / 2` |
| the published rect | `:56-57` `PixelRect(x: Int(x.rounded()), y: Int(y.rounded()), w: Int(fitW.rounded()), h: Int(fitH.rounded()))` |
| the published half-extents | `:54-55` `scaleX: fitW / drawableW`, `scaleY: fitH / drawableH` |
| the symmetry claim | `:40-41` "Letterbox checks are symmetric, so the choice of vertical origin does not affect the verdict" |

`x` and `w` are rounded from two different doubles, so the two borders can differ by a pixel: 1920x1080 into a 1000x480 drawable
gives `fitW = 853.33`, `x = 73.33 -> 73`, `w = 853`, so the left border is 73 px and the right border is 74 px. The type's own doc
says the letterbox is symmetric. The same split makes the half-extents describe a slightly different fit from the rect: `scaleX` is
`0.85333` while the rect is `853/1000 = 0.853`.

**The leftover rule, and why it is not arbitrary.** The rect is the one rounded answer, and an odd leftover pixel goes to the right
and the bottom edge. The reason is the left and top edge: they are the ones that stay fixed when the drawable's size changes parity,
so chrome anchored near the window edge does not shift by a pixel between two sizes that differ by one. The SPEC states the rule so a
later card cannot pick the other side and call it symmetry.

**Rule 173 and 174, stated plainly.** The surface this claim names is the published struct's own fields - `scaleX`, `scaleY`,
`pixelRect` and its `x`, `y`, `w`, `h` - and `files/claim-fields.txt` lists exactly those. The desk host has no Swift toolchain, so
every desk check is a text arm (rule 170) reading the published expression in the source; the runtime witness is the lab's
`photon-measurement-tests` run, which must keep AF5 (640x480 drawable over a 640x360 frame: `scaleX == 1.0`, `scaleY == 0.75`,
rect `(0, 60, 640, 360)`) and add a drawable whose leftover border is odd, asserting that the rect's borders differ by at most one
pixel, that the odd pixel is on the right and the bottom, and that `scaleX * drawableW` equals the rect's width.

## What the change must do

One behaviour: the rect and the half-extents come from one rounding, the rect is clamped to the drawable, and the leftover rule is
stated. Seven desk checks measure the patched bytes and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `leftover-goes-left` | text | `the-leftover-goes-right-and-bottom` |
| `scale-is-the-unrounded-fit` | payload | `both-descriptions-come-from-one-rounding` |

## What it must not break

`PixelRect` and its `Equatable` conformance, `AspectFitRefusal` and its four fields, the four refusals, `isLetterbox`, and AF5's
exact values for a 640x480 drawable over a 640x360 frame.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-aspect-fit-publishes-one-fit.patch`, applicable to the pinned `AspectFit.swift`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `ab801e88906ef010ed3b92cf7e3603a012a2076e8f869edfa37c9023d005f467`, the acceptance tests named above, and one LEDGER row.
