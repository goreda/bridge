# 1ns-26 REACH-AUDIT: REACH.md against the returns (lab 1ns)

Base: goreda/bridge HEAD e689bb05ecab9f6d01ef2eb5b151118d1ef34b2c (public clone, read only, nothing pushed).
Inputs read: REACH.md, returns/1ns-*/ files, returns/DESK-DECISIONS-20261207-1500/1530/1600/1625.md, QUEUE-1NS.md, packets/dia-20261207-1415/1ns-26/TASK.md, packets/dia-20261207-1415/1ns-19/TASK.md, returns/in2-* folder listings and READMEs (head only).
Labels: READ-ONLY = read from the repo text. EXECUTED on Linux = ls, grep, cmp, sha256sum, wc, sed on the clone. NOT_RUN = nothing else was run; no code compiled. No held file (Sensing, Eyes, photon-grain, PhotonGrain*, fonts, Tests/GrainReliability) was opened.
Method: for each 1ns row, I compared the REACH fate and caller cell with the return text (decision, open items, EXECUTED or NOT_RUN label, counts). "match" means REACH says no more than the return shows. Counts in REACH were recomputed from the return where the return has them.

## 1ns rows (22 rows in REACH)

| REACH row | Return in repo | Match | Note |
| --- | --- | --- | --- |
| 1ns-1 AUDIT | returns/1ns-1/AUDIT.md | match | Caller "rows in2-1r3, P1r2, P2r2" fits the audit's required changes for in2-1, P1, P2. The audit also covers in2-2, in2-3, in2-P3 and RET-W0284 (see section C). |
| 1ns-2 STALE | returns/1ns-2/STALE.md | match | Return is NOT_COMPILED, read-only. Callers fit. |
| 1ns-3 RECITE | returns/1ns-3/RECITE.md | match, weak | Fate says "with revise note". The return has no revise note. The revision comes from later returns (1ns-7, 1ns-11, 1ns-18 say 1ns-3 was wrong on card 13 and missed the 03/10/17 retargets). Return shows 8 TRUE, 6 STALE. |
| 1ns-4 LEDGER-CHECK | returns/1ns-4/LEDGER-CHECK.md | match | Checked against the snapshot (07091c9c), not gorav main 48ebddcd. REACH does not say that. |
| 1ns-5 REVIEW | returns/1ns-5/REVIEW.md | match, caller differs | Return says it is PARTIAL and blocked because returns/in2-5 is missing. REACH names in2-14 as the file it waits for (that is what QUEUE-1NS says for r2), so the REACH caller cell "in2-14" is not what the return itself names (in2-5 files). |
| 1ns-6 M1A-PLACEMENT | returns/1ns-6/M1A-PLACEMENT.md | match | Read-only, snapshot lines. |
| 1ns-7 RETARGET | returns/1ns-7/RETARGET.md | match | Lines are from the snapshot at HEAD 2006f7c1, not tip ffb1ee73. |
| 1ns-8 LEDGER-PATCH | returns/1ns-8/LEDGER-PATCH.tsv, README.md | match | 12 rows, evidence column only: README says the same. |
| 1ns-9 ported checks | returns/1ns-9/ (2 .swift files) | match, wording gap | Hashes of both files equal what 1ns-15 reviewed (4651b7fa..., af82461f...). REACH says "1ns-15 found 0 non-compiling lines". 1ns-15 says 0 after its line-92 repair; the same line 92 did not compile in the packet copy. The 1ns-9 file already carries the repair (line 92 reads `leftEye: eye, rightEye: eye)`). So the number is true for the file in returns/1ns-9, but REACH leaves out that 1ns-15 listed 2 compile risks (line 221, line 151) and 1 stale comment (line 234). Still NOT_COMPILED. |
| 1ns-10 TAG-SITES | returns/1ns-10/TAG-SITES.md | match | Return says nothing calls the state machine yet (finding 0) and says "EXECUTED is absent"; all verdicts NOT_RUN. Caller "M1b wiring" fits. |
| 1ns-11 RECHECK | returns/1ns-11/RECHECK.md | match | 65 of 68 (not in REACH, no conflict). |
| 1ns-12 M1A-PATCH.diff | returns/1ns-12/ (diff, README) | match | Return: patch -p1 --dry-run EXECUTED, applies; NOT_COMPILED. |
| 1ns-13 M1B-WIRING | returns/1ns-13/M1B-WIRING.md | match | "integrate as plan" fits. Depends on in2-1 r3, which is not on the bridge (return uses r2 signatures). |
| 1ns-14 RECITE-21-40 | returns/1ns-14/RECITE-21-40.md | match | 7 TRUE, 13 STALE. |
| 1ns-15 PORT-REVIEW | returns/1ns-15/PORT-REVIEW.md | match | See 1ns-9. |
| 1ns-16 RECHECK-21-40 | returns/1ns-16/RECHECK-21-40.md | match | "12 of 13 confirmed" is in the return. |
| 1ns-17 M1A-REVIEW | returns/1ns-17/M1A-REVIEW.md | match | Eleven owner decisions listed; REACH "owner decisions parked" fits. in2-15 bytes were not on the bridge. |
| 1ns-18 CARDS-STATUS | returns/1ns-18/CARDS-STATUS.md | match | 15 applied, 11 open, 5 wrong target, 3 stale, 6 unknown recomputed from the return's by-source line: 4+7 open, 6+9 applied, 1+4 wrong target, 3 stale, 6 unknown (cards 01..06). Total 40. Note the return itself says every cell is another return's claim, no source file re-opened. |
| 1ns-19 LEDGER dry-run | none (no returns/1ns-19/ folder) | not checkable | REACH says "result line only" mirrored. No result line is in the repo under returns/1ns-19/. The only text of the result (12 rows, 680 lines, column 7 only) is in REACH.md and DESK-DECISIONS-20261207-1625.md, which is the desk's own text. Nothing under returns/ shows it. So REACH shows more than any return in the repo. packets/.../1ns-19/TASK.md expects LEDGER.patched.tsv and apply.py in returns/1ns-19/; neither is there. Also, the 680 lines and 12 rows are consistent with 1ns-4 and 1ns-8 (680 lines, 12 rows) but that is not a run. |
| 1ns-20 BEFORE-CHECK | returns/1ns-20/BEFORE-CHECK.md, check.py | match | 5 of 7 strict; row 5 header range is one line short; row 17 NOT CHECKABLE. The return adds that the row 5 text itself matches at E:1036-1037, so real text mismatches are 0. REACH says "integrate: 5 of 7 matched" without that. Read as strict count it is correct. |
| 1ns-21 STALE-BATCH | returns/1ns-21/ (3 files) | match | 67 / 6 / 2 of 75 is in the return. The return's caveat: "portable" does not mean runs on Linux; Wireframe.swift and PipLayer.swift import AppKit. CameraWireframeChecks.swift in 1ns-21 (c1441024...) differs from 1ns-9 (4651b7fa...) only in line 234 comment text. REACH does not say which copy goreda should take. |
| 1ns-22 VENDOR-REVIEW | returns/1ns-22/ (2 files) | match | ARCHITECT-SUMMARY.md is written by the desk, not the lab. The return itself says numbers are the lab's and not re-verified (1ns-24 rechecks them). |

