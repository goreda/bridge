# prop-metadata-unread

Project: gor. Kind: measure.

One claim: in the shipped 146-file module snapshot at `4b651d8d`, the surface carries `metadata` and `media-title` and no code
asks it for either. `ObservationSurface.swift:30` is `case metadata = "metadata"` and `:31` is `case mediaTitle = "media-title"`;
the desk scan of that snapshot records zero member references for both names outside their declarations.

| what | value |
| --- | --- |
| the two cases | `:30` and `:31` |
| member references to `metadata` / `mediaTitle` outside the declarations | 0 / 0 |
| Swift files scanned | 146 |

## What this card does not say

It does not say the product shows no title: a window title can come from the file URL rather than from mpv's metadata, and that
would be a different path than this surface. It says nothing in this tree reads the surface for a title or a metadata
dictionary, so the presence of the cases is not evidence that either reaches a window.

The scan is desk-run over the snapshot named above and ships as `files/slices/scan.tsv`; the surface ships whole. Reverse arms
named in `files/arms.tsv`: `arm1` records one reference to `metadata`, `arm2` renames the `mediaTitle` case.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
