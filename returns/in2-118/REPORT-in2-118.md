# in2-118 REPORT: E3c order and line independence rows. Bridge last read 08:19 UTC Dec 9 (tip cfad39e2)
No pick, no diff shipped. EXECUTED on Linux, Swift 6.0.3, throwaway E3c copy of in2-113 (region ids hashed in file order, only when non-empty; line and values not hashed). R1L = the in2-116 variant that also hashes the line, shown for contrast. Same two cues "A", "B" in every row. NOT_RUN: Darwin, real VTT corpus. in2-83 and in2-89 are not re-run: the module is unchanged from in2-113 (42 PASS, 0 differences there).

| row | E3c id | R1L id |
|---|---|---|
| O1 r1 then r2 (lines 3, 6) | a9741b30a77d6940 | 62f24ed00e75379b |
| O2 r2 then r1 (lines 3, 6) | ab258285251bdde | 83dfa6666e7dd7bb |
| O3 r1 (width:40%) then r2 (width:80%) | a9741b30a77d6940 | 62f24dd00e7535e8 |
| O4 r2 (width:80%) then r1 (width:40%) | ab258285251bdde | 83dfa5666e7dd608 |
| L1 r1 at line 3 | 20b080ab7ae9c9f9 | 75b49d61db4233ce |
| L2 r1 at line 5 (one NOTE before) | 20b080ab7ae9c9f9 | 75b49f61db423734 |
| L3 r1 at line 7 (two NOTE before) | 20b080ab7ae9c9f9 | 75b4a161db423a9a |
| L4 r1 at line 3, r2 at line 6 | a9741b30a77d6940 | 62f24ed00e75379b |
| L5 r1 at line 3, r2 at line 8 (NOTE between) | a9741b30a77d6940 | 62f24cd00e753435 |
| L6 r1 twice in one file (lines 3, 6) | refused by the parser | refused |
SRT and ASS ids in both: fd7ba76017ddb8c7 and 2f2766dbfbfafcaa, equal to the base.

Answers
1. Order moves the id in E3c: O1 differs from O2 and O3 from O4 (same regions, swapped). It is the file order of the REGION blocks, as in2-113 stated; this now has a row. Region values do not matter (O1 = O3, O2 = O4).
2. Line does not move the id in E3c: L1, L2, L3 are one id, and L4 = L5 = O1. It does move the id in R1L (all different).
3. One file cannot hold the same region id twice: the parser refuses it (badRegion at line 6, out/E3c/run-dup.txt). So "the same id at two lines" is shown across files, L1 to L3.
4. Consequence of 1: two files that differ only by the order of their REGION blocks get different ids although a reader sees the same regions. A sort before hashing would remove that, not run.
