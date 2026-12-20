# violation-classification

Project: gor. Kind: measure.

One claim, in one sentence with its limit: the 972 violations that `tools/check-structure.sh` printed on the LATEST
snapshot are 968 `header: missing/inexact 4-line header` plus 4 `F1`, and the number is a property of the gate version,
the root and the mode rather than of the product tree, so no counts figure exists for the LATEST tree - the gate that
tree ships (v5) has no counts mode, and the v6 counts run against that tree was killed at the desk's 120-second limit
and is not reported.

## The three numbers, each with what produced it

| number | gate | root | mode |
| --- | --- | --- | --- |
| 972 | v5, 306 lines, no `--counts` | LATEST snapshot root (`snapshots/LATEST`) | ordinary |
| 3 | v6, 556 lines | `archive/gor` inside snapshot `bea7bd8d` | ordinary |
| 626 (616 owned rows) | v6 | `archive/gor` inside snapshot `bea7bd8d` | `--counts` |

The 972 and the 3 are the same product read through two gate versions on two roots. The 3 and the 626 are one gate on
one root in two modes: `check-structure.sh:177` sets `g12 = is_gor and files_list is None and not counts_mode`, so the
ordinary mode on a gor root skips the legacy per-file checks by design (`:259 if g12:` / `:260 continue`, the 199en A9
decision) and `--counts` does not; the classes come from the gate's own `rule_of` (`:468`).
A reader who compares 972 with 3 is comparing three different measurements.

## What the 972 is made of, and where it lives

968 header violations: `archive/gor/Packages` 394, `gorav/Tests/labs` 101, `gorav/Sources/GorAVPlaybackCore` 85,
`archive/gor/Sources` 84, `archive/gor/Tests` 77, and 227 across the remaining gorav modules.

The counts mode also reports 394 HEADER findings, and they are not the same 394: there 368 sit under `Packages/gorav` and
26 under `Sources/gor`. Two gates, two roots, the same total by coincidence - which is exactly the kind of match that
reads as agreement and is not one.

The 4 F1 lines are `archive/gor/Sources/gor/Media/MagnetBrowser.swift`, `Picture/ExportFrameSource.swift`,
`Picture/Viewport.swift` and `Player/ExportRunLease.swift`, each "does not declare its namesake type".

## What this card does not decide

Whether 968 files should carry a 4-line header, whether vendored package sources should be in scope at all, and whether
v5 or v6 is the gate the lab should be running. It classifies what was printed. The `--counts` split of the 626
(HEADER 394, F1 152, F2 48, S2 23, PLACEMENT 6, S4 2, VENDOR-DRIFT 1) is reported as the gate's own `rule_of` classes,
not as an opinion about which of them matter.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## How the numbers are made executable without the trees

The packet ships the recorded gate outputs and both gate versions, and the checker recomputes every number above from
them. The outputs are the gate's own lines with the absolute root prefix replaced by `<LATEST>/` or `<GOR>/` and nothing
else changed; `check-structure-v5.sh` and `check-structure-v6.sh` are the two gates as they ship in those trees, byte for
byte.
