# implement-scale-refusal-names-which-bound

Project: gorav. Kind: change (one behaviour in `Sources/GorAVSubtitles/SubtitleTypography.swift`).

Base: gorav 4b651d8d

The target is the file at these bytes: `Sources/GorAVSubtitles/SubtitleTypography.swift`, 219 lines, 10,736 bytes, sha256
`937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b`. That digest is the identity this card is held to: the
bridge cannot verify a gorav commit, so the card does not ask it to - the private bundle carries these exact bytes and
`git apply --check` runs on them. The packet is auditable on its own: `bash run.sh` reads the SPEC, the four
captures and the checker, and needs neither the private bundle nor the tree this card is cut against.

This packet carries no diff and no source from the tree this card is cut against. No file here is a patch against the
base file, and no line of it is copied into this packet. The base bytes, the desk's own patch, the four negative arms and the
witness travel in one separate bundle on the private channel; the in2 channel may carry that bundle, and the
1ns channel receives no file from that tree out of this desk.

The ask, from the pool row `cand-1ns-345` (`SubtitleTypography.swift:23`, `nil-for-failure`, 19 consumers):
`adjustedScale(current:delta:reset:)` answers `Double?`, so four different facts arrive as one `nil` - a non-finite
input, a target that overflowed to a non-finite number, a target below `minScale` and a target above `maxScale`. The
file's own doc comment already promises a typed refusal ("Anything outside (or non-finite) is a typed refusal, not a
silent clamp"), but the refusal it returns names no bound, so the size control cannot tell the viewer which bound it hit.

Pre-check, as each cut carries one: `grep -rn 'ScaleRefusal\|ScaleOutcome\|adjustedScaleOutcome'
Sources/GorAVSubtitles` on `4b651d8d` answers nothing, and `adjustedScale` has one answer for the four facts. The desk
withdrew its previous 1ns card (`implement-unreadable-directory-is-not-an-empty-folder`) at 06:00 because gorav tip
`13e08b42` already carries `DiscoveryRefusal`; croupier should flag this card the same way if the tip already carries a
scale refusal.

## What the change must do

1. Name the refusal. `SubtitleTypography.ScaleRefusal` separates `nonFiniteInput`, `nonFiniteTarget`,
   `belowMinimum(Double)` and `aboveMaximum(Double)`, and the two bound cases carry the target they saw.
2. `adjustedScaleOutcome(current:delta:reset:) -> ScaleOutcome` is the named read: `.scale(Double)` for an accepted
   target, `.refused(ScaleRefusal)` otherwise, refusing at the guard that failed rather than inferring a reason
   afterwards.
3. Keep the shipped read, with one exception this card names: `adjustedScale(current:delta:reset:) -> Double?` keeps
   its signature and answers the same accepted value and the same `nil`, so no shipped caller changes behaviour here;
   the exception is the doc comment above it, which today promises a typed refusal the type does not carry and must
   stop saying so.
4. Keep the arithmetic: the accepted target is `reset ? defaultScale : current + delta`, tested against `minScale`
   and `maxScale` as shipped. No clamp, no rounding, no substitution of a nearby value.

## What it must not break

An accepted scale stays the shipped number for the same inputs. A refusal does not become a value; `minScale` and
`maxScale` hold their shipped values and stay public, so a caller can still state the range it enforces.

## The capture the acceptance measures

The packet carries a synthetic capture of one small protocol, written by the desk, containing no file from that tree:
`files/fixtures/correct.txt` is a correct run. A `LIMITS` line carries the configured operands the run was held to -
`minScale`, `maxScale` and `defaultScale`. Each `CALL` line is one call and carries the operands it saw - `current`,
`delta`, `reset` - beside the target the run recorded, the outcome the named read answered with its reason, and what the
shipped read answered. The `ARITHMETIC` line is the accepted-target expression the change keeps.

Two recorded answers agreeing with each other are not evidence: they can both be wrong. `files/check.py` recomputes
`reset ? defaultScale : current + delta` from each row's own operands, classifies the number against the limits, and holds
the row's recorded target, reason, outcome and shipped answer to that derived number. A row that records the same wrong
number twice is red here.

`bash run.sh` measures that synthetic capture. `bash run.sh <capture>` measures another capture instead: a capture file, or
a directory holding exactly one capture this card reads (a file named for `scale`), and the receipt says which file and
which sha256 it measured. An arm is then that same capture with one field edited by `files/mutate.py`, so one run carries
that capture's own verdict beside the red evidence for a rule: an arm has to add its own check to the capture's failures and
clear none of them. `files/arms.tsv` says which check each arm breaks, `arm4` empties the capture and has to leave the
whole checker red, and an empty or partial capture leaves the arms red as well.

## What the lab owes

A patch against `SubtitleTypography.swift` on `4b651d8d` that adds `ScaleRefusal` and `ScaleOutcome`, adds
`adjustedScaleOutcome`, routes `adjustedScale` through it without changing its signature or its answers, and
corrects the doc comment - rebasing and naming the new sha256 if these lines have moved - plus a witness target the
lab builds and runs on its own toolchain, the six negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh`, which reads the synthetic capture or the capture it is given as its first argument, finds that capture green on every check and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the card names with its in-module witness green and one LEDGER row.
