# prop-video-params-unread

Project: gor. Kind: measure.

One claim: the observation surface carries the video-params family and nothing reads it. `ObservationSurface.swift:32` is
`case videoParams = "video-params"`, `:35` is `case dwidth = "dwidth"` and `:36` is `case dheight = "dheight"`, inside the
twenty-case enum at `:25-:44`. A scan of the 146-file module snapshot at `4b651d8d` returns zero member references for all
three names outside their declarations: no reader asks this surface for the video-params dictionary, the display width or
the display height.

## The numbers, each recomputed in this run from the shipped file and scan

| what | value |
| --- | --- |
| property cases on the surface | 20, `:25-:44` |
| the three cases | `:32`, `:35`, `:36` |
| member references to `videoParams` outside the declaration | 0 |
| member references to `dwidth` | 0 |
| member references to `dheight` | 0 |
| Swift files scanned | 146 |

## What this card does not say

It does not say the display dimensions are unavailable in the product, and it does not say this surface is the only way to
reach them: the video-params dictionary is what mpv reports, and a reader could exist outside this snapshot's sources. It
says that inside the module tree at `4b651d8d`, nobody asks this surface for those three values, so a reader who sees the
cases cannot conclude the product reports display size.

The scan is desk-produced over the snapshot named above and ships as `files/slices/scan.tsv` (references per name, files
searched); the lab can re-run the same grep read-only. The surface ships whole (163 lines) so the case lines and the case
count are checked against the packet's own bytes. Reverse arms: `files/fixture/arm1` records one reference to
`videoParams`, `files/fixture/arm2` renames the `dwidth` case; each must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
