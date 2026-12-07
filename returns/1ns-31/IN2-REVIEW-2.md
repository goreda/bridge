# IN2-REVIEW-2 (1ns-31): review of returns/in2-30..34

Lab 1ns, row 1ns-31, issued by goreda via bridge desk. Bridge HEAD 13c3804b5843c50f9c3ec99aaea3d5a571d055b2. Public repo, Linux, read-only. This is a table about in2 returns, not in2 work. No Swift was compiled or run here: every PASS-count and test claim is READ from README and TEST-LOG.txt text (read-only), not re-executed. sha256, grep and diff results are EXECUTED on Linux against the bridge clone. Order: in2-31 and in2-34 first, then 30, 32, 33.

Reference for check (a): the bridge now has returns/in2-10, 18, 23, 24, 26, 27, so every "unchanged" file below is compared with a standalone earlier file (full sha256 compared, first 16 shown), and also agrees with returns/in2-29/MANIFEST.tsv where a row exists.

Verdict key: PASS, FAIL (file:line), NOTE (owner should know), n/a.

## in2-31 StampQuads (A1, WL-8)
| file | claimed source | sha256[:16] this return | sha256[:16] earlier file | (a) |
|---|---|---|---|---|
| WireStroker.swift | in2-10 | 00b24cd5f4ace885 | 00b24cd5f4ace885 (returns/in2-10) | PASS |
| WireGlyphRun.swift | in2-23 | edd93d50ddfe2715 | edd93d50ddfe2715 (returns/in2-23; also in2-25, in2-28) | PASS |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 30; TEST-LOG.txt 30 PASS lines, 0 FAIL, ends ALL PASS (READ) |
| (c) Date/ProcessInfo/FileManager/print in product files | PASS | StampQuads, WireStroker, WireGlyphRun: no match. No test enum in them |
| (d) type collisions | PASS | StampQuads is new, no other return declares it. WireStroker and WireGlyphRun repeat byte for byte |

## in2-34 FaceHoldMachine r2
| file | claimed source | sha256[:16] this return | sha256[:16] earlier file | (a) |
|---|---|---|---|---|
| FaceHold.swift | in2-24 | 0de679a51fb00118 | 0de679a51fb00118 (returns/in2-24) | PASS |

FaceHoldMachine.swift (79df2cef) is a changed file by design (in2-24, 25, 28, 30 all hold 04a990dc), not an unchanged claim. FaceHoldMachineR1Reference.swift (81a0b995) is new test support. SHA256SUMS in the folder: all 6 lines match (EXECUTED).

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 59; TEST-LOG.txt 59 PASS lines, 0 FAIL, ALL PASS (READ). 35 earlier + 24 new as README says (the "byte-identical to in2-24 log" claim was not re-diffed here) |
| (c) grep | PASS | FaceHoldMachine.swift:1 and FaceHoldMachineR1Reference.swift:1 only mention "no Date" in a header comment; no code match. FaceHold.swift clean. No test enum or print |
| (d) type collisions | FAIL (NOTE level) | FaceHoldMachine is declared in in2-24, 25, 28, 30 (04a990dc) and in2-34 (79df2cef): same public name, different bytes. Both cannot be in one target. r2 replaces r1 as intended, but in2-30 ships r1 and in2-33 builds against in2-28's r1. FaceHoldMachineR1 (the renamed copy) collides with nothing |

## in2-30 WireLogCollector
| file | claimed source | sha256[:16] this return | sha256[:16] earlier file | (a) |
|---|---|---|---|---|
| FaceHold.swift | in2-24 | 0de679a51fb00118 | 0de679a51fb00118 (in2-24) | PASS |
| FaceHoldMachine.swift | in2-24 | 04a990dccffe288c | 04a990dccffe288c (in2-24) | PASS |
| HandInputChoice.swift | in2-26 | a61cc02ea12d8f78 | a61cc02ea12d8f78 (in2-26) | PASS |
| EyeRectResolver.swift | in2-27 | 4b915625bb1226ac | 4b915625bb1226ac (in2-27) | PASS |

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 17; TEST-LOG.txt 17 PASS lines, 0 FAIL, ALL PASS (READ) |
| (c) grep | PASS | FaceHoldMachine.swift:1 comment only ("no Date"). WireLogCollector, HandInputChoice, EyeRectResolver, FaceHold: no match. No print, no test enum |
| (d) type collisions | PASS with NOTE | WireLogCollector is new. FaceHoldMachine here is r1 bytes, collides with in2-34 r2 (see in2-34). Others repeat byte for byte |

