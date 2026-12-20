# none-means-two-things

Project: gor. Kind: measure.

One claim: the surface has one absence value and two meanings for it. `ObservationSurface.swift:13` declares `case none`,
`:10-11` documents it as mpv's "unavailable: the property is known but has no value right now", and `:108-112` returns it
from `read` for a property that was never published at all (`values[property] ?? .none`). The same `.none` also arrives as
`ObservationChange.old` on the first publish, from `:121`, so a handler cannot tell a first value from a change out of
unavailable either.

| what | value |
| --- | --- |
| the one absence case | `:13` `case none` |
| cases in the enum | 6 (`:13-:18`), of which one is an absence |
| the fallback read | `:111` `return values[property] ?? .none` |
| the first-publish old value | `:121` `let old = values[property] ?? .none` |
| distinct absence cases (`unpublished`/`absent`/`unknown`/`unset`) | 0 |

The question: can a reader of this surface tell a property that was never published from one published as unavailable, and
if not, which of the two does the product mean when it shows nothing?

## What this card does not say

It does not say `.none` is the wrong value for mpv's unavailable, and it does not name a fix. It does not claim any caller
is confused today. It reports that one value carries both facts, that both fallbacks produce it, and that the enum has no
second absence to separate them.

The scan is desk-run over the file shipped whole and over the 146-file snapshot at `4b651d8d`; both ship as
`files/slices/scan.tsv`. Reverse arms in `files/arms.tsv`: `arm1` adds a second absence case, `arm2` makes the read fall
back to that different case.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
