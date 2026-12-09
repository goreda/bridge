# in2-122 REPORT: report a REGION block only when no cue names it ("C1"). Bridge last read 08:40 UTC Dec 9 (tip 93f97f67)
No pick, no diff shipped. EXECUTED on Linux, Swift 6.0.3, throwaway copy C1 of the in2-113 E3c module. C1: the cue setting name "region" is still reported for a cue that uses a region (as in E3c); after parsing, every REGION block that some cue names is removed from the region list. So a used block shows only as the cue's setting name, an unused block shows as a block finding. Same hash rules as E3c. NOT_RUN: Darwin, real corpus.
Rows: p122.swift is p113.swift plus R6 (r1 used by cue 1, r2 unused) and R7 (r1 used by cue 1, r2 used by cue 2). Findings: s = cue setting names, b = REGION blocks.

| row | E3c | block only (D1) | name only (D2) | C1 |
|---|---|---|---|---|
| R0 no region | 3c06d188688acc2b | same | same | same |
| R1 r1, unused | 20b080ab7ae9c9f9 (b r1) | same (b r1) | 3c06d188688acc2b (none) | 20b080ab7ae9c9f9 (b r1) |
| R3 r1, cue 1 uses it | 689178e16bbe1e8 (s, b r1) | 20b080ab7ae9c9f9 (b r1) | 7b21238ac6d2fd82 (s) | 7b21238ac6d2fd82 (s) |
| R5 r1 unused + align:start | 96140426d2d5128e (s, b r1) | same | 73c3e3819f799fb8 (s) | 96140426d2d5128e (s, b r1) |
| R6 r1 used, r2 unused | 310e032f74cb444f (s, b r1 r2) | a9741b30a77d6940 (b r1 r2) | 7b21238ac6d2fd82 (s) | 6891a8e16bbe701 (s, b r2) |
| R7 r1 and r2 both used | 3b959046eae3ff63 (s #1 #2, b r1 r2) | a9741b30a77d6940 (b r1 r2) | 1b830002a51c223e (s #1 #2) | 1b830002a51c223e (s #1 #2) |
Also in the out files: R1b, R1c, R2 (C1 = E3c for these, all unused). SRT fd7ba76017ddb8c7 and ASS 2f2766dbfbfafcaa equal the base in all four.

(c) in2-83: 0 differences. in2-89: 42 PASS, 0 fail. The other 11 programs (track, ctl, plan, srt, ass, vtt, cue, ids, p110) are byte-equal to E3c (cmp).

How C1 differs
1. From E3c: the used block is not reported twice. R3 gets one finding (the cue's setting name) instead of two; its id changes. Unused blocks (R1, R2, R5) and ids of files with no region use are unchanged.
2. From block only: the cue's setting name is kept, so R3 (used) and R1 (unused) get different ids; D1 gave them one id.
3. From name only: unused blocks stay visible (R1, R5, R6 differ from D2). Used blocks look like D2 (R3 and R7 ids equal D2's).
Notes
4. The id of a file changes when a cue starts or stops naming a region even if the REGION block is unchanged (R1 to R3). This is the cost of conditioning on the cue.
5. Region values and line stay unhashed, as in E3c. NOT_RUN: C1 with sorted ids or the line or value variants.