## in2-32 SeekLandingStateMachine r4
| file | claimed source | sha256[:16] this return | sha256[:16] earlier file | (a) |
|---|---|---|---|---|
| SeekTagAdapter.swift | not stated as unchanged; compared with in2-18 | bcf004e3e7fbf1cd | bcf004e3e7fbf1cd (in2-18) | PASS (same bytes as in2-18; in2-13 is 025cad61) |
| SeekLandingStateMachine.swift | changed file (r4) | 313aa5c0a153946e | a34dc6ee21b28bab (in2-18, r3) | n/a, differs by design |

README claims "123 earlier PASS lines unchanged"; not re-diffed. SHA256SUMS in folder: all 6 lines match (EXECUTED).

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 164; TEST-LOG.txt 164 PASS lines, 0 FAIL, ends "ALL PASS (r4)" (READ) |
| (c) grep | FAIL | returns/in2-32/SeekLandingStateMachine.swift:372 and :373 (print of FAIL / PASS), :702 (print of ALL PASS), inside `public enum SeekLandingTests` (starts :369) in the module file, not main.swift. Same finding as 1ns-27 had for in2-18 (then :327, :330, :331, :660). No Date/ProcessInfo/FileManager. ExactElapsed.swift and SeekTagAdapter.swift clean |
| (d) type collisions | FAIL (NOTE level) | SeekLandingStateMachine, SeekLegEvent, SeekLegEffect, SeekLegPhase, Frame0Poll, SeekLandingTests are declared in in2-1, 1-r2, 1-r3, 13, 18 and 32 with three or four byte versions (r4 = 313aa5c0). One of them goes into a target. SeekTagAdapter differs between in2-13 (025cad61) and in2-18/32 (bcf004e3). ExactElapsed is new |

## in2-33 Wire90Frames (test support)
| file | claimed source | sha256[:16] | (a) |
|---|---|---|---|
| none | README says inputs are bridge copies of in2-28, in2-26, in2-27, not re-returned | | n/a. The folder has no copy to compare. All named inputs exist on the bridge (in2-28 has the 11 files, in2-26, in2-27) |

SHA256SUMS in folder: all 4 lines match (EXECUTED).

| check | verdict | evidence |
|---|---|---|
| (b) PASS count | PASS | README 9; TEST-LOG.txt 9 PASS lines (frame table lines excluded), 0 FAIL, ALL PASS (READ) |
| (c) grep | PASS | Wire90Frames.swift: no match. No print, no test enum |
| (d) type collisions | PASS with NOTE | Wire90Frames is new. Its build line uses FaceHoldMachine from in2-28 (r1, 04a990dc), not in2-34 r2 |

## Count line
5 returns reviewed. (a) 8 unchanged-file hashes compared (in2-30: 4, in2-31: 2, in2-34: 1, in2-32 SeekTagAdapter: 1 vs in2-18), all PASS; in2-33 n/a (no copies in folder). (b) 5 of 5 match README (30: 17, 31: 30, 32: 164, 33: 9, 34: 59); 0 FAIL lines anywhere. (c) 1 FAIL: in2-32 SeekLandingStateMachine.swift:372, 373, 702 (test enum from :369); 4 PASS (in2-30, 31, 33, 34); header comments at in2-30 and in2-34 FaceHoldMachine.swift:1 and FaceHoldMachineR1Reference.swift:1 mention "Date" in prose only. (d) Two name families with different bytes that touch these returns: FaceHoldMachine (r1 vs in2-34 r2) and the Seek family (in2-32 r4 vs earlier versions; SeekTagAdapter in2-13 vs in2-18/32). Other collisions on the bridge (CameraPipLayout, MaskSmoother, GorAVLogLines, PollDiff, MeshTriangles in2-9 vs 9r2, VRMSLGenerator, WireFrameStep) are older returns and not part of this row.

Not done / not measured: no Swift compile or run, so no check that any return builds or that the logged PASS counts reproduce; no check that all five build in one target (in2-30 and in2-34 cannot share one); main.swift files not reviewed for collisions (each has top-level code); the in2-34 claim that 35 lines match the in2-24 log and the in2-32 claim that 123 lines match in2-18 were not diffed; no check against gor tip ffb1ee73; the secret scan was a grep for key, secret, password and token words over in2-30..34 (only prose hits such as "tokens" in EyeRectResolver.swift:5, 6, 41, 42).
