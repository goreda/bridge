# prop-fps-pair-unread

Project: gor. Kind: measure.

One claim: the surface carries mpv's two frame-rate properties and nothing reads them. `ObservationSurface.swift:37` is
`case containerFps = "container-fps"` and `:38` is `case estimatedVfFps = "estimated-vf-fps"`. A scan of the 146-file module
snapshot at `4b651d8d` returns zero member references for both names outside their declarations.

## The numbers, each recomputed in this run from the shipped file and scan

| what | value |
| --- | --- |
| the two cases | `:37` and `:38` |
| member references to `containerFps` outside the declaration | 0 |
| member references to `estimatedVfFps` | 0 |
| Swift files scanned | 146 |

## What this card does not say

It does not say either value should be published, and it deliberately does not ask for `estimated-vf-fps` to be derived:
the field table this lane works from forbids deriving that one, and a card that asked for it would be asking for the thing
the table refuses. It says only what a scan shows - the two cases exist and no code in this tree asks the surface for
either value - so that the next reader does not read the presence of the cases as the presence of a frame-rate report.

The scan is desk-produced and ships as `files/slices/scan.tsv`; the surface ships whole (163 lines). Reverse arms:
`files/fixture/arm1` records one reference to `containerFps`, `files/fixture/arm2` renames the `estimatedVfFps` case; each
must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
