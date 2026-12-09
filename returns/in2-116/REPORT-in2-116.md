# in2-116 REPORT: E3c hash choices for REGION reports. Bridge last read 07:42 UTC Dec 9 (tip cc040bbc)
No pick, no diff shipped (throwaway module copies only). Swift 6.0.3, Linux, stack 2 base (in2-95 M2) + E3b + E3c of in2-113. Regions hashed only when the list is non-empty, in all three.
- E3c (in2-113): count + region ids in file order.
- R1L: E3c + the REGION line number of each region (1-based, the "REGION" head line).
- R1V: E3c + each region's values (width, lines, scroll flag, region anchor x/y, viewport anchor x/y; absent vs present is hashed), not the line number.
p116.swift is p113.swift plus one extra row R1d (same region as R1, after a NOTE block, so its line is 5 not 3).

contentID, same two cues "A", "B" (EXECUTED, out/*/run-p116.txt):
| row | E3c | R1L | R1V |
|---|---|---|---|
| R0 no region | 3c06d188688acc2b | 3c06d188688acc2b | 3c06d188688acc2b |
| R1 r1 width:40%, line 3 | 20b080ab7ae9c9f9 | 75b49d61db4233ce | 1492eb81ab0cb8f8 |
| R1b r1 width:80% lines:3, line 3 | 20b080ab7ae9c9f9 | 75b49d61db4233ce | 8fde74472e9ccd98 |
| R1c r2 width:40%, line 3 | 20b07dab7ae9c4e0 | 75aa6d61db398db9 | 2f21797b031a6b01 |
| R2 r1 and r2 | a9741b30a77d6940 | 62f24ed00e75379b | 28af31a3e470e4ec |
| R1d (extra) r1 width:40%, line 5 | 20b080ab7ae9c9f9 | 75b49f61db423734 | 1492eb81ab0cb8f8 |
| SRT | fd7ba76017ddb8c7 | same | same |
| ASS | 2f2766dbfbfafcaa | same | same |
Rows without regions (R0, R4 cue align:start 73c3e3819f799fb8) equal E3b in all three. R3 and R5 are in the out files.

(b) in2-83: 0 differences in R1L and R1V (both runs). in2-89: 42 PASS, 0 fail (H1 12, H2 6, H3 6, K 18). Every other program output (track, ctl, plan, srt, ass, vtt, cue, ids, p110) is byte-equal to E3c in both variants (cmp).

Notes
1. R1 vs R1b: E3c and R1L ignore region values (same id); R1V separates them. R1 vs R1d: E3c and R1V ignore the line (same id); R1L separates them.
2. Hashing the line (R1L) makes the id change when blocks before the REGION are edited (a NOTE added or removed) although cues and regions are unchanged. Hashing values (R1V) makes it change when a region value is edited, even if no cue uses the region. Observed, not judged.
3. SRT and ASS ids stay equal to the base in both variants (cmp equal to E3c and to the in2-110 base).
4. NOT_RUN: Darwin, real VTT corpus. Track built by hand in the probe (Track.load does not route .vtt). A variant hashing both line and values was not asked and not run.
