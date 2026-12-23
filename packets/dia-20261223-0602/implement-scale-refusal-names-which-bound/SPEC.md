# implement-scale-refusal-names-which-bound

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVSubtitles/SubtitleTypography.swift` and one LEDGER row.

Base: gorav 2ddfc14e

Integrator: the 1ns seat. Target tree: goreda/gorav main. This is the re-cut of the 22 Dec card of the same name, whose
base bytes (gorav 4b651d8d, digest 937c3bce) are no longer what today's tree carries.

**What is being changed.** `SubtitleTypography.adjustedScale(current:delta:reset:)` at
`Sources/GorAVSubtitles/SubtitleTypography.swift:20` answers `Double?`, so four different facts arrive as one `nil`: a
non-finite input at `:21`, a target that is not finite, a target below `minScale` (0.1) and a target above `maxScale`
(10.0), the last three all at `:23`. The caller cannot tell which bound it hit, so the size control cannot say why it
refused.

On this base - gorav 2ddfc14e - the two guards above are the only places where `adjustedScale` refuses, and the file is
present at `archive/gor/Packages/gorav/Sources/GorAVSubtitles/SubtitleTypography.swift` in the same snapshot. Its lines
`11`-`15` are the constants this card reads: default 1.0, range 0.1 to 10.0.

## The question this card answers

when `adjustedScale` refuses, does the answer name which bound refused it - a non-finite input, a target below the
minimum, or a target above the maximum - while an accepted adjustment still comes back as the accepted scale?

## Acceptance, written one by one

1. each refusal above comes back distinguishable at the call site: non-finite input, below `minScale`, above `maxScale`;
2. the accepted path is unchanged: an in-range adjustment still returns the target, and reset still returns 1.0;
3. the constants are not changed by this card - 1.0, 0.1 and 10.0 stay what they are;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=boundnamed site=SubtitleTypography.swift:20`
line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

Position bounds, the rendered font size at `:30`, and the presenter that consumes the scale are not exercised: this card
is about the four facts that leave `adjustedScale` as one `nil`.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVSubtitles/SubtitleTypography.swift` in the lab's own clone: `adjustedScale` answers a refusal
that names the bound - non-finite input, below minimum, above maximum - with the accepted case unchanged. Nothing else
in the file changes.

## Out of scope

Whether the change is the right one for the product, the view that renders the scale, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
