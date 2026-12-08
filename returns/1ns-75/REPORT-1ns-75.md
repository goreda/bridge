# 1ns-75 — classify the three layer_check WARN lines of in2-50 (real edge or table gap)

Status: EXECUTED (read-only; no file changed; layer_check not run or edited).
Inputs: returns/in2-50 (run-off.log, README.md), returns/in2-44/layer_check.py
(r5), packets/dia-20261206-1910/in2-5-cont/LAYER-MAP.md and
.../gorav-headers-48ebddc/ (Package.swift + sources), all READ.

Rule basis (READ, returns/in2-44/layer_check.py): FAIL only when a mapped
library target depends on a strictly higher layer (line 355:
LAYERS.index(dst) > LAYERS.index(src)); same-layer is allowed.
executableTarget and testTarget are exempt and never WARN (header r3.2).
Only unmapped .target/.systemLibrary WARN (r3.2). FAIL comes from
Package.swift target dependencies; "// Uses:" headers are WARN-only.

## Decision table

| target | class | layer | evidence line (READ) |
|---|---|---|---|
| GorAVTestPixelEvidence | TABLE GAP | L3 | Package.swift:14 `.target(name: "GorAVTestPixelEvidence", path: "Tests/GorAVTestPixelEvidence")` (no dependencies) |
| BridgeDemux | TABLE GAP | L1 | Package.swift:50 `.target(name: "BridgeDemux", path: "Tests/labs/p-a1-r2/Sources/BridgeDemux")` (no dependencies) |
| StereoLookNativeContract | TABLE GAP | L0 | Package.swift:172 `.target(name: "StereoLookNativeContract", path: "Sources/StereoLookNativeContract")` (no dependencies) |

## Per target

GorAVTestPixelEvidence — TABLE GAP, propose map text: L3 segment gains
"GorAVTestPixelEvidence". Edges out: none (Package.swift:14, READ above).
Imports: `Tests/GorAVTestPixelEvidence/PixelEvidence.swift:5:import Foundation`
(READ); header comment line 3: "Uses: Foundation; ImageIO + CoreGraphics on
Darwin only" (system frameworks, not target edges; WARN-only prose per r5).
Edges in: Package.swift:13 testTarget PhotonPresenterProducerTests, :17
executableTarget n6-native-tests, :57 executableTarget e1-vt-live-gate (all
READ) — all exempt kinds, so no edge can break a rule at any layer.
Why L3: typed pixel evidence (numeric diff, PNG artifacts) for the render
layer's native tests (its consumers test GorAVMetalPresenter/L3); no product
edge exists. (A GorAVLab-style non-product bucket, per the map's Lab*.swift
prose, would also hold; one line asked, L3 given.)

BridgeDemux — TABLE GAP, propose map text: L1 segment gains "BridgeDemux".
Edges out: none (:50, READ above). Imports: five files, all
`import Foundation` at :1 (READ: Cursor.swift, Demuxer.swift, MKVDemuxer.swift,
MP4Demuxer.swift, Types.swift). Edges in: Package.swift:51
`.target(name: "BridgeVTDecode", dependencies: ["BridgeDemux"], ...)` (READ) —
BridgeVTDecode is L1 in the map; mapped at L1 the edge is same-layer, allowed
(rule line 355 is strict >). Also :53 testTarget, :54 and :144
executableTarget dependents (exempt). Why L1: the map's L1 is verbatim
"media (demux, decode, convert)" and the files are MKV/MP4 demuxers. Lives
under Tests/labs/p-a1-r2/ but is a real dependency of mapped L1 product code,
so it needs the entry (the F4 case).

StereoLookNativeContract — TABLE GAP, propose map text: L0 segment gains
"StereoLookNativeContract". Edges out: none (:172, READ above). Imports:
`Sources/StereoLookNativeContract/StereoLookContract.swift:1` and
`StereoLookDistanceTrace.swift:1: import Foundation` (READ). Edges in:
Package.swift:171 `.target(name: "GorAVPlaybackCore", dependencies:
["GorAVCAtomics", "GorAVCore", "GorAVNativeProbeKit",
"StereoLookNativeContract"], ...)` (READ) — GorAVPlaybackCore is L2; mapped at
L0 the edge L2 -> L0 points down, allowed. Why L0: the copy's own header
comment says the content is structs moved from
GorAVPlaybackCore/StereoLookProducer.swift ("(4 structs)",
StereoLookContract.swift:15, READ) — pure value types, L0's definition.

## Headers-copy thickness

Thin (the three targets total 113 lines: PixelEvidence.swift 5, BridgeDemux
3-45 per file, StereoLookNativeContract 24+14) but sufficient for this
decision: the decisive evidence is complete — the real Package.swift (235
lines) and every import line (a Swift module's cross-target type use requires
its import, and import lines survive in a headers copy). What the copy cannot
show is implementation-level type use beyond imports; layer_check's own r5
notes the gorav tree has 0 "// Layer:" headers and treats "// Uses:" as
WARN-only prose, so that thinness changes no classification here.

secret scan: clean
