# gorav-decl-unique

Project: gorav. Kind: guard.

One claim: The 146 Swift files under Sources declare 606 top-level types, and no type name is declared twice in the closure.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

A type name declared twice is a file that compiles only because the two never meet, and the count is what a reader trusts when they ask how large the closure is. Nothing re-reads the declarations, so a name added a second time in a later capture stays invisible.

## What is on the bridge today

Sources holds 149 files: 146 Swift and the three C-module files of GorAVCAtomics. The 606 is the declaration count over the 146 Swift files; the row's 149 is the file count of the whole snapshot, and the two are different bases. The declaration scan is column-0 `struct`, `enum`, `class`, `protocol` and `actor` lines, attributes and modifiers stripped, keyed by (kind, name).

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `DECLS 606 DUPLICATES 0`, exit 0.
- Red: `struct SessionID {}` appended to `Sources/GorAVCore/Boundary.swift` in a copy that is green first, a name the same file already declares at line 13 -> `DUPLICATE struct SessionID Sources/GorAVCore/Boundary.swift:13`, `DECLS 607 DUPLICATES 1`, exit 1.
- The count base is declarations, not files: `606` counts declaration lines, `DUPLICATES` counts extra declarations of a name already seen, and the file count is printed on its own `FILES` line. One name declared twice in two files is one duplicate.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The wrapper counts 606 matching declaration lines, not 146 files: a file with two declarations is one file and two declarations, and the file count is printed on its own line rather than folded into the summary.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVCore/Boundary.swift:13` anchor `public struct SessionID: Hashable, Sendable {` - the declaration the red arm duplicates

Pin generation stays with ops; this is the candidate, read off the tree named above.
