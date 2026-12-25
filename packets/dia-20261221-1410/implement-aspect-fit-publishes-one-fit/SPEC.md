# implement-aspect-fit-publishes-one-fit

Project: gorav. Kind: change. **Preparation (rule 172): nothing in the product calls this type today, so under rule 178 this card
lands on the bridge and is not dispatched to a lab until a product caller appears.**
Base: gorav 052d96f6f

**Who calls this today (rule 172).** Nobody in the product. Across the whole vendored gorav tree the only references to `AspectFit`
are `the product file` (AF1-AF5) and one comment in `GorAVSubtitles/SubtitlePlan.swift:500`; no source in
the app or presenter path constructs it.

The file this card reads is `the product file`, its digest in the payload, 65 lines; the patch must apply to
exactly those bytes.

**The crop rule is absolute and untouched.** Every source gets the same fit logic, the image is never cropped, and a manual crop is
never overridden. No crop path reads `AspectFit` (the scan above), so this card changes no value a crop consumes.

**The ask, from the desk's read of `AspectFit.swift` at `052d96f6f`.**

| what | where |
| --- | --- |
| the fit scale | `:49` `let s = min(Double(drawableW) / Double(frameW), Double(drawableH) / Double(frameH))` |
| the unrounded fit | `:50-51` `fitW`, `fitH` |
| the rect's origin | `:52-53` `x = (drawableW - fitW) / 2`, `y = (drawableH - fitH) / 2` |
| the published rect | `:56-57` `PixelRect(x: Int(x.rounded()), y: Int(y.rounded()), w: Int(fitW.rounded()), h: Int(fitH.rounded()))` |
| the published half-extents | `:54-55` `scaleX: fitW / drawableW`, `scaleY: fitH / drawableH` |
| the symmetry claim | `:40-41` "Letterbox checks are symmetric, so the choice of vertical origin does not affect the verdict" |

Two defects, one file. First, `x` and `w` are rounded from two different doubles, so the two borders can differ by a pixel
(1920x1080 into 1000x480: `fitW = 853.33`, `x = 73.33 -> 73`, `w = 853`, left border 73, right border 74) while the doc says the
letterbox is symmetric; and the half-extents describe a slightly different fit from the rect. Second, and worse, the conversion to
`Int` happens inside `min`'s argument, so a product that rounds to or past the drawable's own value converts a Double at or beyond
`Int.max` and traps before any clamp runs - the four guards admit `frameW = Int.max`, and AF5 never measures it.

**The leftover rule, and why it is not arbitrary.** The rect is the one rounded answer, and an odd leftover pixel goes to the right
and the bottom edge. The left and top edge are the ones that stay fixed when the drawable's size changes parity, so chrome anchored
near the window edge does not shift by a pixel between two sizes that differ by one.

**Rule 173 and 174, stated plainly.** The surface this claim names is the published struct's own fields - `scaleX`, `scaleY`,
`pixelRect` and its `x`, `y`, `w`, `h` - and `files/claim-fields.txt` lists exactly those. The desk host has no Swift toolchain, so
every desk check is a text arm (rule 170) reading the published expression; the runtime witness is the lab's
`photon-measurement-tests` run, which must keep AF5 and add a frame whose product rounds to or past the drawable (a dimension at
`Int.max`) and assert the call does not trap and the rect is the drawable.

## What the change must do

One behaviour: the rect and the half-extents come from one rounding, the clamp runs in the Double domain before the conversion, and
the leftover rule is stated. Six desk checks measure the patched bytes and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `leftover-goes-left` | text | `the-leftover-goes-right-and-bottom` |
| `clamp-after-conversion` | payload | `the-clamp-runs-before-the-conversion` |

## What it must not break

`PixelRect` and its `Equatable` conformance, `AspectFitRefusal` and its four fields, the four refusals, `isLetterbox`, and AF5's
exact values for a 640x480 drawable over a 640x360 frame.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-aspect-fit-publishes-one-fit.patch`, applicable to the pinned `AspectFit.swift`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
