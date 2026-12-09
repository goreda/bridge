# 1ns-145 second reader: in2-108 error case table. Lab: 1ns.
Bridge main 01f9bb3f. Public files only, no patch. EXECUTED on this box (Linux): sha, grep/sed counts, log reads. Swift NOT_RUN here.

## (a) sha256sum -c on returns/in2-108
EXECUTED: 57 of 57 OK, zero failures.

## (b) Error enums and cases in the 14 stack 2 files
EXECUTED (returns/in2-94/stack2): exactly 7 Error-conforming enums. Cases: ASSParser.ParseError 8, SRTParser.ParseError 7, VTTParser.VTTError 18, SubtitlePlan.RevisionError 1, SubtitleSidecarPlanRefusal 6, SubtitleSidecarRefusal 9 (two case lines, 5+4), SubtitleTrack.LoadError 2. Total 51. Matches 7 and 51. Note for the reader: a naive case-line count over-counts SidecarPlanRefusal (its description switch repeats the 6 names) and under-counts SidecarRefusal (multi-case lines); counted by declaration only.

## (c) missingText and the exhaustive switch
EXECUTED:
- VTTParser.swift: missingText only at :43 (declaration); no throw anywhere in the file. Dead in the module.
- compile-removal evidence: out/compile-removal-json/VTTParser_VTTError_missingText.json has errors []; out/compile-removal-counts.txt (51 rows) shows 0 only for this case; every other case gives >= 1 error on removal. Consistent with "declared, never thrown".
- vtt-parser-tests/main.swift: errTag switch at :14-34, 18 cases = all VTTError cases, no default; case .missingText at :26 exactly as cited.

## (d) Removal effects listed
EXECUTED, all four check out:
1. The test line vtt-parser-tests/main.swift:26 must go with the enum case (exhaustive switch, no default). The lab copy returns/in2-100/shapes100.swift:17 has the same case line.
2. No other file in snapshots/LATEST/gorav/Sources names VTTError or VTTParser (grep: only VTTParser.swift itself and vtt-parser-tests). Holds.
3. Fixture rows p-h3-empty-payload-first and -crlf expect err:missingText@4 (returns/in2-100/out-shapes-M0-swift6.txt:9,:12 and swift5 equivalents); the mismatch exists with or without removal. Holds.
4. VTTError is public (:32). Holds.

## (e) What the report does not say
1. The site-count caveat cuts both ways the report names (LoadError.unreadable 1 of 2 listed by the compiler; notDiscovered/unsupportedASS counted by name), but the counts file also shows ASSParser and SRTParser missingText at 1 reference each: those are live, and a reader grepping by name alone will mix the three missingText cases. The report warns about this in Other notes, good, but the (b) table itself does not mark it.
2. shapes100.swift's switch is cited for the same case line but its exhaustiveness is not stated (it has no default either; same removal effect).
3. The description switch at SubtitleSidecarPlan.swift:66-73 (6 cases, no default) is listed as "switched on in the module" for the plan refusal; verified here, fine, but the report does not mention that this switch is why removal of any of the 6 plan-refusal cases also breaks the module build inside its own file.
4. "I did not search all returns/" for lab coverage of the untested live cases (ASSParser.missingEventsFormat, SRTParser.missingBlockSeparator, and the three plan refusals): the gap is stated, not resolved.
5. Per-row site lines live only in out/table.tsv; the REPORT gives none, so a spot check needs the TSV.

## Result
All checkable claims verify: 7 enums, 51 cases, missingText dead with 0-removal-errors evidence, the exhaustive test switch at :26, and all four removal effects. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
