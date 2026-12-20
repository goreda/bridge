# gorav-import-closure
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: gorav. One claim: Every `import GorAV...` in the closure names a module directory the closure actually contains.

## The gap

The closure is a dependency walk, not a fixed list: it is supposed to be closed under imports. Nothing proves that closure property, so an import of a module that was never captured reads as fine until a build fails on another machine.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `IMPORTS_OK 146 files, 0 unknown project module(s)`, exit 0
- Red: `import GorAVGhost` appended to `Sources/GorAVCore/Boundary.swift` in a copy that is green first -> `unknown module Sources/GorAVCore/Boundary.swift GorAVGhost`, `IMPORTS_FAIL 146 files, 1 unknown project module(s)`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2` and prints, for every case, the captured lines (`out| ...`) and the exit status it observed.
- The red arm proves the copy green before it tampers: a red result from a copy that was never green proves nothing.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/PlaybackCore.swift:11` anchor `import GorAVCore` - a project import that must resolve; the claim is that every such line names a directory in the closure

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