Count line (1ns rows): 22 rows checked. Match 20. Not match 2: 1ns-5 (caller column names in2-14, the return names in2-5) and 1ns-19 (REACH shows a result, no return in the repo). Of the 20 matches, 5 carry a wording note (1ns-3, 1ns-4, 1ns-9, 1ns-20, 1ns-21 are noted in the table).

## B. REACH header and timing

- REACH says "Written by the bridge desk 2026-12-07 16:05". Git: REACH.md first commit 9d88051a at 16:06:45, then edited in e689bb05 at 16:22:44. The 1ns-16..22 rows are in the file; the returns for those rows came in at G1022 16:06 and G1023 16:12 (QUEUE-1NS.md history). So the "16:05" stamp is older than the content it describes. Read-only note, no effect on any row.
- REACH says "Integrated sha stays empty... none recorded" for all rows. That matches: no integrated sha appears anywhere in the returns I read.
- "Mirrored here: yes" for 1ns-1..22 is true for every row except 1ns-19 (folder absent; REACH itself says partial).

## C. Returns with no REACH row (EXECUTED, ls returns/)

| Return folder or file | In REACH? | Note |
| --- | --- | --- |
| returns/1ns-19/ | no folder | See section A. Row exists in REACH, return does not. |
| returns/in2-1/ (r1) | footer only | REACH footer: "Superseded: in2-1 r1". No table row. |
| returns/in2-1-r2/ | no | REACH has "in2-1 r3" with Mirrored "no". The r2 return (README, .swift, .tar.gz, test.log) is on the bridge and has no row. 1ns-1 and 1ns-10 used r2. |
| returns/in2-2/ | row says v2, Mirrored "no" | Folder holds in2-2-return-v2.tar.gz and the v2 files, so REACH "Mirrored: no" for "in2-2 v2" is wrong by the listing. |
| returns/in2-2-v1/ | footer only | Footer: "in2-2 v1 (rejected in 1ns-1 as superseded)". |
| returns/in2-3/ | no | No row for in2-3 (colour math, 6 files). |
| returns/in2-P1/ | row "in2-P1 r2", Mirrored "no" | Folder README says P1 TASK-v2 retargeted. Whether it is r1 or r2 is not shown in what I read; the row says Mirrored "no" while a folder exists. |
| returns/in2-P2/ | row "in2-P2 r2", Mirrored "no" | Folder README says "packet dia-20261206-1640", which is the first packet, so this is probably r1, not r2. Not confirmed. |
| returns/in2-P3/ | no | No row. 1ns-1 listed open points for it. |
| returns/RET-W0284-avformat-einval/ | no | No row. 1ns-1 asked for a re-post of check.py output. |
| returns/entries-H0758-H0765.txt | no | Entry text file, not a return. Listed for completeness. Contains H-0757..H-0765 (9 entry ids). |

