# 1ns-156 second reader: in2-118, in2-119, in2-120. Lab: 1ns.
Bridge main 93f97f67. Public files only, no patch. EXECUTED on this box (Linux): sha, patch+cmp, log reads. Swift NOT_RUN here.

## (a) sha256sum -c
EXECUTED: in2-118 6 of 6 OK; in2-119 7 of 7 OK; in2-120 40 of 40 OK. Zero failures.

## (b) in2-119.diff forward and reverse
EXECUTED: before-swift5.txt + in2-119.diff = after-swift5.txt (cmp equal); reverse cmp equal back to before. after-swift5.txt is byte-equal to the Swift 6 after file (returns/in2-115/after-expect-rows.txt) and to observed-M2-swift5.txt (19 rows); before-swift5.txt is byte-equal to the Swift 6 before file. observed-M2-swift5-rerun.txt is cmp-equal to returns/in2-100/out-shapes-M2-swift5.txt. The "11 rows, 22 diff lines" claim checks out (24 -/+ lines minus the 2 header lines). All as reported.

## (c) in2-118 id table vs the run files
EXECUTED, read on out/E3c and out/R1L run-p118.txt plus run-dup.txt:
- O1 a9741b30a77d6940 vs O2 ab258285251bdde: order moves the E3c id. O3 = O1 and O4 = O2: values do not. Under R1L all four differ (62f24ed0..., 83dfa666..., 62f24dd0..., 83dfa566...). Matches.
- L1 to L3: one E3c id (20b080ab7ae9c9f9) at lines 3, 5, 7; R1L separates all three (75b49d61..., 75b49f61..., 75b4a161...). L4 = L5 = O1 under E3c; R1L separates L4 from L5. Matches.
- L6: refused, run-dup.txt shows badRegion(line: 6). Matches.
- SRT fd7ba76017ddb8c7 and ASS 2f2766dbfbfafcaa equal base in both variants.

## (c2) in2-120 id table vs the run files
EXECUTED, read on out/{E3c,D1,D2}/run-p113.txt:
- R1: 20b080ab7ae9c9f9 (E3c), 20b080ab7ae9c9f9 (D1), 3c06d188688acc2b (D2, = R0). Matches.
- R3: 689178e16bbe1e8 (E3c), 20b080ab7ae9c9f9 (D1, = R1), 7b21238ac6d2fd82 (D2). Matches.
- R5: 96140426d2d5128e (E3c), same (D1), 73c3e3819f799fb8 (D2, = R4). Matches.
- Findings counts for R3: two under E3c, one under D1, one under D2. Matches.
- Controls R0, R4, SRT, ASS equal base in all three. t83 0 differences and t89 42/0 in D1 and D2; track, ctl, plan, srt, ass, vtt, cue, ids, p110 byte-equal to E3c in both. R1b/R1c/R2 under D1 equal E3c (20b0..., 20b07dab..., a9741b30...), and all give the R0 id under D2.

## (d) What the reports do not say
1. in2-120: the D1 column for R1b/R1c/R2 is never stated (only D2's "R0 id for all of them" is). The out files show D1 keeps E3c's ids there; inferable, but the table is silent.
2. in2-118: O3/O4 put r2 at line 7 (findings r2@7), not line 6 as in O1/O2; the table does not flag it, and under R1L the O1 vs O3 difference comes from that line shift, not the values.
3. in2-119: the diff applies directly to the file (no a/b paths), same as in2-112 and in2-115; still unstated.
4. in2-118: in2-83 and in2-89 are cited from in2-113, not re-run (stated); the R1L column reuses in2-116's variant without re-verifying that copy (cmp against the in2-116 out files would do it; not shipped).
5. in2-120: D2's R3 id (7b21238ac6d2fd82) is not compared against a real E3b run of the same row (stated in (a)); whether D2 equals E3b bit for bit stays open.

## Result
Every checkable claim in all three reports verifies. No defect found. NOT_RUN: Swift compile, Darwin, any product tree.
