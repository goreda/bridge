# gorav-atomics-triplet

Project: gorav. Kind: guard.

One claim: The C module in the closure carries all three of its files: the implementation, the header and the module map.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

GorAVCAtomics is the only module with no Swift file; it is three files that only work together. Losing one leaves a module the closure still names but cannot build, and nothing counts the triplet.

## What is on the bridge today

Sources/GorAVCAtomics/ holds gorav_atomics.c, gorav_atomics.h and module.modulemap - 3 of 3 today.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `TRIPLET_OK 3/3`, exit 0.
- Red: the header removed in that green copy -> `missing Sources/GorAVCAtomics/gorav_atomics.h`, `TRIPLET_FAIL 2/3`, exit 1.
- The count base is files present: `2/3` counts the files that are there against the three the claim names, and the missing one is named on its own line.
- There is no second direction to measure: the claim is that the module carries all three files, so an extra file in the directory is not a violation and is not tested. The one direction that can fail is a file that is gone, and that is the red arm above.
- The red arm starts from a green copy.

## Pin candidate

- `Sources/GorAVCAtomics/module.modulemap:1` anchor `module GorAVCAtomics`

Pin generation stays with ops, from the same tree.
