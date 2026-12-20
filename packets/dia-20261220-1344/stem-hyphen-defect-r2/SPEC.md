# stem-hyphen-defect-r2

Project: gor. Kind: defect, narrowing `stem-hyphen-defect` and adding the artifact it lacked.

One claim: the 4-line header pattern's stem group accepts no hyphen while its topic group does, so a file named
`Probe-Unit.swift` never parses its own header, whatever that header says. The pattern is
`^// ([A-Za-z][A-Za-z0-9-]*)/([A-Za-z0-9_.+]+)\.swift\s*$`: the topic group carries the hyphen (that was the earlier
fix), the stem group does not.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The artifact the earlier packet did not have

`stem-hyphen-defect` changed the file name and the header lines together, so the lab could not read it as a reversal: two
variables moved. This packet holds the input still - one directory, two files, one list - and moves only the gate:

- `files/gate-a.sh` is the tree's gate byte for byte: sha256
  `08fff5a53905e8170758221fda3d778d3514b26296dc4fad106e673781f099a9`, the same file as
  `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/tools/check-structure.sh`.
- `files/gate-b.sh` differs from it on exactly one line, and on that line by one character class: the stem group becomes
  `([A-Za-z0-9_.+-]+)`.
- `files/run-a.txt` and `files/run-b.txt` are the two exit transcripts, command line included, path-normalised so they
  compare on any machine. The checker re-derives both and fails if either transcript drifts.

## What the reversal shows

| gate | findings | exit |
| --- | --- | --- |
| A, the tree's gate | 2 - `missing/inexact 4-line header`, and `F1: ... does not declare its namesake type Probe-Unit` | 1 |
| B, the stem class widened | 1 - the same namesake line, character for character | 1 |

So the header finding is the one the reversal removes, and it is the defect this card names.

The finding that remains is a second defect in a second rule: the namesake rule compares the file's stem `Probe-Unit`
against the declared type, and no Swift type can be named `Probe-Unit`. This card measures that residue, does not claim
to fix it, and does not card it here.

## Scope, stated

The card claims the lexical defect and nothing beyond it. S2 is not claimed: the earlier card's sentence about which
files stay in a gate's count was a causation the lab found unproved, and it is dropped rather than restated. The run
does not compile anything, does not read the product tree beyond the gate's own text, and does not establish that any
other file in the tree carries a hyphen.

## What the run proves

Eleven checks: gate A is the tree's gate byte for byte; the two gates differ on one line and only in the stem class; one
input tree serves both runs; each transcript matches its re-run exactly; gate A reports two findings and exits 1; gate B
reports one and still exits 1; the header finding is present in A and absent in B; the namesake line is identical in
both; and the card's own text carries no causation it does not measure.
