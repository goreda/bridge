# 1ns-35 REACH-AUDIT-2: REACH.md against rounds 7 to 10 (lab 1ns)

Base: goreda/bridge HEAD 13c3804b5843c50f9c3ec99aaea3d5a571d055b2 (public clone, read only, nothing pushed).
Method: same as returns/1ns-26/REACH-AUDIT.md. For each REACH row added or changed since 1ns-26 (all in2 rows 18..35 and 1ns-23..30) I compared the Mirrored cell with `ls` / `git ls-files` of returns/, and the Fate cell with the return text.
Inputs read: REACH.md, returns/in2-18..35 folders (README.md, TEST-LOG, SHA256SUMS, MANIFEST.tsv, MISSING-ON-BRIDGE.md, INDEX.md), returns/1ns-23..30 files, returns/DESK-DECISIONS-20261207-1700 and -1745 (and 1625 for context), QUEUE-1NS.md, packets/dia-20261207-1415/1ns-35/TASK.md.
Labels:
- EXECUTED on Linux = ls, git ls-files, sha256sum, sha256sum -c, grep -c, wc, awk on the clone.
- READ-ONLY = text read from the repo.
- NOT_RUN = anything else. No Swift was compiled or run. The in2 "bundle sha256" values in REACH cannot be recomputed: the bundles are not in the repo, only the unpacked files. Those claims are NOT_RUN here.
- No held file (Sensing.swift, Eyes.swift, photon-grain.lua, PhotonGrain*.swift, licensed fonts, Tests/GrainReliability) was opened. No held file was diffed against another.
"match" = REACH says no more than the return and the listing show. "Mirrored" was checked by listing; "bytes on the bridge" was checked only by listing, by SHA256SUMS where the return has one, and by the in2-29 r2 MANIFEST file counts. Original archive bytes were not available.

## A. in2 rows 18..35 (18 rows in REACH)

