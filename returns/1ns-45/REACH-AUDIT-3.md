# 1ns-45 REACH-AUDIT-3

Label: EXECUTED (read-only, Linux clone; grep, sha256sum, ls, git ls-tree). No push. Held files (Sensing.swift, Eyes.swift, photon-grain.lua, PhotonGrain*.swift, licensed fonts) were skipped by name and never opened or hashed.
Clone: https://github.com/goreda/bridge.git head fdea81ecefc23275ca32c236f47434b12aeddc09. Audited file: REACH.md at base 8a7b3c7a (git show 8a7b3c7a:REACH.md).
Note: REACH.md has grown since base. Base has 88 lines, 6 columns, 77 return rows. Head has 102 lines with a new column "In owner build (round)" and later rows. Return folders for all 77 base rows are unchanged between 8a7b3c7a and head (no file added or removed). Folders in2-41..45 and 1ns-37..42, 47, 48, 50 are new since base and have no base row.

## Checks run per row
1. Return folder exists under returns/ (at base and at head). Folder taken from the "returns/<x>/" text in the Mirrored cell, else the row id.
2. sha256 named in the Mirrored cell: compared against sha256sum of every non-held file under returns/ (full-file match on the 8-hex prefix). Where a folder has SHA256SUMS, every listed file was hashed and compared.
3. File counts named in the cell compared with ls.
4. Integrated sha cell: git-sha form, branch or lane named.

## Results
- Folder missing: none. All 77 rows have a folder at base and at head.
- sha256 verified against files on the bridge: 1ns-5 (REVIEW-r2.md 42275543), 1ns-19 (apply.py 4a971cbd), 1ns-23 (M1B-WIRING.md 53fb893a), 1ns-26 (50baefdd), 1ns-27, 28, 29, 30, 31, 32, 33, 35, 36 (all match their named file). SHA256SUMS present and all listed files match: in2-32 (6/6), in2-33 (4/4), in2-34 (6/6), in2-36 (28/28), in2-37 (8/8), in2-38 (7/7), in2-39 (9/9), in2-40 (25/25).
- Counts match: in2-18 "5 files" = 5 files; 1ns-21 "3 files" = 3 files; in2-40 "18 product files" = 18 in product/; in2-29 r2 "283 files, 58 archives" = 283 manifest rows, 58 distinct return ids (its README still says 57, as the row says). Files named in 1ns-20 (BEFORE-CHECK.md, check.py), 1ns-22 (ARCHITECT-SUMMARY.md), 1ns-23 (CHECK-OUTPUT.txt) exist.
- Count or sha that differs: none found among the checks that can be run.
- NOT_RUN, prerequisite missing: "bundle sha256" cells for 20 in2 rows (in2-18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 36, 37, 38, 39). The bundles (tarballs) are not on the bridge, so the bundle hash cannot be recomputed. Prerequisite: the in2 bundle file. Also NOT_RUN: "byte size matches the entry" and "unchanged-file sha256 cross-checked against later entries" (in2-4, 6, 7..17, 1-r3, 5-v2, P1-r2, P2-r2, 2-v2, 9-r2); the entries file on the bridge covers only H-0758..H-0765.
- Integrated sha cells: 19 rows carry a sha. Every one is a 9-hex git sha form, and every one names branch mac-source-sync-20261103 and lane REACH 42e0ed518 (in2-39 has two shas, both named). Existence of those commits cannot be checked from this clone (delivery branch is not in it): NOT_RUN. Rows in2-24, in2-32, in2-33 hold "pending goreda" with no sha and no branch (not a sha cell).

## Mismatch table
| Row | Problem | Evidence |
| --- | --- | --- |
| in2-21 WireFrameStep r2 | Mirrored cell has a cut-off hash: "bundle sha256 e... matches". Not a usable sha. | REACH.md at 8a7b3c7a, row in2-21 (still the same at head) |
| in2-24 FaceHoldMachine | Integrated cell says pending, but a newer row replaces it | row in2-34 "supersedes the in2-24 machine file", sha d62f3d7aa, branch and lane named |
| in2-32 SeekLandingStateMachine r4 + ExactElapsed | Integrated cell says pending, but a newer row replaces it | row in2-37 "replaces the machine in in2-32 and in2-18", sha 2ed9fc623 |
| in2-9 MeshTriangles | Says none recorded; newer row replaces it | Fate says "then in2-9 r2 integrate"; row in2-9 r2 exists (also none recorded) |
| 1ns-13 M1B-WIRING | Says none recorded; newer row replaces it | row 1ns-23 "replaces returns/1ns-13/M1B-WIRING.md" (also none recorded) |

Also noted, not counted as mismatches because the row text does not say "replaces". Names point to a newer revision with a sha: in2-5 v2 (newer in2-14 r3, in2-36 r4), in2-13 (in2-18 r2), in2-15 (in2-19 r2), in2-12 (in2-21 r2, in2-25 r3, in2-28, in2-38), in2-1 r3 (in2-32 r4, in2-37), in2-25 (its WireFrameStep.swift is superseded by in2-28, which has a sha). in2-33 is pending with no replacement.
Also noted: in2-29 r2 lists in2-10 as "1 of 4 files on the bridge" at tip c4b7353a, but returns/in2-10 holds all 4 files at base and head.

rows 77, matched 72
(Matched = folder present, every runnable sha or count check agrees, integrated cell is a git sha with branch and lane, or says none or pending with no newer row replacing it. The 5 unmatched rows are the table above. NOT_RUN items above are not counted as mismatches.)
