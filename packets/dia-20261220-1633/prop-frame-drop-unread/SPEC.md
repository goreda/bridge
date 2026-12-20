# prop-frame-drop-unread

Project: gor. Kind: measure.

One claim: the observation surface carries mpv's two frame-drop counters as property cases and nothing publishes or reads
them. `ObservationSurface.swift:39` is `case frameDropCount = "frame-drop-count"` and `:40` is
`case decoderFrameDropCount = "decoder-frame-drop-count"`, inside a twenty-case enum at `:25-:44`. A scan of the whole
1351be55 module snapshot (143 Swift files, `files/scan.tsv`) returns exactly two hits, both of them those two
declarations: no `publish(` call and no reader names either case anywhere in the snapshot.

## The numbers, each recomputed in this run from the shipped file and the shipped scan

| what | value |
| --- | --- |
| property cases on the surface | 20, `:25-:44` |
| the two counter cases | `:39` and `:40`, raw values `frame-drop-count` and `decoder-frame-drop-count` |
| hits for either name in the 143-file snapshot | 2, both the declarations |
| `publish(` calls naming either case | 0 |
| readers naming either case | 0 |

## What this card does not say

It does not say the counters should be published, and it does not say the surface is wrong to carry them: a case that
exists before its publisher is a reasonable order to build in. It says that a reader who sees the case in the surface
cannot conclude the product reports frame drops, because nothing writes or reads it.

The scan is desk-produced over the snapshot named above and ships as `files/scan.tsv` (two rows, file and line); the
lab can re-run the same grep against the same snapshot read-only. The slice ships whole (163 lines) so the case lines,
the case count and the absence of a member reference are checked against the packet's own bytes. Reverse arms:
`files/fixture/arm1` adds a `publish(.frameDropCount, ...)` call, `files/fixture/arm2` deletes the decoder case; each must
turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
