# 1ns-28 COMPOSE-REVIEW: review of returns/in2-25..28 (composition into WireFrameStep, A1)

Lab: 1ns. Row: 1ns-28 (QUEUE-1NS.md rank 2), packet packets/dia-20261207-1415/1ns-28/TASK.md.
Source: public bridge repo goreda/bridge at HEAD 353ccbba3c9a7422b93b030c20f5d7ade13004e5, read-only clone on Linux.
This is a read-only review table of in2 returns. It is not a claim of in2 work. Nothing here was changed or pushed.

## Labels used
- READ-ONLY: I read the file text or ran diff/grep/wc on it.
- EXECUTED on Linux: only diff, grep, wc, sha256sum.
- NOT_RUN: compiling or running any Swift. No Swift compiler was available in this lab session, so no in2 test main was built or run by 1ns. Every PASS count below is the author's own claim copied from the in2 README or TEST-LOG, not re-measured.
- No product behaviour was mocked.

## The five checks

| # | Check | Result | Evidence (file:line) | Label |
| --- | --- | --- | --- | --- |
| a | in2-28 WireFrameStep.swift differs from in2-25 WireFrameStep.swift only by the fill fields | YES, 4 hunks, all fill-related (hunk 1 is a header comment). 10 lines added, 1 changed, 0 deleted. 154 lines to 164 lines. | in2-28/WireFrameStep.swift:4, 34-38, 75-76, 125-127 against in2-25/WireFrameStep.swift:4, 31-33, 67-74, 115-121. Hunks listed below. | EXECUTED diff, wc |
| b | r2 and r3 reference copies are used only by test mains, not by product files | YES. The type names WireFrameStepR2 and WireFrameStepR3 occur only in their own reference file and in main.swift. No product file refers to them. in2-28/WireFrameStepR3Reference.swift equals the in2-25 WireFrameStep.swift apart from the type name and one added header line (sed rename then diff: 1 line differs). | R2: in2-25/WireFrameStepR2Reference.swift:1-2, :8; main use in2-25/main.swift:101, 102, 103, 112, 115 (5 lines). R3: in2-28/WireFrameStepR3Reference.swift:1-2, :8; main use in2-28/main.swift:5, 15, 16, 22, 34 (5 lines). Both files say TEST-ONLY on line 1. grep over every non-main .swift in in2-25 and in2-28 finds no other use. | EXECUTED grep, diff |
| c | every default in Input keeps the r2 output (equality tests) | YES by test text, chained. in2-25 proves r3 with new inputs absent equals r2. in2-28 proves fill off equals r3. So fill off and the r3 inputs absent equal r2 by transitivity. Defaults: cropMode .centreCover (:18), trackedCentre 0.5/0.5 (:20), cropWindow nil (:22), cropAspect 16/9 (:24), face nil (:26), meshPoints nil (:29), meshWeight 0.5 (:31), glyphConfig nil (:33), fill nil (:36), meshZ nil (:38), all in in2-28/WireFrameStep.swift. Gaps noted below. | in2-25/main.swift:110 (10 cases, field by field), :112-120 (30 frames carried state), default checks at :65, :66. in2-28/main.swift:22-25 comparison function, :33 (6 cases), :34-41 (30 frames), :43 (fill nil by default). Author log: in2-25/TEST-LOG.txt 53 PASS lines, in2-28/TEST-LOG.txt 20 PASS lines. | READ-ONLY (tests read; author's EXECUTED claim, NOT_RUN by 1ns) |
| d | the three judgment calls appear once each and are parameters | PARTIAL. Missing z = 1.0: once, parameter (yes). Mesh weight 0.5: once in product, parameter (yes). Winding by sorted role name: defined once, NOT a parameter. | Missing z: in2-28/TriangleShade.swift:12 (comment), :35-36 (property), :43 (default `missingZValue: Double = 1.0`), :52 (use). Param test: in2-28/main.swift:53 (0.6 passed). Mesh weight: in2-28/WireFrameStep.swift:31 (`meshWeight: Double = 0.5`), used :119. The same literal is again at in2-28/WireFrameStepR3Reference.swift:32 (test-only copy) and in2-25/WireFrameStep.swift:31 (the superseded file). Winding: vertex order comes from the sort at in2-28/MeshTriangles.swift:14 and is documented at in2-28/WireFrameFill.swift:5-7, consumed at :23 (t.roles). No Input field or argument chooses the winding. A caller can only flip it by mirroring the positions. | EXECUTED grep, READ-ONLY |
| e | in2-26 and in2-27 take no dependency on any other in2 file | YES. Each has one product file plus main.swift. Only import is Foundation. No other in2 type name appears. The only "in2-" text is the self-reference in line 1 of each file and README. Each README command builds its two files alone. | in2-26/HandInputChoice.swift:20 (import Foundation), :1 (self ref); in2-26/main.swift:1-3; in2-26/README.md:7. in2-27/EyeRectResolver.swift:19, :1; in2-27/main.swift:1-3; in2-27/README.md:6. Grep for FaceHold, HandDepthStyle, WireStroker, WireFrame*, MeshTriangles, TriangleShade, WireGlyph, WireCrop and for the other module's name finds nothing in either folder. | EXECUTED grep |

Count line: 5 checks; 4 YES (a, b, c, e), 1 PARTIAL (d: 2 of 3 judgment calls are parameters, winding is not). 0 NO. 0 of the in2 Swift mains compiled or run by 1ns.

## Check a: every hunk of diff in2-25 vs in2-28 WireFrameStep.swift (4 hunks)
1. @@ -1,7 +1,7 @@ line 4: header comment gains "r3 part 2 in2-28: optional mesh fill (WireFrameFill)". 1 line changed. Comment only.
2. @@ -31,6 +31,11 @@ after line 33: adds `var fill: TriangleShade? = nil` and `var meshZ: [String: Double]? = nil` to Input with their comments. 5 lines added. Both defaulted to nil.
3. @@ -67,6 +72,8 @@ after line 74: adds `var fill: WireFrameFill.Output? = nil` to Output with a comment. 2 lines added. Defaulted to nil.
4. @@ -115,6 +122,9 @@ after line 124: adds `if let shade = input.fill { out.fill = WireFrameFill.compute(...) }`. 3 lines added. Runs only when fill is non-nil.
Result: nothing else moved. The stamp-run and machine code between hunks is unchanged. Line numbers in the file column are the in2-28 numbers for hunks 2 to 4 where hunk text is added.

## Notes and gaps (read-only observations, not changes)
- Check c: in2-28's comparison function compares fill off against r3 only (in2-28/main.swift:22-25). The link to r2 is by chain from in2-25/main.swift:110. In the in2-25 30-frame loop (:118) the comparison covers hold, picture, stamps and framesHeld, while the 10-case check at :110 covers more fields (hold, bones, palm, stamps, axis, picture, state). So a 30-frame bones/palm/axis match against r2 is not asserted by the test text.
- Check c: the in2-28 equality cases include one case with meshZ set to an empty table and fill nil (in2-28/main.swift:31). No case sets non-empty meshZ with fill nil.
- Check d: the 1.0 missing-z default lives in TriangleShade (in2-22), not in the in2-28 files that are new. The in2-28 README labels it PROPOSAL. REACH.md labels winding and missing z as proposals for goreda; mesh weight 0.5 is labelled PROPOSAL in the code comment at in2-28/WireFrameStep.swift:30.
- Check d: a winding parameter does not exist. If the owner wants to choose winding without remapping positions, that is a new parameter, a goreda decision.
- Check e: in2-26 and in2-27 are independent of the other in2 files, but they are also not wired to the step (README NOT_RUN lists wiring).
- Author claims, copied not re-measured: in2-25 53 PASS ALL PASS; in2-28 20 PASS ALL PASS; in2-26 27 PASS ALL PASS; in2-27 29 PASS ALL PASS; all Linux Swift 6.0.3, swiftc executable, not swift test, not Darwin.

## Not done / not measured
- No Swift build or run by 1ns, so no PASS count is confirmed here.
- No Darwin, no swift test, no view wiring, no real mesh z or winding data.
- Check b is about names in the in2-25 and in2-28 folders only. How goreda pastes files into the gor delivery tip was not checked (no access to ffb1ee73).
- Bundle sha256 values in REACH.md were not recomputed.
