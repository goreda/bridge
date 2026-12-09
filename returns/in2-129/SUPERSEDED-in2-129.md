# in2-129 list of cells that a later return supersedes. Bridge last read 10:13 UTC Dec 9 (tip 54bba67e)
Read of returns/in2-124 and in2-126 against in2-106, 108, 92, 1ns-158 and the other returns they cite. Nothing run. "Fixed" = changed in the reissued file.
| # | file, cell | cited return | superseded by | what changed | state |
|---|---|---|---|---|---|
| 1 | in2-124 D3, duplicate region id: "algorithm replaces the earlier definition (6.1)" | 92 (finding 4, G21) | 106 case 3 | 6.1 says add block to regions, both kept, 6.3 picks the last | fixed, src now 106 |
| 2 | in2-124 header: "D3 no (findings only, no option built)" | 92, 89, 99 | 106 | options A1, A2, B1, B2, C1, C2, D2, D3 and ALLSPEC are built and measured | fixed |
| 3 | in2-124 D3, unknown region reference: "none built", "not measured" | 89 (M43), 99 | 106 case 1 | A1 and A2 measured | fixed |
| 4 | in2-124 D3, region without an id: "none built, undecided" | 92 (G22, G23) | 106 case 2 | B1 and B2 measured; spec says empty id | fixed |
| 5 | in2-124 D3, "Viewer effect: none measured; a region setting changes no id today" | 97 (d) | 106 (d) adds the id check for the D3 hunks | contentID unchanged for 155 loading files and the case files | fixed (stated for D3 too) |
| 6 | in2-124 D3, new rows: region after a cue (case 4, D2 and D3 hunks) | none | 106 case 4 | a fourth D3 case that in2-124 did not list | added |
| 7 | in2-124 D1 option C: "throws missingText again" not stated | 96 | 108 (b) | missingText is declared and never thrown on stack 2; C makes it live again | note added, src now 96, 108 |
| 8 | in2-126: no row for the product-test compile with missingText removed | 99, 102 | 108 (b) item 1, 1ns-158 (d) | one more open item that needs the product test tree | fixed (row 13) |
| 9 | in2-126 item 12: "vtt-parser-tests 13 PASS 1 FAIL" etc. | 95 | none | no later return changes these numbers | none |
| 10 | in2-124 D2 "lines:0 loads" and other D2 cells | 97, 92 | none found | 1ns-158 (b) checked cells 4 to 8 against sources and found them ok | none |
Not superseded, and checked by 1ns-158 (b): the other eleven sampled cells of in2-124 (D1 B and C, D2 name B and lines B, D4 line counts and offsets, D6 line 334, D7 AutoLoad.swift:11). I did not re-derive cells that 1ns-158 sampled; cells of in2-124 and in2-126 that neither 1ns-158 nor this list touched were not re-checked against newer returns beyond the returns named above (the other returns in2-105 to in2-123 were not read line by line for this list; only in2-106, 108 and 1ns-158 were). NOT_RUN: everything that needs a Mac or the product tree.