REACH rows that have no folder under returns/ at all: in2-7, 8, 9, 10, 11, 12, in2-5 v2, in2-9 r2, in2-13..in2-17, in2-18..24. All say Mirrored "no". That is consistent. One conflict: REACH says in2-5 v2 "integrate as evidence" while 1ns-5 (and git log) say returns/in2-5 is not on the bridge. The desk text (DESK-DECISIONS-1530) says it judged from the entry text.

Count line for section C: 6 return folders with no row (in2-1-r2, in2-3, in2-P3, RET-W0284, plus in2-1 and in2-2-v1 only in the footer; entries file not a return); 3 REACH rows whose Mirrored column conflicts with a folder in returns/ (in2-2 v2, in2-P1 r2, in2-P2 r2).

## D. Caller column check (1ns rows)

Wrong or not as the return says: 1ns-5 (in2-14 vs in2-5, see above). Everything else is a plausible consumer named by the return or by the desk decision files. None of the caller cells could be checked against real code call sites, since 1ns-10 finds no call site for the state machine and no row has an integrated sha. NOT_RUN.

## E. Not done and not measured

- Nothing compiled or run (no Swift, Lua or Python from the repo).
- in2 rows were checked only by folder listing and README heads, not by hashes or test.log.
- Tarballs were not opened.
- The gor delivery tip ffb1ee73 and gorav main 48ebddcd are not on the bridge, so no REACH "caller" was checked against real code.
- The 1ns-19 pages on files.instinct.com are rendered by script and returned an empty shell to my fetch, so I read nothing from them.

Secret scan: clean. Only file names, short commit ids and counts.
