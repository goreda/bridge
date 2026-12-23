# Desk decisions, round 2026-12-07 ~15:00 (decision only; goreda integrates)

Rule: a lab claim is not acceptance. Mirror: returns/1ns-1..6 are the six files of bundle queue-1ns-returns.tgz (G1018, sha256 a41149a0..., 19,569 bytes). Each file text was taken from the lab's page and its sha256 recomputed here equals the sha256 the page lists (EXECUTED for all six). The tgz bytes were not read.

## 1ns returns
| Row | Return | Decision | Reason |
| --- | --- | --- | --- |
| 1ns-1 | AUDIT.md | INTEGRATE as the audit of record | Its verdicts become the revise rows in2-1r3, in2-P1r2, in2-P2r2. in2-3 integrate. in2-2 v2: GLSL part now, MSL after goreda's compile check. P3: two one-line owner decisions (torrentStopped bucket; >= vs >). |
Provenance: attributed to the owner, 2026-12-07, source not recorded in the tree.
| 1ns-2 | STALE.md | INTEGRATE | Desk re-read Wireframe.swift at the tip: storeKeys has 5 keys (line 535), initial/showAll/save follow storeKeys, faces<T> is generic (line 573). #1-#6 confirmed. Port goes to row 1ns-9. #7 and #8-#14 need the file that declares ThreeDDiskLine / CameraPipFormat, not in the packet. |
| 1ns-3 | RECITE.md | INTEGRATE with a revise note | 14 verdicts, 8 TRUE, 6 STALE. Several TRUE rows carry UNKNOWN symbols because the cards name none. Row 1ns-7 asks for the symbols and retargets. Sha and blob checks are useful as written. |
| 1ns-4 | LEDGER-CHECK.md | INTEGRATE | Desk grep of the snapshot LEDGER.tsv confirms the cited rows (PROP-eof-reached cites markEndOfStream; CAP-metal-stage-list and ENGINE-E3-render-order cite RenderStageList). The patch is row 1ns-8. Findings stay "checked on the snapshot, main not read". |
| 1ns-5 | REVIEW.md | PARTIAL, keep open | Blocked on returns/in2-5 (three layer_check files) which are not on the bridge. Points 1 and 2 (GorAVAudioClock vs GorAVAudioClockSwift; exempt executables and tests) are usable now. |
| 1ns-6 | M1A-PLACEMENT.md | INTEGRATE | Placement table is complete: open at GorAVEmbeddedSession.swift:562-563, decode at ShellFrameSource.swift:160, present at MetalRenderer.swift:1496 or MetalPresenter.swift:361. Open: the three line numbers are from the snapshot, recheck on gorav main. |

## in2 returns (H-0792..H-0796; summaries read, bytes not seen by the desk)
| Row | Decision |
| --- | --- |
| in2-7 FaceHold | INTEGRATE |
| in2-8 HandDepthStyle | INTEGRATE the module; no visible effect until the product supplies joint z (open question for the owner) |
| in2-9 MeshTriangles | REVISE: its mirror map was wrong. Correct map is in packet in2-9r2; with it the desk found 0 edges without a mirror. Do not edit the edge table. |
| in2-10 WireStroker | INTEGRATE |
| in2-11 WireFitFixtures | INTEGRATE. Open: centre-cover or tracked crop, decided by the next owner 3D log. |

## REACH
in2-7, in2-8, in2-10, in2-11 have no caller in the product yet (pure modules). Caller row: in2-12 composes them into one frame step; goreda wires that step into the wire overlay. in2-3 and in2-2 GLSL: reach is gorav P11/P12 and P23, still no call site in the app.
