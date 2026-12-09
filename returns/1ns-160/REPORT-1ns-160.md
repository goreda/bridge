# 1ns-160 REPORT: second reader of in2-127, in2-129, in2-130. Bridge main 0aa3c499. TASK sha 5659568d (1345 B). Lab 1ns.
Read-and-compare only. EXECUTED: sha256sum -c, file reads, greps, sed line reads on the public snapshots. NOT_RUN (prerequisite): builds, runs, patches (reading card); Swift on this box (no toolchain); Darwin (no Mac).
Destination line from commit 957e378e, carried as written (unverified bridge text): "goreda integrates onto the delivery branch, except returns for files under Packages/gorav, which go to team 2 / goreda-gorav and land on goreda/gorav main; the delivery branch gets them only through a later vendor refresh."

## (a) sha256sum -c
| return | files | result |
| in2-127 | 1 | OK |
| in2-129 | 3 | OK |
| in2-130 | 1 | OK |

## (b) six rows of in2-127 vs the cited module lines (snapshots/LATEST/gorav)
| # | row | cited evidence | verdict |
| 1 | row 1: String(data:encoding:.utf8) SubtitleTrack:45; BOM drops ASS:84, SRT:30, VTT:213 | Track:45 has the call; ASS:84 and SRT:30 drop FEFF; VTT drop is at :214, :213 is the scalars array line | ok with one off-by-one cite |
| 2 | row 3: contentsOfDirectory AutoLoad:36, sorted at :76 | both lines read, exact match | ok |
| 3 | row 4: AutoLoad:46-47 comment, :57-58 attributesOfItem | comment says corelibs-foundation differs by release; :57-58 read the type attribute | ok |
| 4 | row 7: SidecarSession:50, 56, 60 standardizedFileURL.resolvingSymlinksInPath | all three lines carry the exact call chain | ok |
| 5 | row 13: replacingOccurrences ASS:86-87, SRT:32-33 | code replaces "\r\n" then "\r", both with "\n"; the cell shorthand writes the second argument as "\r" | lines ok, shorthand misreads |
| 6 | row 17: FNV over utf8, SubtitlePlan:137-164 | :138-139 hold the FNV offset basis and prime, feedText walks s.utf8 | ok |

## (c) SUPERSEDED-in2-129.md cells vs the cited returns
1. D3 duplicate id: in2-106 case 3 corrects in2-92 finding 4 (add, both kept, 6.3 picks the last); reissue carries the correction, src 106. ok.
2. Header "D3 no (findings only)": original in2-124 line 3 confirmed; in2-106 built and measured 9 options (A1-D3 + ALLSPEC, 9 of 9 EXECUTED); reissue marks D3 yes [R129]. ok.
3. Unknown region reference: original line 26 "not measured here, none built" confirmed; in2-106 case 1 measured A1/A2. ok.
4. Region without id: original line 27 "none built, undecided" confirmed; in2-106 case 2 measured B1/B2. ok.
5. Viewer effect/id: in2-106 (d) states contentID identical for the 155 loading files (64+51+40) and the 14 base-loading cases; reissue states it for D3. ok.
6. Case 4 (region after a cue): present in in2-106 (lines 11, 26) and added in the reissue. ok.
7. D1 option C note: missingText declared at VTTParser.swift:43 and no throw site on stack 2 confirmed (grep: only :43); errTag switch vtt-parser-tests/main.swift:26 exhaustive, no default (in2-108 line 23). Substance ok; one wrong attribution inside, see (e) item 3.
8. in2-126 missing compile item: reissue row 13 added, matching in2-108 (b) item 1 and my 1ns-158 (d). ok.
9. in2-126 item 12 numbers: in2-95 lines 20-21 carry 13 PASS 1 FAIL and 74 PASS 2 FAIL; unchanged. ok.
10. Cells 4-8 of 1ns-158 (b) found ok: matches my 1ns-158 report. ok.

## (d) in2-130 M0 id recipe
NOT_RUN: no Swift toolchain on this box (command -v swift and swiftc: none). Reading check only: the expected M0 ids match the in2-123 base ids that in2-127 row 17 cites (srt fd7ba76017ddb8c7, ass 2f2766dbfbfafcaa, vtt-none 3c06d188688acc2b).

## (e) omissions
1. in2-127 row 1: VTT BOM drop cited at :213; the drop is at :214 (off by one).
2. in2-127 row 13: the cell shorthand "replacingOccurrences("\r\n", "\r")" misreads; the code replaces both "\r\n" and "\r" with "\n".
3. in2-108 (b) and the reissue D1 C note: "the in2-92 hunk removed the last [missingText throw]" is a wrong attribution. in2-89 H3 deleted the guard at :197 (in2-89 line 8); in2-92's hunk is the lines:0 change at :395. The substance (dead case, errTag edit, C revives it) is correct.
4. SUPERSEDED footer: "the other eleven sampled cells" miscounts. 1ns-158 checked 13 cells (12 in (b) plus the D3 cell in (e)); 13 minus the 1 superseded leaves 12, and the parenthetical names 9.
5. in2-130 M5: GorAVEmbeddedSession.swift:469 is the archive copy's line (2ddfc14e); the LATEST/gorav copy prints at :334 (the number in2-99 uses). in2-130 does not name the copy; the product tree line may differ again.

Result: in2-127 holds on 5 of 6 sampled rows, with an off-by-one cite in row 1 and a misreading shorthand in row 13. Every SUPERSEDED-in2-129 cell checks against the cited returns; its footer count is off. in2-130's M0 is NOT_RUN here (no Swift); its expected ids are consistent with in2-123.
