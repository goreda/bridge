# 1ns-158 REPORT: second reader of in2-124, in2-125, in2-126. Bridge HEAD 776c52a8. TASK sha fb0dc323 (1130 B). Lab 1ns.
Read-and-compare only. EXECUTED: sha256sum -c, file reads, greps, one sha256sum of returns/in2-65/EmbeddedCuePacket.swift. NOT_RUN (prerequisite): builds, runs, patches (card asks for reading); Swift on this box (no toolchain); Darwin (no Mac).

## (a) sha256sum -c
| return | files | result |
| in2-124 | 1 | OK |
| in2-125 | 1 | OK |
| in2-126 | 1 | OK |

## (b) twelve cells of in2-124 vs the cited returns
| # | cell | cited evidence | verdict |
| 1 | D1 option B: hunks schedule :44, plan :345 | in2-96 line 10: OPTION-B.diff, same line numbers, each alone fwd/rev cmp equal | ok |
| 2 | D1 option C: reverse of in2-89 H3, VTTParser :197 | in2-96 line 10: optionC/OPTION-C-reverse-h3.diff | ok |
| 3 | D1 C: H3 tests 0 of 6 PASS, 6 FAIL | in2-96 line 17 (H1 12, H2 6, K 18 PASS) | ok |
| 4 | D2 name A: unknown name refuses badRegion (:406) | stack2 VTTParser region switch default throws; in2-92 line 11 lists 406 | ok |
| 5 | D2 name B: filter before the duplicate check (:388), mirrors :328 | stack2 read: cue settings skip at :328, region seen.insert guard at :388 | ok |
| 6 | D2 lines B: :395 Int(String(val)) ?? Int.max | in2-92 line 23 saturate note; stack2 :395 is the lines parse, n >= 0 after the in2-92 hunk | ok |
| 7 | D2: 56 probes (R01-R16 plus in2-92's 40) | in2-97 line 4 | ok |
| 8 | D2: NB+OB and NB+OC cmp-equal, each reverses to base, tests89 42 PASS | in2-97 lines 22 and 30 | ok |
| 9 | D4: archive copy 1461 lines, gorav copy 662 lines, fixed 90 pt | in2-98 lines 6-7 | ok |
| 10 | D4: dry-run gorav offset -36, 0 fuzz, archive no offset | in2-98 line 34 | ok |
| 11 | D6: shell prints subtitleSidecar:unsupportedASS (GorAVEmbeddedSession.swift:334) | in2-99 row 8 | ok |
| 12 | D7: AutoLoad.swift:11 lists ass, srt, ssa | snapshot read: ["srt","ass","ssa"] | ok |

## (c) six rows of the in2-125 landing order vs the cited returns
| # | row | cited evidence | verdict |
| 1 | row 0: EmbeddedCuePacket.swift sha 11a30b20bb43e425 | sha256sum of returns/in2-65 file matches | ok |
| 2 | row 4: FIXES-92.diff, 1 line at :395, n > 0 to n >= 0, fwd/rev cmp equal | in2-92 lines 21-22; stack2 shows n >= 0 | ok |
| 3 | row 5: in2-104 comment fix, 413 lines, comment-only, cmp both ways | in2-104 tail lines | ok |
| 4 | row 9: cue.diff base = 2ddfc14e archive, 6 hunks 13 lines; do not use in2-95 cue diffs | in2-101 lines 5 and 8 | ok |
| 5 | row 12: 11 PASS Swift 6 and 5; LATEST target builds; SidecarPlan byte-equal | in2-117 lines 9-11 | ok |
| 6 | row 14: 115 stacked on 112 equals observed M2 today | in2-112 diff empty vs out-shapes-M2-swift6; in2-115 cmp equal | ok |

## (d) in2-126 vs the NOT_RUN lines of in2-103 to 117
Covered: 103 symlink/FIFO -> row 7; 107 E1/E2 presenter and consumer -> row 8; 110 fixture dirs -> row 12; Darwin of 103-117 -> row 6 (its note names 105, 106, 109, 114, 117); 106 plan from a .vtt -> row 9 area (wiring first).
Missing: in2-108's "compiling the product tests with the case removed" (needs the product test tree; conditional on dropping the missingText case). Not in the 12 rows.
Correctly out of scope (settleable on Linux): Swift 5 reruns (106, 114), module build of comment-only afters (105), real VTT corpus (110, 113, 116), combined line+values variants (113, 116), coverage reading (111).

## (e) omissions
1. in2-124 D3 duplicate-region-id cell repeats in2-92's "algorithm replaces the earlier definition (6.1)". in2-106 measured the opposite: 6.1 (spec copy idx 2554) adds the block, both are kept, 6.3 picks the last. The src column cites only 92, so the cell is stale.
2. in2-126 misses the in2-108 compile item (see d).
3. Minor: in2-126 has no row for in2-117's CI NOT_RUN; arguably not a Mac item, borderline scope.

Result: in2-125's landing order holds on the six sampled rows. in2-124 holds on twelve sampled cells, with one stale cell (D3 duplicate id). in2-126 misses one in-scope item (in2-108 compile) and one borderline (CI).
