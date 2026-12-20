# gorav-module-nonempty

Project: gorav. Kind: guard.

One claim: Each of the five module directories named by the closure holds at least one file.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

A module directory that empties out keeps its name in every record while contributing nothing; the closure still reads as five modules.

## What is on the bridge today

Sources/ holds GorAVCAtomics, GorAVCore, GorAVNativeProbeKit, GorAVPlaybackCore, GorAVSubtitles - each non-empty today (3, 22, 5, 102, 17 files).

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `MODULES_OK 5/5 non-empty`, exit 0.
- Red: `Sources/GorAVCore` emptied in that green copy -> `empty module Sources/GorAVCore`, `MODULES_FAIL 4/5 non-empty`, exit 1.
- Red, gone side: one of the five named directories removed in the same green copy -> `SCOPE_FAIL module directory missing: GorAVNativeProbeKit`, exit 2: a named module that is gone is a scope failure, not a module count of four.
- The claim names the five modules, not a count: `GorAVCAtomics`, `GorAVCore`, `GorAVNativeProbeKit`, `GorAVPlaybackCore`, `GorAVSubtitles`. A sixth directory appearing does not change the verdict; one of the five missing is a scope failure.
- The count base is directories: `4/5` counts the named modules that hold at least one file, and the empty one is named on its own line.
- The red arm starts from a green copy.

## Pin candidate

- `Sources/GorAVCore/Boundary.swift:1` anchor `import Foundation`

Pin generation stays with ops, from the same tree.
