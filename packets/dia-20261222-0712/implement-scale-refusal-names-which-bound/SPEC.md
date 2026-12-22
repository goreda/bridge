# implement-scale-refusal-names-which-bound

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/SubtitleTypography.swift`).

Base: gorav 4b651d8d

The ask, from the pool row `cand-1ns-345` (`SubtitleTypography.swift:23`, `nil-for-failure`, 19 consumers):
`adjustedScale(current:delta:reset:)` answers `Double?`, so four different facts arrive as one `nil` - a non-finite input, a
target that overflowed to a non-finite number, a target below `minScale` and a target above `maxScale`. The file's own doc
comment already promises a typed refusal ("Anything outside (or non-finite) is a typed refusal, not a silent clamp"), but
the refusal it returns names no bound, so the size control cannot tell the viewer which bound it hit.

Pre-check, as each cut carries one: `grep -rn 'ScaleRefusal\|ScaleOutcome\|adjustedScaleOutcome' Sources/GorAVSubtitles` on
`4b651d8d` answers nothing, and `adjustedScale` has one answer for the four facts. The desk withdrew its previous 1ns card
(`implement-unreadable-directory-is-not-an-empty-folder`) at 06:00 because gorav tip `13e08b42` already carries
`DiscoveryRefusal`; croupier should flag this card the same way if the tip already carries a scale refusal.

## What the change must do

1. Name the refusal. `SubtitleTypography.ScaleRefusal` separates `nonFiniteInput`, `nonFiniteTarget`, `belowMinimum(Double)`
   and `aboveMaximum(Double)`, and the two bound cases carry the target they saw.
2. `adjustedScaleOutcome(current:delta:reset:) -> ScaleOutcome` is the named read: `.scale(Double)` for an accepted target,
   `.refused(ScaleRefusal)` otherwise, refusing at the guard that failed rather than inferring a reason afterwards.
3. Keep the shipped read, with one exception this card names: `adjustedScale(current:delta:reset:) -> Double?` keeps its
   signature and answers the same accepted value and the same `nil`, so no shipped caller changes behaviour here; the
   exception is the doc comment above it, which today promises a typed refusal the type does not carry and must stop saying
   so.
4. Keep the arithmetic: the accepted target is `reset ? defaultScale : current + delta`, tested against `minScale` and
   `maxScale` as shipped. No clamp, no rounding, no substitution of a nearby value.

## What it must not break

An accepted scale stays the shipped number for the same inputs. A refusal does not become a value; `minScale` and `maxScale`
hold their shipped values and stay public, so a caller can still state the range it enforces.

## The package

`files/card.patch` is the change, one file, applicable to `gorav 4b651d8d`. `files/arm1.patch`, `files/arm2.patch` and `files/arm3.patch`
are the three negative arms as patches against that post-image. `files/witness/main.swift` is the witness the lab builds.
`files/check.py` reads the patches rather than product source, and `files/arms.tsv` says which check each arm must break.

base and candidate bytes travel by private channel; the packet carries the patch, the witness and the manifest only.

## What the lab owes

A patch against `SubtitleTypography.swift` on `4b651d8d` that adds `ScaleRefusal` and `ScaleOutcome`, adds
`adjustedScaleOutcome`, routes `adjustedScale` through it without changing its signature or its answers, and corrects the doc
comment - rebasing and saying so if these lines have moved - plus a witness target the lab builds and runs on its own
toolchain, the three negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - the patch checks are green and each arm patch drops the line its own check reads; the lab builds and runs `files/witness/main.swift` and prints `WITNESS CLEAN 8`; the patch lands on `4b651d8d` with its LEDGER row, and the tree's own suite stays green.
