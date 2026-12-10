# STATE

labs: 1ns 2.3% / in2 not measured budget, 16 returns, 2 lines in product. Intake is down: nine returns (1ns-227 v2, 1ns-230 to 236, in2-185 to 187 r2) are not in `returns/` because the desk's only reader was the lab pages and they stopped rendering at 13:30, so no new return has been counted since; the fix is the repository path in `docs/bridge/RETURN-PATH.md` and it needs a write-access decision above the desk

2026-12-11 00:05, from both labs' channels and the desk's own records.

| Lab | Budget | Open cards | Returns today | Lines in product today | waiting on |
| --- | --- | --- | --- | --- | --- |
| 1ns | 2.3% (the lab's own daily report, 20:30 UTC day) | 9 (209, 210, 211, 218 to 223) | 7 (G1179 to G1185, 13:15 to 13:30) | 0: 212 to 216 are INTEGRATE decisions with no Linux run yet, 217 is REVISE | 1ns-209/210/211 were waiting on the desk's G1179 answer; answered 00:05 |
| in2 | budget not measured: the lab filed no daily report and the desk has no usage feed | 6 (182-revise, 183 to 187) | 9 (176 to 182 at 14:20; 174 and 170 v3 at round 127) | 2: in2-174 and in2-170 v3 INTEGRATED on goreda/gorav main 5d90e4a7fd7ecb1304e9a01eb54fb87866b693fe (ff fcee6af9..5d90e4a7), four files, merged-tree re-run Swift 6.0.3: core-seek-tests pass=20 fail=0, cue-output-tests 220755 PASS 0 FAIL | in2-182-revise and 183 to 187, the lab, since 2026-12-10 14:25 and 19:38 |

Desk defects named by this line, per 2355-add K: 1ns is below 20% budget (cause: the lab ran 7 returns in one 15-minute window and then had nothing to run for 10 hours because the desk left the queue without a backlog, which is the defect the backlog rule fixes), and the desk owed 1ns an answer for 10 h 50 min against a 30-minute service time.
