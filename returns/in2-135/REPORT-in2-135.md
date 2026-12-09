# in2-135 REPORT: supersession index of returns in2-90 to in2-134. Bridge last read 11:43 UTC Dec 9 (tip b46ec521)
Read only, nothing run (NOT_RUN: no code executed). Sources: the first line of each REPORT, in2-129/SUPERSEDED-in2-129.md, in2-134/SUPERSEDED-in2-129-reissue.md, in2-105, in2-100, DESK-DECISIONS-20261209-1430.md and the DESK-NOTE of each reissue. Rows 1 to 6 are named in the desk file or the returns themselves; rows 7 to 11 I found by reading REPORT headers and are my reading, not a desk decision.
## (a) Reissued or replaced
| # | old | new | what changed | source |
|---|---|---|---|---|
| 1 | in2-124 (D1-D4, D6, D7 sheet) | in2-129 REPORT-in2-124-reissue | D3 cells fixed (6.1 keeps both regions, options measured per in2-106), case 4 added, D1 C note | in2-129 SUPERSEDED rows 1-7 |
| 2 | in2-126 (open items) | in2-129 REPORT-in2-126-reissue | row 13 added (product-test compile without missingText) | in2-129 SUPERSEDED row 8 |
| 3 | in2-127 (Linux vs Darwin) | in2-134 REPORT-in2-127-reissue | BOM and CR/LF cells corrected | desk 1430 |
| 4 | in2-129 SUPERSEDED list | in2-134 SUPERSEDED-in2-129-reissue | footer count corrected; D1 C cell names in2-89 H3, not in2-92 | desk 1430 |
| 5 | in2-130 (Mac commands M0-M6) | in2-133 MAC-COMMANDS | M2-M4 on archive copy only, gorav copy gets M2g, M5 names its copy | desk 1430 |
| 6 | 1ns-153 (Mac run sheet) | 1ns-159 | revised sheet; in2-128 read 153, in2-132 read 159; 1ns-160 wording fixed by in2-134 | in2-132, in2-134 |
| 7 | in2-95 diffs/cue-*.diff (wrong base) | in2-101 diffs/cue.diff | base corrected | in2-101 title |
| 8 | in2-95 ctl and plan Swift 6 edits on the archive tree | in2-103 ctl.diff, plan.diff on LATEST | rebased to LATEST/gorav | in2-103 title |
| 9 | in2-92 finding 4 (duplicate region id "replaces") | in2-106 case 3 | both kept, 6.3 picks last | in2-129 row 1 |
| 10 | in2-100 expectation file, empty-text rows | in2-112, then in2-115 (stacks on 112), in2-119 is the Swift 5 copy | rows aligned; 7 further stale rows fixed in 115 | in2-112, 115, 119 titles; stacking not re-checked |
| 11 | stale comments in VTTParser header | in2-104 (H1, H2 hunks), listed again in in2-105 | comment-only | in2-105 |
Not replacements (options, no pick): in2-96, 97, 106, 107, 110, 113, 116, 118, 120, 121, 122, 123. in2-125 (landing order) was not reissued. Desk 1430 names no other supersession.
## (b) Read and skip, if integrating now
Read: in2-133 (not 130), in2-134 (not 127 and not the in2-129 SUPERSEDED list), in2-129 reissues of 124 and 126 (not 124, 126), in2-125, 1ns-159, in2-136 (gaps in the in2-133 notes), in2-101 and in2-103 (not the in2-95 diffs named in rows 7-8), in2-106 (not in2-92 finding 4), in2-115 with in2-112 beneath it (in2-119 only for Swift 5).
Skip: in2-124, 126, 127, 130, 1ns-153, in2-129/SUPERSEDED-in2-129.md.
The other returns (90, 91, 93, 94, 98, 99, 102, 108, 109, 111, 114, 117) stand as written; in2-94 stack2 is the base the later diffs cite.
## Limits
Rows 7, 8, 10 rest on titles and the cited bases, not a diff of the files. in2-131 (M1-M4 code vs Apple docs) stands, but its gorav-copy defect is fixed in in2-133. in2-136 (just returned) reports three gaps in in2-133 that no return fixes yet.