| REACH row | Folder on bridge (EXECUTED ls) | Match | Note |
| --- | --- | --- | --- |
| in2-18 SeekTagAdapter r2 | returns/in2-18/, 5 files | NOT match (count) | REACH says "6 files". The folder has 5 (README.md, SeekLandingStateMachine.swift, SeekTagAdapter.swift, TEST-LOG.txt, main.swift), and the in2-29 r2 MANIFEST also lists 5 for in2-18. All bytes in the return are on the bridge; the "6" is wrong, or a file is not in the manifest either. Bundle sha 75c80852... NOT_RUN. README says 123 PASS; TEST-LOG has 123 lines starting PASS, 0 FAIL (EXECUTED grep). Machine file has the same sha256 prefix (a34dc6ee21) as in2-1-r3 and in2-13, as the README says "unchanged". Fate "gate poll still fails at >=" is open in the README. The embedded SeekLandingTests enum (lines 327-663, 3 print( calls in the file) is as 1ns-27 says. |
| in2-19 GorAVLogLines r2 | returns/in2-19/, 4 files | match | README 52 PASS, log 52 lines starting PASS (EXECUTED). Parked points (placeholder "none" vs "-", basename of "/" gives "") are in the README. Bundle sha b940e409... NOT_RUN. |
| in2-20 ci/layer-check.sh | returns/in2-20/, 19 files (ci/layer-check.sh, ci/layer_check.py, fixtures, run_*.py) | match | README says ALL PASS with an exit-code table; TEST-LOG.txt has 11 PASS lines plus an exit table and ALL PASS, TEST-LOG-fixtures.txt ends ALL PASS. The desk's own run (clean fixture exit 0, fixture-r3 2 FAIL exit 0) is the desk's claim; I did not run it. Folder count (19) equals the MANIFEST. |
| in2-21 WireFrameStep r2 | returns/in2-21/, 8 files | match, weak | "13 earlier checks, packet said 15" is in the README. README 29 PASS, log 29 (EXECUTED). REACH writes the bundle sha as "e... matches", which is cut off to one character and cannot be checked by anyone. |
| in2-22 TriangleShade | returns/in2-22/, 5 files | match | README 30 PASS, log 30. z direction, winding, back-face 0 are labelled PROPOSAL in the README, as REACH says. Bundle sha 782b6224... NOT_RUN. |
| in2-23 WireGlyphRun | returns/in2-23/, 7 files | match | README 27 PASS, log 27. maxStamps 256 is marked PROPOSAL in the README. Bundle sha NOT_RUN. |
| in2-24 FaceHoldMachine | returns/in2-24/, 5 files | match | README 35 PASS, log 35. Priority fail>hand>conf is labelled PROPOSAL. Its FaceHoldMachine.swift (04a990dccf) is superseded by in2-34 (79df2ceffa); REACH in2-34 says so. REACH in2-24 row itself does not say "superseded". |
| in2-25 WireFrameStep r3 | returns/in2-25/, 12 files | match | README 53 PASS, log 53. WireFrameStepR2Reference.swift is TEST-ONLY in the README and REACH says "r2 reference copy" only in the desk file, not in the REACH row. in2-25 WireFrameStep.swift (1f8c7a9b7b) differs from in2-28 (9327 ...), as "supersedes" says. |
| in2-26 HandInputChoice | returns/in2-26/, 4 files | match | README 27 PASS, log 27. Tie rules are labelled PROPOSAL. Folder exists, so the in2-29 r2 MISSING list (which names in2-26 as not on the bridge) is older than the mirror. |
| in2-27 EyeRectResolver | returns/in2-27/, 4 files | match | README 29 PASS, log 29. L-missing and R-without-L rules are labelled PROPOSAL. Same stale-MISSING note as in2-26. |
| in2-28 WireFrameFill | returns/in2-28/, 14 files | match | README 20 PASS, log 20. Winding by sorted role name and missing z = 1.0 are labelled PROPOSAL. 1ns-28 confirms the step differs from in2-25 only by the fill (4 hunks). |
| in2-29 manifest (r1 and r2) | returns/in2-29/ and returns/in2-29-r2/ (4 files each) | match, weak | MANIFEST.tsv in r2 has 283 file rows over 58 return ids (EXECUTED awk), as REACH says. "README still says 57": true, the r2 README says 57 archives. The counts "14 fully, 15 partly, 29 not on the bridge" are the r2 file's, measured against tip c4b7353a. They are out of date now (see section C). REACH labels the row "evidence only", which fits. |
| in2-30 WireLogCollector | returns/in2-30/, 8 files | match | README 17 PASS, log 17. Order wire, hand, eye, face is labelled PROPOSAL. Bundle sha 6b0f0904... NOT_RUN. |
| in2-31 StampQuads | returns/in2-31/, 6 files | match | README 30 PASS, log 30. Vertex order is a judgment call in the README. |
| in2-32 SeekLandingStateMachine r4 + ExactElapsed | returns/in2-32/, 7 files | match | `sha256sum -c SHA256SUMS`: 6 of 6 OK (EXECUTED), as REACH says. README 164 PASS 0 FAIL, log 164 lines starting PASS. "+inf via .tick now refused, gate poll still >=" is in the README. Embedded test enum is still in the file (line 369), so "to be moved first (row in2-37)" is right. Machine sha (313a...) differs from in2-18 and in2-1-r3 (a34d...), so "supersedes" is by bytes too. |
| in2-33 Wire90Frames | returns/in2-33/, 5 files | match | SHA256SUMS 4 of 4 OK (EXECUTED). README 9 PASS 0 FAIL, log 9. "test support only" is in the README. Its inputs are copies from in2-26, 27, 28, which are on the bridge. |
| in2-34 FaceHoldMachine r2 | returns/in2-34/, 7 files | match | SHA256SUMS 6 of 6 OK. README 59 PASS 0 FAIL, log 59. README says the 35 earlier lines are identical to in2-24's log (not re-diffed by me). FaceHoldMachineR1Reference.swift is TEST-ONLY in the README. "Defaults unchanged, priority and leave count are goreda's choice" fits. |
| in2-35 INDEX | returns/in2-35/INDEX.md, 1 file | match | sha256 45738fa94af6... recomputed; REACH says "sha256 verified" without the value. INDEX.md was read at 14:12 UTC and lists in2-30..34 as not on the bridge; the bridge now holds all five (8, 6, 7, 5, 7 files, equal to the INDEX file totals). The INDEX is an older state, REACH "evidence only" is correct. |

Count line (in2 rows): 18 rows checked. Match 17 (of which 3 carry a "weak" or stale note: in2-21, in2-29, in2-35 text). Not match 1: in2-18 (REACH says 6 files, the folder and the MANIFEST show 5).

### A2. in2 rows whose bytes are not on the bridge (the flag the row asks for)

By listing, none of in2-18..35 has a missing folder or a missing file: every folder in REACH exists, and the file counts equal the in2-29 r2 MANIFEST counts for in2-18..28 (EXECUTED). in2-30..34 are not in that MANIFEST (it ends at 58 return ids, 283 files, before them), so for those the check is the SHA256SUMS result above and the file totals in the in2-35 INDEX. Not checked: bytes of the original archives (not in the repo), the "bundle sha256 ... matches" values (NOT_RUN), whole-file bytes of in2-19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 30, 31 against a hash list (only README, TEST-LOG counts and listings). So: no in2 row flagged as "not on the bridge" among 18..35; byte equality is trusted from the desk text for the 12 rows named, not re-measured here.
Earlier rows are outside this table but changed in rounds 8 and 9: in2-1 r3, 2 v2, 4, 5 v2, 6 to 17, 9 r2, P1 r2, P2 r2. All of those folders now exist (EXECUTED ls, 0 missing). Their Mirrored cells now say "yes", which corrects the three "no" cells that 1ns-26 flagged.

## B. 1ns rows 23..30 (8 rows in REACH)

| REACH row | Return in repo | Match | Note |
| --- | --- | --- | --- |
| 1ns-23 M1B-WIRING r2 | returns/1ns-23/ (M1B-WIRING.md, CHECK-OUTPUT.txt) | match | sha256 53fb893a7fb0... equals REACH "53fb893a...". CHECK-OUTPUT.txt ends "matched 7 of 7". "Replaces returns/1ns-13/M1B-WIRING.md" is the desk's text (1700 file). |
| 1ns-24 VENDOR-RECHECK | returns/1ns-24/VENDOR-RECHECK.md | match | sha256 83f7d8bc05bb... ; REACH says only "sha256 verified". Counts 433, 878, 412, 466 are in the return with verdict yes; return has 21 and 34 in its identity rows too. "50 of 51 match, 1 loose" was not recounted. Symlink caveat is in the return. |
| 1ns-25 NEEDS-FILE | returns/1ns-25/NEEDS-FILE.md | match | sha256 30bc502fb042... . Return names source_commit 2ddfc14e381e... and says the ThreeDDiskLine row is "not on the bridge". Fits REACH. |
| 1ns-26 REACH-AUDIT | returns/1ns-26/REACH-AUDIT.md | match | sha256 50baefdd9e5b... equals "50baefdd...". "20 of 22 matched, the 2 misses" is in the return's count line. |
| 1ns-27 IN2-REVIEW | returns/1ns-27/IN2-REVIEW.md | match | sha256 c3453aa5dbb0... . Return reviews 7 returns (in2-18..24) and ends with the verdict count. The FAIL is the in2-18 test enum (lines 327-660 by the desk; I measured the enum at lines 327-663 in the file, the desk's range stops 3 lines early; minor). Reference for the hash PASSes is the in2 lab MANIFEST, not a standalone file, which the return says; REACH does not. |
| 1ns-28 COMPOSE-REVIEW | returns/1ns-28/COMPOSE-REVIEW.md | match | sha256 83caa2c81ff1... . Count line in the return: 5 checks, 4 YES, 1 PARTIAL, 0 NO. REACH says "4 of 5 checks yes" (the fifth is PARTIAL, not NO). 4 hunks confirmed in the return text. Return says no in2 main was compiled or run by 1ns. |
| 1ns-29 PARKED-POINTS | returns/1ns-29/PARKED-POINTS.md | match | sha256 6723c58da814... . Return counts 69 rows; REACH has no count. "Not asked as a batch" is the desk's wording. |
| 1ns-30 PUBLIC-SCAN | returns/1ns-30/PUBLIC-SCAN.md (PATHS.tsv not on the bridge) | match, stale text | sha256 08ae6506caca... . REACH Fate cell still says "see DESK-DECISIONS-1745 (key-shaped literal, font files in snapshots/, build output)". The 1745 file was edited at 17:28 (commit 13c3804b) to say the key-shaped item is CLOSED by owner decision 17:27; REACH.md was last edited at 17:26 (commit 674d0c1f). So the REACH 1ns-30 cell lists a point the desk file now closes. 30 font files (5 per snapshot) and 918 home paths are in the return. |

Count line (1ns rows): 8 rows checked. Match 8. Of those, 4 carry a note (1ns-24, 1ns-27, 1ns-28, 1ns-30). Not match 0.
sha256 of REACH-cited 1ns-5 REVIEW-r2.md: 42275543808c... equals REACH "42275543..." (EXECUTED).

## C. Other differences found (EXECUTED ls and grep)

- 1ns-31 (and 1ns-32, 33, 36) have no REACH row and no returns/ folder yet. Queue shows them open. Nothing to check.
- The in2-29 r2 MISSING-ON-BRIDGE.md is dated to bridge tip c4b7353a. Since then rounds 8 to 10 mirrored in2-26, 27, 25 (full), 28 (full) and all rows it called partly mirrored. Its counts (29 fully missing, 15 partly) are an old state. REACH calls the row evidence only but gives the old counts without that date.
- The in2-35 INDEX lists in2-30..34 as missing at tip fede8b5c; they are now present.
- REACH header still says "Written by the bridge desk 2026-12-07 16:05" (noted in 1ns-26); the file was edited in rounds 7 to 10 (git log: c4b7353a, 353ccbba, fede8b5c, 674d0c1f).
- REACH "Integrated sha" column: "none recorded" or "pending goreda" for all rows I checked; no sha appears for any of them in the repo, so it is consistent.
- REACH footer says "none ran on Darwin (Linux Swift 6.0.3 harness only, not swift test)". Matches the in2 READMEs that I read (all say Linux Swift 6.0.3, swiftc). 1ns ran no Swift for this row.

## D. Totals

26 rows checked (18 in2 + 8 1ns). Match 25. Not match 1 (in2-18, file count 6 vs 5). Notes on 7 rows. No in2 row flagged as missing bytes.

## E. Not done, not measured

- No Swift compiled or run (NOT_RUN: Mac compile, Darwin, swift test).
- in2 bundle sha256 values and in2 entry byte sizes: NOT_RUN (bundles and entries are not in the repo).
- PASS counts were compared by grep on TEST-LOG files (EXECUTED), the tests themselves were not re-run.
- 1ns-24 "50 of 51 rows" and 1ns-18-style counts were not recomputed from the product trees.
- No row was checked against the gor delivery tip ffb1ee73 (not in the public clone).
- Rows older than 1ns-23 / in2-18 were not re-audited except for the existence check in A2.
- No secret values, no budget numbers in this file. Secret scan: see report.
