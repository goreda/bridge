# gorav-module-nonempty

Project: gorav. Kind: guard.

One claim: Each of the five module directories named by the closure holds at least one file.

Acceptance: the desk runs run.sh and its output stands alone. Independent review: gorav lab, read-only; a read-only review does not accept this card.

## The gap

A module directory that empties out keeps its name in every record while contributing nothing; the closure still reads as five modules.

## What is on the bridge today

Sources/ holds GorAVCAtomics, GorAVCore, GorAVNativeProbeKit, GorAVPlaybackCore, GorAVSubtitles - each non-empty today (3, 22, 5, 102, 17 files).

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `MODULES_OK 5/5 non-empty`, exit 0
- Red: one module emptied in a copy -> `empty module Sources/GorAVCore`, `MODULES_FAIL 4/5`, exit 1
- The red arm proves the copy green before it tampers; every case prints the lines it captured and the exit status it observed.

## Pin candidate

- `Sources/GorAVCore/Boundary.swift:1` anchor `import Foundation`

Pin generation stays with ops, from the same tree.
