# gorav-atomics-name-lines: two declared name lines and the Swift call-site count

Project: gorav. Kind: guard.

One claim: The header names two lines, `gorav_acell_create` and `gorav_acell_destroy`, and Swift in GorAVCore calls `gorav_acell_create(` at two sites. Export and linkage are UNPROVEN: this card counts name lines and call sites, and nothing here shows the symbol is exported or linked.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The pin

- `Sources/GorAVCAtomics/gorav_atomics.h:28` - `static inline void *gorav_acell_create(uint64_t initial) {`

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `EXPORT_OK 2 symbols, 2 call sites`, exit 0.
- Red: the claim moved in a copy that is green first -> `EXPORT_FAIL 2 symbols, 0 call sites`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`, and no other control count appears in this card.

## What the desk did not measure

Export and linkage are UNPROVEN: the card counts two name lines in the header and two Swift call sites in GorAVCore, and does not show the symbol leaves the C module or that anything links against it. No Swift was compiled and no runtime behaviour is claimed.
