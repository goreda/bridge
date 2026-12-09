# in2-113 REPORT: E3b with REGION blocks reported ("E3c"). Bridge last read 06:54 UTC Dec 9 (tip 01f9bb3f)
No pick, no diff shipped (throwaway module copy only). Swift 6.0.3, Linux, stack 2 base (in2-95 M2) + the E3b copy of in2-110.
Design (judgment call, mine): each REGION block read by the parser is listed as DroppedRegionReport(id, line); new Track field, new PlanFinding.droppedRegions, hashed only when the list is non-empty. Hash input: count and region ids in file order. Not hashed: the REGION line number and region values (width, lines, anchors, scroll). Hashing the line or values is a different choice, not run.

EXECUTED (Linux), module E3c, 12 programs, all build:
| program | result | vs E3b |
|---|---|---|
| in2-83 (t83) | differences = 0 (both runs) | output byte-equal |
| in2-89 (t89) | 42 PASS, H1 12, H2 6, H3 6, K 18, fail 0 | byte-equal |
| track / ctl / plan / srt / ass | all pass | byte-equal |
| vtt (13 PASS, 1 FAIL), cue (74 PASS, 2 FAIL) | same missing-fixture FAILs as base | byte-equal |
| ids.swift, p110.swift | same ids as E3b | byte-equal |

Ids, p113.swift (same cues "A", "B"; only the head of the file changes):
| row | contentID | findings |
|---|---|---|
| R0 no region, no settings | 3c06d188688acc2b (= base) | none |
| R1 region r1 width:40% | 20b080ab7ae9c9f9 | regions r1@3 |
| R1b region r1 width:80% lines:3 | 20b080ab7ae9c9f9 (= R1) | regions r1@3 |
| R1c region r2 width:40% | 20b07dab7ae9c4e0 | regions r2@3 |
| R2 regions r1, r2 | a9741b30a77d6940 | regions r1@3, r2@6 |
| R3 region r1 used by cue 1 (region:r1) | 689178e16bbe1e8 | settings #1:region, regions r1@3 |
| R4 no region, cue 1 align:start | 73c3e3819f799fb8 (= E3b) | settings #1:align |
| R5 region r1 unused + align:start | 96140426d2d5128e | settings #1:align, regions r1@3 |
| SRT | fd7ba76017ddb8c7 (= base) | none |
| ASS | 2f2766dbfbfafcaa (= base) | none |

Notes
1. (c) A file with a REGION block gets a different id than the same cues without one (R0 vs R1). Files without regions keep their E3b ids (R0, R4). SRT and ASS ids stay equal to the base (byte-equal, EXECUTED).
2. Region values do not change the id (R1 = R1b); the region id does (R1 vs R1c). The REGION line number is in the finding but not in the id.
3. A cue that points at a region reports "region" as a setting name and the block as a region (R3): two findings for one region use. That is a consequence of this design, not an error.
4. Every REGION block is reported whether or not any cue uses it (R5).
5. Not run: Darwin, real VTT corpus. Track.load does not route .vtt, so the Track is built by hand in the probe. in2-97 options (REGION unknown name, lines overflow) are unchanged and not combined here.
