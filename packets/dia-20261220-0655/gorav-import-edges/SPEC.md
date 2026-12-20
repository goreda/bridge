# gorav-import-edges

Project: gorav. Kind: guard.

One claim: The closure's cross-module imports are exactly five edges with these multiplicities - GorAVCore to GorAVCAtomics 1, GorAVNativeProbeKit to GorAVCore 2, GorAVPlaybackCore to GorAVCore 12, GorAVPlaybackCore to GorAVNativeProbeKit 9, GorAVPlaybackCore to GorAVCAtomics 1 - and no file imports anything from outside the five modules except Foundation, FoundationNetworking, CoreVideo, Darwin and Glibc.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The edge set is the closure's shape: which module may reach which. A single added import creates an edge that no card has measured and no reviewer expects, and it compiles, so the shape changes without a line anyone reads.

## What is on the bridge today

The five edges and their multiplicities are as the claim states, 25 import lines in all, and the modules imported from outside the closure are Foundation, FoundationNetworking, CoreVideo, Darwin and Glibc - five names.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `EDGES 5 external=5`, exit 0.
- Red: `import GorAVCAtomics` appended to `Sources/GorAVSubtitles/SubtitleTypography.swift` in a copy that is green first -> `EDGE_SET GorAVSubtitles->GorAVCAtomics 1`, `EDGES 6 external=5`, exit 1.
- The count base is edges, not files or lines: `5` counts distinct (importing module -> imported module) pairs, the multiplicity of each edge is printed on its own `EDGE` line, and `external=5` counts the distinct modules imported from outside the closure. One file with two new imports of the same module is one edge of multiplicity two.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is a literal count of import lines per module pair, not a Swift dependency closure: a module reached through a re-export, a typealias or a conditional import is not an edge here.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/Sources/GorAVPlaybackCore/Lane0Contract.swift:68` anchor `import GorAVCore` - one line of the GorAVPlaybackCore to GorAVCore edge the claim counts

Pin generation stays with ops; this is the candidate, read off the tree named above.
