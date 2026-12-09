# in2-108: dead error cases in the stacked subtitle module. Lab: in2. Check card, no removal diff.
Bridge last read 2026-12-09 06:11 UTC (tip 20d9bbb7). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux. Darwin NOT_RUN.
Scope: the 14 files of returns/in2-94/stack2. Tests searched: snapshots/LATEST/gorav/Sources/*tests* (the product tests); lab programs under returns/ are not product tests. Full per-case table with file:line lists: out/table.tsv (51 rows).

## Method
- Cases: every enum in the 14 files that conforms to Error: 7 enums, 51 cases (out/scripts/scan.py, EXECUTED).
- Module references: for each case I deleted it from its enum in a copy and type-checked the 14 files with swiftc (51 runs, out/compile-removal-counts.txt, EXECUTED). Zero errors means the case is never named anywhere in the module. The compiler lists only some sites (LoadError.unreadable showed 1 of its 2), so counts of sites come from a line search of the same files, comment-stripped (out/table.tsv). Names shared by two enums (notDiscovered, unsupportedASS in the sidecar plan and session refusals) are counted by name, not by type, so those two rows over-count.
- A "throw or construct" site is a line that makes the value; a "switch or compare" site is a case pattern, catch, or ==. I read the lines of every row with fewer than 2 references and every switch.

## (a) Table by enum
| enum (file) | cases | thrown or built in the module | switched on in the module | switched or compared in tests |
| ASSParser.ParseError | 8 | all 8 (1 to 3 sites each) | none | 7 of 8 (expectThrows ==); missingEventsFormat none |
| SRTParser.ParseError | 7 | all 7 | none | 6 of 7; missingBlockSeparator none |
| VTTParser.VTTError | 18 | 17; missingText NONE | none | all 18, through one exhaustive switch (vtt-parser-tests/main.swift:18-34, errTag, no default) |
| SubtitlePlan RevisionError | 1 | generationExhausted at :286 and :300 | none | SubtitlePlanTests.swift:133 (catch) |
| SubtitleSidecarPlanRefusal | 6 | all 6 (.failure(...) in the plan) | description switch :66-73, exhaustive, no default | 3 of 6 by name (noExactSidecar, unsupportedASS, notDiscovered; two of these names are shared with the session refusal, so they may be session references); noSidecars, requestedTagAbsent, duplicateTag none |
| SubtitleSidecarRefusal | 9 | all 9 (SubtitleSidecarSession.swift:46-98; unsupportedSource at :49) | none | all 9 (cue-output-tests main.swift, e.g. :183, :200, :268-270, :312) |
| SubtitleTrack.LoadError | 2 | unknownFormat :44, unreadable :46 | Session :84 (if case LoadError.unreadable) | both (SubtitleTrackTests :66, :72) |

## (b) Declared and never thrown
Only VTTError.missingText (VTTParser.swift:43). Its last throw was removed by the in2-92 hunk (lines 0 loads). Zero module references (type-check EXECUTED, 0 errors on removal).
What removing it would touch (read, not applied):
1. vtt-parser-tests/main.swift:26, the line `case .missingText(let l): return "missingText@\(l)"`. errTag is an exhaustive switch with no default, so the case line must go with the enum case or the test does not compile. Same line in the lab copy returns/in2-100/shapes100.swift:17.
2. Nothing else in the module or in LATEST/gorav: no other file names VTTError or VTTParser (grep, Sources and Tests).
3. Fixture text that names it: in2-100 rows p-h3-empty-payload-* expect `err:missingText@4`, while the stack now returns `ok:2` (in2-100 report). That mismatch exists with or without the case, and the expectation strings need updating when the stack lands. Removing the case does not change it.
4. VTTError is a public type, so an outside caller that switches over all cases would also break. I found none in the tree I searched.
Leaving it costs nothing at run time; it is one unreachable case and one test line. If goreda wants it as a documented "never thrown" case instead, a comment is the cheaper change (not made).

## Other notes
- Thrown but no product test names them: ASSParser.missingEventsFormat (3 sites), SRTParser.missingBlockSeparator (1), SubtitleSidecarPlanRefusal noSidecars, requestedTagAbsent, duplicateTag. They are live code without a test, not dead cases. A lab program may cover some; I did not search all returns/.
- ParseError exists in both ASSParser and SRTParser with the same case names (missingText, badTimestamp, endNotAfterStart): a search by name alone mixes them. The VTT case name missingText also matches those two; that is why a plain grep of the tree shows hits for it.
- NOT_RUN: compiling the product tests with the case removed (tests read, not built); Darwin; modules outside the 14 files.
