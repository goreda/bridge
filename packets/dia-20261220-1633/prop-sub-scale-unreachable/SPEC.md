# prop-sub-scale-unreachable

Project: gor. Kind: measure.

One claim: mpv's `sub-scale` has a scale semantic in the product and no read path to it. The semantic is
`SubtitleTypography.adjustedScale(current:delta:reset:)` at `SubtitleTypography.swift:20`, with the accepted range
`:14-:15` (0.1 to 10.0) and a nil refusal rather than a clamp at `:23`. The observation surface carries twenty property
cases at `ObservationSurface.swift:25-:44` and not one of them is `sub-scale`: the string literal does not occur in the
file, and no case name carries a subtitle property. Nothing in the shipped module calls `adjustedScale`, so the semantic
exists and nothing reaches it.

## The numbers, each recomputed in this run from the shipped slices

| what | value |
| --- | --- |
| occurrences of `adjustedScale` in `SubtitleTypography.swift` | 1, the definition at `:20` |
| accepted scale range | `minScale = 0.1` at `:14`, `maxScale = 10.0` at `:15` |
| out-of-range result | `nil` at `:23`, a typed refusal, not a clamp |
| property cases on the surface | 20, at `ObservationSurface.swift:25-:44` |
| cases whose raw value is `sub-scale` | 0 |
| case names carrying a subtitle property | 0 |

## What this card does not say

It does not say mpv lacks a `sub-scale` property, and it does not say the scale semantic is wrong. It says the surface
has no door for that property and the semantic has no caller, which is the gap a reader would otherwise fill with the
assumption that the scale setting reaches the presenter.

The two slices ship whole, so both facts are checked against the bytes in this packet rather than against a scan the desk
reports: `files/slices/SubtitleTypography.swift` (219 lines, sha256 in `files/pins.tsv`) and
`files/slices/ObservationSurface.swift` (163 lines). The reverse arms are the desk's own mutants, named in the receipt:
`files/fixture/arm1` adds a call site to the semantic, `files/fixture/arm2` adds a `sub-scale` case to the surface, and
each must turn its own CHECK red.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
