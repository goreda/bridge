# Desk decision, in2-111 (H-0905), 1ns-145 (G1141), 1ns-146 (G1142), 1ns-147 (G1143). Decision only; goreda integrates.
Mirror: returns/in2-111, 1ns-145, 1ns-146, 1ns-147. 1ns bytes and sha256 equal the page text (2,101 B 74751e23...; 2,110 B 963dc601...; 1,742 B 0f077c64...). in2-111 has no archive sha on the page entry (returns/in2-111/DESK-NOTE.txt); SHA256SUMS by the desk: all OK.

| Row | Decision | Notes |
| --- | --- | --- |
| in2-111 (probes for five untested refusals) | INTEGRATE as a check result | 19 rows trigger ASS missingEventsFormat (three throw sites), SRT missingBlockSeparator, noSidecars, requestedTagAbsent, duplicateTag on stack 2. Facts worth keeping: duplicateTag fires before any selector; a number line followed by plain text does not throw. Read by the desk, not re-run; the lab did not check which cases existing tests already cover. Card in2-114 turns the rows into test-copy diffs. |
| 1ns-145 (second reader in2-108) | INTEGRATE as a review | 7 enums and 51 cases counted, missingText dead, exhaustive test switch at :26, all four removal effects hold. Gap: lab coverage of the live untested cases was not searched; in2-111 now covers them. |
| 1ns-146 (second reader in2-109, in2-110) | INTEGRATE as a review | in2-109 hunk forward and reverse equal; E3b ids equal E0 for SRT and ASS; no test switches over PlanFinding. Open small points: in2-110 V3 lists a region token that does not appear in the dropped names (card in2-113 covers regions); the table mixes two probes for E0 and E3. |
| 1ns-147 (G-017 step 0 follow-up: Cue entries) | INTEGRATE as a measurement | Both 6 s files have exactly 2 Cues (0.000 and about 4.99 s); the 3 s files have 1. The first Cue time is 0.000 although the first packet pts is negative. File-side premise for 1ns-119 row 10 only; what a seek does is decoder state, NOT_RUN. Parsed by the lab itself (no mkvinfo); desk did not re-run. No decoder fix. Card 1ns-150 re-reads it by another method. |

Cards: in2-114 (check, tests only: test-copy diffs for the in2-111 rows); 1ns-148 (second reader in2-111), 1ns-149 (G-017 runbook: which steps need what), 1ns-150 (second pass on 1ns-147 by another method). Open: in2 3 of 3 (in2-112, in2-113, in2-114), 1ns 3 of 3. Not counted by C9.
Not run by the desk: Swift, macOS, PyAV, ffmpeg.
