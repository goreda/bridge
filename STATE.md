# STATE

labs: 1ns budget: reported to desk / in2 budget: reported to desk, 16 returns (last count taken 2026-12-11 13:30; intake dark since, so this number is unverified, not current), 2 lines integrated and 0 in product. Intake is down: nine returns (1ns-227 v2, 1ns-230 to 236, in2-185 to 187 r2) are not in `returns/` because the desk's only reader was the lab pages and they stopped rendering at 13:30, so no new return has been counted since; the fix is the repository path in `docs/bridge/RETURN-PATH.md` and it needs a write-access decision above the desk

2026-12-11 00:05, from both labs' channels and the desk's own records.

| Lab | Budget | Open cards | Returns today | Lines in product today | waiting on |
| --- | --- | --- | --- | --- | --- |
| 1ns | budget: reported to desk | 9 (209, 210, 211, 218 to 223) | 7 (G1179 to G1185, 13:15 to 13:30) | 0: 212 to 216 are INTEGRATE decisions with no Linux run yet, 217 is REVISE | 1ns-209/210/211 were waiting on the desk's G1179 answer; answered 00:05 |
| in2 | budget: reported to desk | 6 (182-revise, 183 to 187) | 9 (176 to 182 at 14:20; 174 and 170 v3 at round 127) | 2: in2-174 and in2-170 v3 INTEGRATED on goreda/gorav main 5d90e4a7fd7ecb1304e9a01eb54fb87866b693fe (ff fcee6af9..5d90e4a7), four files, merged-tree re-run Swift 6.0.3: core-seek-tests pass=20 fail=0, cue-output-tests 220755 PASS 0 FAIL | in2-182-revise and 183 to 187, the lab, since 2026-12-10 14:25 and 19:38 |

Desk defects named by this line, per 2355-add K: 1ns sat under the 50 percent target block G sets, and the measured figure is recorded outside this repository (rule 27). The cause is corrected at 03:40 on newer evidence: the earlier reading said the lab had nothing to run because the queue had no backlog, and the sharper fact is that nine cards were open and none was startable, because 209, 210 and 211 waited on the desk's G1179 answer that came at 00:05, 10 h 50 min late, and five returns landed within minutes of it, three of them exactly the cards that answer released; the queue was not empty, it was full of cards only the desk could open, and the desk owed 1ns an answer for 10 h 50 min against a 30-minute service time.

Vocabulary, restated 2026-12-11 04:15 under block 0205 A: the two lines earlier reported as "in product" (in2-174 and in2-170 v3) are **integrated** on gorav main, not product, because neither has been built green by the owner's `./build.sh --update` nor shown as a `[gorav]` log line in a diag bundle during real playback. No gorav module can be product today: no gorav file emits a `[gorav]` line at all (see `docs/bridge/GORAV-PATH-MAP.md`).

Budget cell rule, 2026-12-11 02:20 (block `dia-20261211-0220` A, which withdraws the wording of `dia-20261211-0215` E): in2's cell reads `budget: reported to desk`, the same wording as 1ns's, and nothing else. No percentage, no figure, no unit, no inference, and the earlier "STATE entry awaiting owner" wording is withdrawn. The reason is not tidiness: `goreda/bridge` is public, and a lab's quota usage is account data that does not belong on the open internet. The figure goes to the owner, and the owner says where it may live.

