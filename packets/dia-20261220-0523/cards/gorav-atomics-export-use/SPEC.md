# gorav-atomics-export-use

Project: gorav. Kind: guard.

One claim: The C module GorAVCAtomics exports the cell create/destroy pair its header declares, and Swift in GorAVCore calls it: `gorav_acell_create` is declared on the pinned line and called at Boundary.swift:30 and :46.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The pin

- `Sources/GorAVCAtomics/gorav_atomics.h:28` - `static inline void *gorav_acell_create(uint64_t initial) {`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `EXPORT_OK 2 symbols, 2 call sites`, exit 0.
- Red: the claim moved in a copy that is green first -> `EXPORT_FAIL 2 symbols, 0 call sites`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Nothing beyond the pinned declaration and the two call sites in GorAVCore: whether the pair is used correctly at runtime is not measured here, and no Swift was compiled.
