# IN2-REVIEW (1ns-27): review of returns/in2-18..24

Lab 1ns, row 1ns-27, issued by goreda via bridge desk. Bridge HEAD 353ccbba3c9a7422b93b030c20f5d7ade13004e5. Public repo, Linux, read-only. This is a table about in2 returns, not in2 work. No Swift was compiled or run here: every PASS-count and test claim below is READ from the README and TEST-LOG.txt text (read-only), not re-executed. sha256, grep and diff results are EXECUTED on Linux against the bridge clone.

Reference for check (a): the bridge clone has no returns/in2-7, 8, 9, 10, 12, 13, 14, 17 or in2-1r3 folders. The only reference hashes for those files are in returns/in2-29/MANIFEST.tsv (lab-written, mirrored on the bridge). So (a) compares the byte hash of each file in in2-18..24 with the MANIFEST row of the in2-N it says it copies. That proves the manifest agrees, not that the original file was re-read. Where a same-named file exists in another bridge folder it is also compared (EXECUTED).

Verdict key: PASS, FAIL (with file:line), NOTE (not a failure, owner should know).

## in2-23 WireGlyphRun (WL-8), first
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| WireStroker.swift | in2-10 | 00b24cd5f4ace885 | 00b24cd5f4ace885 | PASS |
| HandDepthStyle.swift | in2-8 | 484bb30a4320ab5f | 484bb30a4320ab5f | PASS |
| MeshTriangles.swift | in2-9r2 | b0eba13e1e0d4cab | b0eba13e1e0d4cab | PASS |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README says 27 PASS; TEST-LOG.txt has 27 lines starting PASS, 0 FAIL, ends ALL PASS (READ) |
| (c) Date/ProcessInfo/FileManager/print outside main.swift | PASS | no match in WireGlyphRun, WireStroker, HandDepthStyle, MeshTriangles; only `import Foundation` |
| (d) API collisions | PASS | top-level types: WireGlyphRun, WireStroker, HandPoint, HandDepthStyle, MeshTriangles. None repeated by another return with different bytes |

## in2-24 FaceHoldMachine (WL-34), first
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| FaceHold.swift | in2-7 | 0de679a51fb00118 | 0de679a51fb00118 | PASS |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 35; TEST-LOG.txt 35 PASS lines, 0 FAIL, ALL PASS (READ) |
| (c) grep | PASS | FaceHoldMachine.swift:1 only mentions "no Date" in a comment; no code match. FaceHold.swift clean |
| (d) API collisions | PASS | FaceHoldMachine, FaceHold. Nested Reason/Mode/Config/Input/State/Output are inside the struct, no clash. FaceHold is the same bytes as in2-21 |

## in2-21 WireFrameStep r2
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| WireCropVariants.swift | in2-17 | 2f0e0a3bb2070a51 | 2f0e0a3bb2070a51 | PASS |
| FaceHold.swift | in2-12 | 0de679a51fb00118 | 0de679a51fb00118 | PASS |
| HandDepthStyle.swift | in2-12 | 484bb30a4320ab5f | 484bb30a4320ab5f | PASS |
| WireStroker.swift | in2-12 | 00b24cd5f4ace885 | 00b24cd5f4ace885 | PASS |

Note: WireFrameStep.swift is a changed file (in2-21 45ebf9b9, in2-25 1f8c7a9b, in2-28 9327a5d7 differ by design; not an unchanged claim).

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 29; TEST-LOG.txt 29 PASS lines, ALL PASS. NOTE: README says 13 earlier + 16 new, packet said 15 (README flags it) |
| (c) grep | PASS | no match outside main.swift |
| (d) API collisions | PASS | WireFrameStep, WireCropVariants, FaceHold, HandDepthStyle, WireStroker, HandPoint. WireStroker.Point and TriangleShade.Point are nested in different structs |

## in2-22 TriangleShade
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| MeshTriangles.swift | in2-9r2 | b0eba13e1e0d4cab | b0eba13e1e0d4cab | PASS |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 30; TEST-LOG.txt 30 PASS lines, ALL PASS (READ) |
| (c) grep | PASS | none outside main.swift (note: fixtures use random triangles in main.swift only) |
| (d) API collisions | PASS | TriangleShade, MeshTriangles |

