# in2-120 REPORT: options for a cue that names a region. Bridge last read 08:19 UTC Dec 9 (tip cfad39e2)
No pick, no diff shipped. EXECUTED on Linux, Swift 6.0.3, throwaway module copies on the in2-113 E3c copy (stack 2 base + E3b + region reports). Same two cues "A", "B" in every row (p113.swift). NOT_RUN: Darwin, real VTT corpus.

(a) Ways to report a cue with region:r1 (R3 is the row):
| option | cue setting name "region" | REGION block | copy |
|---|---|---|---|
| E3c today | reported | reported | E3c |
| block only | not reported (name left out of the list) | reported | D1 (one line removed in settingNames) |
| name only | reported | not reported at all | D2 (the block record is not appended) |
"Name only" is the E3b behaviour (blocks not reported); D2 was not compared id by id against an E3b run.

(b) contentID (EXECUTED, out/*/run-p113.txt):
| row | E3c | block only (D1) | name only (D2) |
|---|---|---|---|
| R1 region r1, no cue uses it | 20b080ab7ae9c9f9 | 20b080ab7ae9c9f9 | 3c06d188688acc2b |
| R3 region r1, cue 1 uses it | 689178e16bbe1e8 | 20b080ab7ae9c9f9 | 7b21238ac6d2fd82 |
| R5 region r1 unused + cue 1 align:start | 96140426d2d5128e | 96140426d2d5128e | 73c3e3819f799fb8 |
Controls, all three: R0 no region 3c06d188688acc2b; R4 align:start only 73c3e3819f799fb8; SRT fd7ba76017ddb8c7; ASS 2f2766dbfbfafcaa (all equal to the base). R1b, R1c, R2 are in the out files (D2 gives the R0 id for all of them).
Findings per option for R3: E3c two (settings #1:region, regions r1@3); D1 one (regions r1@3); D2 one (settings #1:region).

(c) Other programs: all 11 others (track, ctl, plan, srt, ass, vtt, cue, ids, p110, in2-83, in2-89) are byte-equal to E3c in D1 and D2. in2-83: 0 differences. in2-89: 42 PASS, 0 fail.

Notes
1. Block only: R3 and R1 share one id. A file where a cue uses the region and a file where no cue does, with the same REGION block, hash the same; the link from cue to region is not in the id or in any finding. The use is visible only in the cue setting, which this option does not report.
2. Name only: the id does not see any REGION block (R1, R1b, R1c, R2 all equal R0). A file with a region block and a file without one get the same id unless a cue names it (R3 differs from R0). A region that is declared and unused (R5) equals R4.
3. E3c today keeps both facts and separates all of R1, R3, R5; the cost is the double finding goreda asked about.
4. A fourth way, not run: report the block only when no cue names it. It would keep one finding for R3 and still show the unused block of R1 and R5, but it needs the parser to track which regions cues name.
