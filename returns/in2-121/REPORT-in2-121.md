# in2-121 REPORT: E3c with region ids sorted before hashing. Bridge last read 08:40 UTC Dec 9 (tip 93f97f67)
No pick, no diff shipped. EXECUTED on Linux, Swift 6.0.3, throwaway copy S1 of the in2-113 E3c module: one change, the region ids are sorted (Swift String order) before they are hashed; count, non-empty rule and everything else as in E3c. Same rows and program as in2-118 (p118.swift). NOT_RUN: Darwin, real corpus.

| row | E3c (file order) | S1 (sorted) |
|---|---|---|
| O1 r1 then r2 | a9741b30a77d6940 | a9741b30a77d6940 |
| O2 r2 then r1 | ab258285251bdde | a9741b30a77d6940 |
| O3 r1 (40%) then r2 (80%) | a9741b30a77d6940 | a9741b30a77d6940 |
| O4 r2 (80%) then r1 (40%) | ab258285251bdde | a9741b30a77d6940 |
| L1 r1 at line 3 | 20b080ab7ae9c9f9 | 20b080ab7ae9c9f9 |
| L2 r1 at line 5 | 20b080ab7ae9c9f9 | 20b080ab7ae9c9f9 |
| L3 r1 at line 7 | 20b080ab7ae9c9f9 | 20b080ab7ae9c9f9 |
| L4 r1 at 3, r2 at 6 | a9741b30a77d6940 | a9741b30a77d6940 |
| L5 r1 at 3, r2 at 8 | a9741b30a77d6940 | a9741b30a77d6940 |
| L6 r1 twice | refused by parser | refused |
| SRT / ASS | fd7ba76017ddb8c7 / 2f2766dbfbfafcaa | same |

(c) in2-83: 0 differences. in2-89: 42 PASS, 0 fail (H1 12, H2 6, H3 6, K 18). SRT and ASS ids stay equal to the base. track, ctl, plan, srt, ass, vtt, cue, ids and p110 outputs are byte-equal to E3c (cmp).

Notes
1. Sorting removes the order sensitivity: O2 = O1 and O4 = O3. Line and value independence from in2-118 are unchanged.
2. Every id that has at most one region equals its E3c id (L1 to L3, R0, SRT, ASS). Only files with two or more regions in non-sorted file order get a new id compared with E3c, so S1 would change those E3c ids if E3c had shipped.
3. The finding list still keeps file order (the REGION line numbers stay in the finding); only the hash input is sorted. The ids are compared by Swift String order, so "r10" sorts before "r2".
4. Not run: the sort of the finding list itself, sorting with the R1L or R1V variants.
