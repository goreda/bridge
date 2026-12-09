# 1ns-157 second reader: in2-121, in2-122, in2-123. Lab: 1ns.
Bridge main 15442dba. Public files only, no patch. EXECUTED on this box (Linux): sha, log reads, greps. Swift NOT_RUN here.

## (a) sha256sum -c
EXECUTED: in2-121 16 of 16 OK; in2-122 51 of 51 OK; in2-123 1 of 1 OK. Zero failures.

## (b) in2-121 and in2-122 id tables vs the run files
EXECUTED:
- in2-121 (S1, sorted ids): out/S1/run-p118.txt shows O1 = O2 = O3 = O4 = a9741b30a77d6940, L1 = L2 = L3 = 20b080ab7ae9c9f9, L4 = L5 = a9741b30a77d6940, L6 refused, SRT fd7ba76017ddb8c7 and ASS 2f2766dbfbfafcaa. Every table cell matches; the E3c column matches in2-118's E3c run-p118.txt read last round.
- in2-122 (C1): out/C1/run-p122.txt matches every C1 cell (R1 20b0..., R3 7b21238ac6d2fd82 with one finding, R5 96140426..., R6 6891a8e16bbe701 with the r2-only block finding, R7 1b830002a51c223e). The E3c and D2 columns match in2-122's own out/E3c and out/D2 run-p122.txt (R6 310e032f74cb444f, R7 3b959046eae3ff63 under E3c; R3 = R6 = 7b21238a... and R7 = 1b83... under D2). D1 column matches out/D1 (R3 = R1 = 20b0..., R6 = R7 = a9741b30...). t83 0 differences, t89 42/0, nine other programs byte-equal to E3c in C1 and D1.

## (c) Twelve cells of the in2-123 sheet
EXECUTED, each against the cited return:
Sect.1: (1) E1b VTT-with 9dc8bb4d2cbdd8f9 (in2-107 E1b run-ids). (2) E1c SRT 44c8d7f06104ca8f and ASS 523fdda9de2b24de (in2-107 E1c). (3) E2b 51dbdb26bfe15357 / f3a63b4ff54fc434 (in2-107 E2b run-e2bcheck.txt; the sheet's "other probe, not comparable" label is accurate). (4) E3a SRT 96d62f488dc0fa25, VTT-none 8a6235c9a3d8ed11 (in2-110 E3a run-ids). (5) E3b VTT-with 73c3e3819f799fb8 (in2-110 E3b run-p110 V1).
Sect.2: (6) E3c O2 ab258285251bdde (in2-118 E3c). (7) R1L R5 d9159af8400e8597 (in2-116 R1L). (8) R1V R3 d70a23992c429178 (in2-116 R1V). (9) S1 O2 a9741b30a77d6940 (in2-121 S1). (10) D1 R3 20b080ab7ae9c9f9 (in2-120 D1). (11) C1 R3 7b21238ac6d2fd82 (in2-122 C1). (12) R2 under R1V 28af31a3e470e4ec (in2-116 R1V).
Sect.3 spot cells: "48 call sites" matches the snapshot grep (48 SubtitleCue( sites, 1ns-144); "3 compute call sites" matches SubtitleController.swift:42, :49 and SubtitlePlan.swift:286; "align:start = align:end (110)" matches V1 = V2 in in2-110; "cue == cue false when only settings differ" matches E1a run-ids (EQ none==align-start false).
All twelve (and the spot cells) verify.

## (d) Recount of the files column for E3b and E3c
NOT_RUN: the throwaway module copies are not in the archive. The returns ship programs and outputs only (in2-110/113/116/120/121/122 carry ids.swift, p110/p113/p116/p118/p122.swift, prog.sh and out/; no module source). The (44) and (63) changed-line counts were made from copies only in2-123 held, so they cannot be recounted from public material. The count rests on in2-123's own word.

## (e) What the reports do not say
1. in2-123: the files column is unverifiable from the bridge (d above); the sheet does not say the copies are unshipped.
2. in2-123 sect.2 footer: "R2 in E3c, S1 = a9741b30a77d6940". S1's run-p118 has no R2 row; the S1 value is carried from O1 (same content), not flagged.
3. in2-121 note 2: "only files with two or more regions in non-sorted order get a new id vs E3c" is consistent with the rows but has no three-region row; the Swift String order note ("r10" before "r2") has no row either.
4. in2-122: the D1 and D2 copies here are re-runs of in2-120's variants on p122 rows; the report does not say whether the D1/D2 module copies were re-derived or shared (ids match in2-120 where rows overlap, so behaviour is consistent either way).
5. in2-123 sect.3, R1L/R1V row cites "1ns-154" for the unshown anchor/scroll hashing: correct, that was my second-reader finding.

## Result
Every checkable claim in all three reports verifies. No defect found. NOT_RUN: Swift compile, Darwin, the files-column recount (unshipped copies), any product tree.
