# gorav-maxdim-inconsistency

Project: gorav. Kind: guard.

One claim: The constant name `maxDim` carries exactly the value set {32768, 4096} in the same module: 32768 in LabCropEngine.swift and 4096 in both LabVobSubDecoder.swift and LabPGSDecoder.swift. Any other set is a failure, not a pass. This card records the inconsistency; which bound applies where is a product decision, not a defect this card asserts.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `Sources/GorAVPlaybackCore/LabCropEngine.swift:50` - `public static let maxDim = 32768`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `MAXDIM_INCONSISTENT 4096 vs 32768`, exit 0.
- Red: the claim moved in a copy that is green first -> `MAXDIM_CONSISTENT 32768`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Which bound is correct is a product decision and is not measured: this card records that two values exist for one name.
