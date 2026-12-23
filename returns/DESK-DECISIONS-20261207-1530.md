# Desk decisions, round 2026-12-07 ~15:30 (decision only; goreda integrates)

Mirror: returns/1ns-7..10 are the files of bundle queue-1ns-returns-2 (G1020). Text taken from the lab page, sha256 of each of the six files recomputed here equals the page value (EXECUTED). Bundle bytes not read. The in2 returns H-0797..H-0803 are judged from the lab entry text only; their bytes are not on the bridge and were not read by the desk (sha256 in the entries not verified).

## 1ns returns (G1020)
| Row | Return | Decision | Reason |
| --- | --- | --- | --- |
| 1ns-7 | RETARGET.md | INTEGRATE | Cards 08, 16, 19, 20 look already applied: retarget to "reconcile, then close or narrow". Card 13 Knaben path exists (corrects 1ns-3). Needs from owner: ExportLeasePixelSource, ExportStartAssembly, PlayerPeerObservation files; objects 68db5274 and 3c8a65bc; card 07/09 premise (replace-on-attach in one process, or two processes). Row 1ns-11 re-reads its cited lines. |
| 1ns-8 | LEDGER-PATCH.tsv + README | INTEGRATE the 12 patched rows (9 EmbeddedSession->GorAVEmbeddedSession, CMD-sub-add, CAP-host-geometry-gate, PROP-geometry). Other rows stay: check on main. Evidence text only, no state value touched. |
| 1ns-9 | CameraWireframeChecks.swift, CameraPipLayoutChecks.swift | REVISE (hold): NOT_COMPILED, and the lab flagged one repair at line 92 without saying what. Row 1ns-15 reviews it; goreda compiles on the Mac after that. |
| 1ns-10 | TAG-SITES.md | INTEGRATE | Finding 0: nothing calls the state machine yet. Feed it from seekCounter (E:1001), never tracker.generation. Needs a tag: rows 1, 4, 5, 15, 17, 19, 21. Rows 3, 8, 20 untaggable. Owner decision R5: audio-track re-anchor in or out of M1b. Lines are from the snapshot; recheck on 48ebddc. |
Provenance: attributed to the owner, 2026-12-07, source not recorded in the tree.

## in2 returns (H-0797..H-0803)
| Row | Return | Decision |
| --- | --- | --- |
| in2-9 r2 (H-0797) | MeshTriangles | INTEGRATE: 8 assertions PASS, 0 edges and 0 triangles without a mirror, matches the desk count. |
| in2-5 v2 (H-0798) | layer_check.py, fixture, logs | INTEGRATE as evidence, with a revise: it is Dec 6 evidence not re-run. Real run on 48ebddc: exit 1, 2 upward edges (GorAVFFmpegAdapter L1 -> GorAVPlaybackCore L2; GorAVMetalPresenter L3 -> GorAVMacShell L4), 116 WARN. Next: in2-14 applies the 1ns-5 fixes. 1ns-5 moves to r2 once these whole files are on the bridge. |
| in2-12 (H-0799) | WireFrameStep | INTEGRATE. wireWeight drives only the font axis (proposal 100...900); the product caller is goreda's wiring. |
| in2-1 r3 (H-0800) | SeekLandingStateMachine | INTEGRATE the tag change and the strict 10.0 deadline. Open for goreda: frame0 gate still fails at >= (not unified). Call sites not wired; see 1ns-10 finding 0. |
| in2-P1 r2 (H-0801) | CameraPipLayout | INTEGRATE. The harness shim is not part of the paste-in. |
| in2-P2 r2 (H-0802) | MaskSmoother | INTEGRATE. Goreda picks changeReference (smoothedState default or previousRaw). Check the target is internal (public dropped unverified). |
| in2-2 v2 (H-0803) | shader twin | INTEGRATE GLSL (unchanged, byte-equal). MSL stays HELD: fragment entries NOT WIRED and no compile check yet; the HOOKED_pos/size and target_size contract is owner/architect input. |

## REACH
in2-12 composes 7, 8, 10; goreda wires it into the wire overlay. in2-P1 r2 and P2 r2 have a paste-in target in the product. in2-1 r3 has no call site (1ns-10 finding 0). in2-9 triangles have no fill caller yet.
