# 1ns-162 REPORT: second reader of the Mac sheet reissue chain in2-133 to in2-137. Bridge HEAD b96db3fb. TASK sha 6acb72b5 (1337 B). Lab 1ns.
Read-and-compare only. EXECUTED: sha256sum -c, file reads, greps, line reads of the cited returns and snapshots/LATEST/gorav/Package.swift. NOT_RUN (prerequisite): builds, runs, patches (card scope is reading); Swift on this box beyond reading (no toolchain run here); Darwin (no Mac).

## (a) sha256sum -c
| return | files | result |
| in2-133 | 1 (MAC-COMMANDS-in2-133.md) | OK |
| in2-134 | 2 (REPORT-in2-127-reissue.md, SUPERSEDED-in2-129-reissue.md) | OK, OK |
| in2-135 | 1 (REPORT-in2-135.md) | OK |
| in2-136 | 1 (REPORT-in2-136.md) | OK |
in2-137 is an open card (round 87), no return to check. 1ns-161 (cited input) is my own single-file return, no SHA256SUMS; desk H-0928 recorded all four SHA256SUMS OK on its side too.

## (b) six rows of the in2-135 supersession index vs the returns they name
| # | row claim | evidence read | verdict |
| 1 | in2-124 -> in2-129 reissue: D3 cells fixed, case 4 added, D1 C note | in2-129/REPORT-in2-124-reissue.md: duplicate-id cell now reads "6.1 add block, both kept; 6.3 picks the last" with the [R129 correction] note; case rows carry src 106 | ok |
| 2 | in2-126 -> in2-129 reissue: row 13 added | in2-129/REPORT-in2-126-reissue.md line 19: row 13 [R129], product-test compile with missingText removed | ok |
| 3 | in2-127 -> in2-134 reissue: BOM and CR/LF cells corrected | reissue rows 1 and 13 carry [R134]; original row 1 cited VTT :213 for LATEST, reissue splits LATEST :214 vs stack2 :213; row 13 now spells out the two replaces and the split | ok |
| 4 | in2-129 SUPERSEDED -> in2-134 reissue: footer count corrected; D1 C names in2-89 H3 | original footer: "the other eleven sampled cells"; reissue: twelve (1ns-158 sampled 13 cells: 12 in (b) + 1 in (e), 12 hold). Recount of 1ns-158 matches 12+1. Correction note names in2-89 H3 (:197 deleting the missingText guard); in2-89 REPORT line 8 confirms H3 | ok |
| 5 | in2-130 -> in2-133: M2-M4 archive only, M2g for gorav, M5 names its copy | six [R133] marks in MAC-COMMANDS-in2-133.md: ARCHIVE definition, M2/M3 header, M2g probe, M4 both-copies split, M5 line-number note (:469 archive, :334 gorav) | ok |
| 6 | 1ns-153 -> 1ns-159: revised sheet; in2-128 read 153, in2-132 read 159 | 1ns-159 header "Revision of 1ns-153 per in2-128", steps 1-9 vs 2-9; in2-128 header (read of 1ns-153); in2-132 header (read of 1ns-159); the in2-134 wording fix per 1ns-160 (e) 3 is in the SUPERSEDED reissue | ok |

## (c) one complete path from in2-133 plus the in2-136 notes
| step | present in in2-133 | checked |
| setup | exports BRIDGE/GORAV/ARCHIVE/OUT, mkdir, git clone or pull, scratch copies, first save 00-versions.txt | ok |
| M0 id check | commands, Package.swift printf, pass = 9 named id/EQ lines, stop rule | files exist: returns/in2-94/stack2 (14 files), returns/in2-107/src-programs/ids.swift |
| M1 | AppKit-only code, save M1-cellsize.txt, read rules for H0/H1 | ok |
| M2, M3 | archive copy, Package edit, probe code, saves M2-M3-before.txt | names/access verified by in2-136 rows 1-7, 9 |
| M2g | gorav copy, own probe, save M2g-before.txt, fixed 90 pt expectation | in2-136 rows 8, 15, 16 |
| M4 | dry-run then patch, both copies, saves M2-M3-after, M4-diff, M2g-after, M4g-diff, MetalPresenter-archive.orig | returns/in2-93/PRESENTER-PROPOSED.diff exists; offset -36 0 fuzz per in2-98 |
| M5 | shell app, two by-hand cases, save M5-shell.txt | see omission 2 |
| M6 | 7 products, build/run/exits saves, plain and stack2 passes, fixture FAIL note | all 7 product names present in snapshots/LATEST/gorav/Package.swift (grep) |
| send-back | $OUT as one tgz, no audio, no product copies | ok |
Save names: 00-versions, M0-build, M0-ids, M1-cellsize, M2-M3-before/after, M4-diff, M2g-before/after, M4g-diff, MetalPresenter-archive.orig, M5-shell, M6-build/run per product, M6-exits. Complete.

## (d) what the reports do not say
1. in2-136 says "Three gaps" (its header, repeated by in2-135's limits and desk 1430) but lists only gaps 1 and 2. The third gap is not stated anywhere in the return. Omission in in2-136 itself.
2. in2-133 M5 says "build it from $GORAV as you normally do" for the shell app: no command, no product name. A person without product habit cannot run M5 from this text alone. The other steps are self-contained.
3. in2-136 gap 1 (windowless view may never lay out: refused false and all-zero frames mimic "no refusal") is real and unfixed in in2-133's save notes; card in2-137 (open) exists precisely to close it. Until it lands, the M2/M3 reader must check for all-zero frames by hand; in2-133 does not say so.
4. Declared limits, not omissions: in2-135 rows 7, 8, 10 rest on titles ("stacking not re-checked"); in2-133 M0 ids are stack-2 only ("plain LATEST was not measured for ids"); M6's fixture-dir FAILs are pre-named as expected.
5. in2-136 row 12: the unsupportedCommand word in M3's read note is an inference from EmbeddedSession :448-450, not something the probe prints; in2-136 flags it but in2-133's save note still carries the wording. Borderline; partially covered by in2-137's scope.

Result: the six supersession rows hold against the returns they name; the chain gives one complete Mac path with the two exceptions of (d) 2 and 3; one return-internal omission found (the unwritten third gap).
EXECUTED: all reads and sums above. NOT_RUN: any build, run or patch (prerequisite: Mac with Xcode for M1-M6; the product test tree for in2-126 row 13).