## in2-18 SeekTagAdapter r2
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| SeekLandingStateMachine.swift | in2-13 | a34dc6ee21b28bab | a34dc6ee21b28bab | PASS vs MANIFEST rows in2-13 and in2-1r3 (both equal) |

NOTE for (a): returns/in2-1-r2/SeekLandingStateMachine.swift (4b1ce491) and packets/dia-20261207-1415/in2-1r3/SeekLandingStateMachine.swift (4b1ce491) differ from this file (a34dc6ee). The packet folder named in2-1r3 holds the r2 bytes. The 243 line diff is the r3 change, so the README claim "same bytes as in2-13 and in2-1 r3" holds only against the MANIFEST, not against any file on the bridge.

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 123; TEST-LOG.txt 123 PASS lines, ALL PASS (READ). 97 earlier + 26 new, as README says |
| (c) grep | FAIL | returns/in2-18/SeekLandingStateMachine.swift:330 and :331 (print of FAIL/PASS) and :660 (print of ALL PASS), inside `public enum SeekLandingTests` (starts :327) in the module file, not main.swift. No Date/ProcessInfo/FileManager. SeekTagAdapter.swift clean. The test enum would ship in the product target and print |
| (d) API collisions | PASS with NOTE | SeekTagAdapter, Frame0Poll, SeekLegEvent, SeekLegEffect, SeekLegPhase, SeekLandingStateMachine, SeekLandingTests: no other return declares them. SeekTagAdapter.Result/Drop/Tag are nested. SeekLandingTests is public and generic-sounding |

## in2-19 GorAVLogLines r2
| check | verdict | evidence |
|---|---|---|
| (a) unchanged files | n/a | no unchanged-copy file in the folder (README refers to in2-15 whole file; no in2-15 on the bridge) |
| (b) PASS count | PASS | README 52; TEST-LOG.txt 52 PASS lines, ALL PASS (READ) |
| (c) grep | PASS | none outside main.swift |
| (d) API collisions | PASS | GorAVLogLines (enum), nested P95Window |

## in2-20 ci/layer-check.sh (python and sh, not Swift)
| file | claimed source | sha256[:16] this return | sha256[:16] reference | (a) verdict |
|---|---|---|---|---|
| layer_check.py | in2-14 | aa33f32e03c6f57e | aa33f32e03c6f57e | PASS (layer_check.py) |
| ci/layer_check.py | in2-14 | aa33f32e03c6f57e | aa33f32e03c6f57e | PASS (also identical to layer_check.py in the same folder) |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | NOTE | README says 3 required cases plus 5 extra = 8 cases. TEST-LOG.txt has 11 PASS lines (the 8 cases split into some two-line checks) plus an 8-row exit table, ALL PASS. TEST-LOG-fixtures.txt has 17 PASS lines, ALL PASS, README gives no count for it. No stated number is contradicted, but 8 vs 11 is not matched line for line (READ) |
| (c) grep | n/a | no Swift module. ci/layer-check.sh and the .py read files by design (report-only checker, not product code) |
| (d) API collisions | n/a | no Swift names. File names layer_check.py and ci/layer_check.py are the same bytes |

## Count line
7 returns reviewed. (a) PASS on every manifest comparison (10 Swift file hashes plus 2 layer_check.py copies, 12 in all); caveat: reference is the lab MANIFEST, not a standalone file for in2-7, 8, 9r2, 10, 12, 13, 14, 17, 1r3. (b) 6 of 6 Swift returns match README count (18: 123, 19: 52, 21: 29, 22: 30, 23: 27, 24: 35); in2-20 NOTE. (c) 1 FAIL (in2-18, SeekLandingStateMachine.swift:330, 331, 660), 5 PASS, in2-20 n/a. (d) 0 collisions across the seven; identical copies of FaceHold, HandDepthStyle, WireStroker, MeshTriangles repeat byte-for-byte and are one file each in a merged target.

Not done: no Swift compile or run, no check that all seven build in one target, no check of the main.swift files (each has top-level code, so more than one in a target would clash; they are test drivers), no secret-content review beyond the grep above, no check against the real gor tip ffb1ee73.
