# implement-scale-refusal-names-which-bound

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVSubtitles/SubtitleTypography.swift` and one LEDGER row.

Base: gorav 2ddfc14e

Integrator: the 1ns seat. Target tree: goreda/gorav main.

This is the 06:44 re-cut of the 06:02 packet of the same name. The shape and the acceptance changed by the owner's
decision; the card, the base and the line are the same. The packet this one replaces is named in its own
`SUPERSEDED.md`, and the manifest here is the one to work from.

**What is being changed.** `SubtitleTypography.adjustedScale(current:delta:reset:)` at
`Sources/GorAVSubtitles/SubtitleTypography.swift:20` answers `Double?`, so four different facts arrive as one `nil`: a
non-finite input at `:21`, a target that is not finite, a target below `minScale` (0.1) and a target above `maxScale`
(10.0), the last three all at `:23`. The caller cannot tell which one it hit, so the size control cannot say why it
refused.

On this base - gorav 2ddfc14e - the two guards above are the only places where `adjustedScale` refuses, and the file is
present at `archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleTypography.swift` in the same snapshot. Its lines
`11`-`15` are the constants this card reads: default 1.0, range 0.1 to 10.0.

**The shape this card asks for, and the shape it refuses.** The public surface does not change: `adjustedScale` keeps its
`Double?` signature and its behaviour, and the typed result is internal to the module. No public overload and no second
public entry point: that would be a widening, and changing the public answer would break the call sites this card puts
out of scope.

## The question this card answers

when `adjustedScale` refuses, does the answer name which condition refused it - a non-finite input, a computed target
that is not finite, a target below the minimum, or a target above the maximum - while an accepted adjustment still comes
back as the accepted scale?

## Acceptance, written one by one

The four refusal reasons below are acceptance, in this order:

1. the four refusals come back distinguishable through the internal typed result, each names itself, and the accepted
   path stays unchanged: (a) non-finite
   input, rejected before anything else is evaluated, as the base does; (b) a computed target that is not finite,
   rejected after the addition and before any bound check - two finite inputs can produce a non-finite target, and today
   that collapses into a bound failure, so it gets its own reason; (c) a target below `minScale`; (d) a target above
   `maxScale`;
2. the public surface does not change: `adjustedScale(current:delta:reset:)` keeps its `Double?` signature and its
   behaviour, and the typed result stays internal to the module - no public overload;
3. reset returns 1.0 only for finite inputs;
4. the constants are not changed by this card - 1.0, 0.1 and 10.0 stay what they are;
5. a test that is red on the base and green with the patch, and the base file is not in the packet (rule 196).

The capture carries one case that makes reason (b) observable: two finite inputs whose sum is not finite
(`current=1e308`, `delta=1e308`), and the answer must be reason (b), not (c) or (d).

## What the capture carries

The capture is the lab's own declaration of what its run measured; the checker measures that the declaration is
complete, internally consistent and shaped the way this card requires. The lab's test is what proves the behaviour, and
its red-then-green line is what item 5 asks for.

A capture is `EVIDENCE n=6`, one `CLAIM` line, one `CASE` line and one `CHECK name=<name> result=PASS` line per check.
The claim carries `public-surface=unchanged`, `additions=boundnamed`, `site=SubtitleTypography.swift:20`,
`typed-path=internal`, `reason-order=nonfinite-input,target-nonfinite,below-min,above-max`, `reset=finite-only`,
`constants=1.0/0.1/10.0`, `red-on-base=yes` and `green-with-patch=yes`. The case is
`CASE name=computed-target-nonfinite current=1e308 delta=1e308 target=inf reason=2`. The six checks are the five
acceptance items plus one guard that the capture counts and names its own checks.

## What this card does not test, and says so

Position bounds, the rendered font size at `:30`, and the presenter that consumes the scale are not exercised: this card
is about the four facts that leave `adjustedScale` as one `nil`. The call sites that consume the `Double?` are out of
scope: the public answer keeps its behaviour, and whether a caller should read the typed result is a later decision.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVSubtitles/SubtitleTypography.swift` in the lab's own clone: one internal typed result that names
the refusing condition in the order above - non-finite input, computed non-finite target, below minimum, above maximum -
with the accepted case unchanged, and `adjustedScale` kept as the public `Double?` that maps to it. Nothing else in the
file changes.

## Out of scope

Whether the change is the right one for the product, the view that renders the scale, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
