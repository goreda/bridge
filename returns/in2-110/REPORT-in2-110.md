# in2-110 REPORT: option E3 (drop but report), bridge last read 06:11 UTC Dec 9
No pick, no diff shipped. Throwaway copies of the stack 2 module (E0 = in2-95 M2), Swift 6.0.3 on Linux.
E3a = dropped-settings count always hashed (unsupportedOverrides shape). E3b = hashed only when the list is non-empty.
Finding: PlanFinding.droppedCueSettings([DroppedSettingReport(cueIndex, names)]), filled in SubtitlePlan.init.

| Check (EXECUTED, Linux) | E0 base | E3a | E3b |
|---|---|---|---|
| builds, all 11 programs | OK | OK | OK |
| track / ctl / plan tests | 24 / 22 / 44 PASS | identical output | identical output |
| in2-89 tests (t89) | 42 PASS | identical | identical |
| in2-83 (t83) | 0 differences | identical | identical |
| srt, ass checks | ALL_CHECKS_PASS | identical | identical |
| vtt (13 PASS, 1 FAIL), cue (74 PASS, 2 FAIL) | fixture FAILs | same FAILs | same FAILs |
| SRT id | fd7ba76017ddb8c7 | 96d62f488dc0fa25 CHANGED | fd7ba76017ddb8c7 same |
| ASS id | 2f2766dbfbfafcaa | 1af071cd2b7b54de CHANGED | 2f2766dbfbfafcaa same |
| VTT no settings | 3c06d188688acc2b | 8a6235c9a3d8ed11 CHANGED | 3c06d188688acc2b same |

VTT with vs without settings, same two cues (p110.swift, E3a / E3b):
| case | dropped names | E3a id | E3b id |
|---|---|---|---|
| V0 none | none | 8a6235c9a3d8ed11 | 3c06d188688acc2b |
| V1 cue1 align:start | #1 align | 73c3e3819f799fb8 | 73c3e3819f799fb8 |
| V2 cue1 align:end | #1 align | 73c3e3819f799fb8 | 73c3e3819f799fb8 |
| V3 cue1 align+line+size | #1 line,size,align | 955c6736acfdbcf5 | 955c6736acfdbcf5 |
| V4 both cues align:start | #1,#2 align | f2d19daa2da9d8d0 | f2d19daa2da9d8d0 |
| V5 cue2 vertical:rl | #2 vertical | f73c6b8e97b2cfb | f73c6b8e97b2cfb |

Notes
1. (c) Same cues with settings get a different contentID than without, in both variants, because the finding is hashed (gdb F2). Only names and cue index are hashed, not values: align:start and align:end give the same id (V1 = V2). Names are in parse order.
2. SRT and ASS ids stay byte-identical to the base only in E3b. E3a changes every id, including SRT, ASS and empty, so it breaks stored ids. E3b matches the E1b/E2b "hash only when non-empty" behaviour from in2-107.
3. Value-only changes in a cue's settings do not change the id. That is a consequence of reporting names, not a bug found. Whether it matters is for goreda.
4. Not covered: REGION blocks (only cue setting names are reported). Track.load does not route .vtt, so the probe builds the Track by hand. In E0 the probe cannot build, since Track has no droppedSettings field, so E0 VTT id comes from ids.swift.
5. PlanFinding gained a case. No test in the set switches exhaustively over it, so no build broke.
6. NOT_RUN: Darwin/Mac build and tests; real-world VTT corpus; fixture dirs for vtt and cue programs (the FAILs are missing fixtures, unchanged from base).
7. Judgment call: ids.swift in out/ shows the old unmodified-probe style; its vtt-* lines in E3 are all equal because that probe builds without settings.
