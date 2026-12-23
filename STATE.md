# STATE

state, 2026-12-23 04:35 +03 (append block. Every line below the next heading is history: the newest dated block under it is 2026-12-14 12:50, and nothing here is a measurement older than today's rounds.)

NOW, measured on main 270c75d47 (croupier round):

| card | lab | stage | evidence | next |
| --- | --- | --- | --- | --- |
| `implement-expire-is-idempotent` | 1ns | dispatched 2026-12-23 04:29:41, packet `packets/dia-20261223-0419/`, packet_commit `c1468d4fc`, MANIFEST `e77f0117` (13 rows), 14 ledger rows placed | the packet carries the card text only, no base file (rule 196); the acceptance is `interval_count_after_repeat` 9 to 9 in the rig's own Swift run, the patch does not touch the `ptsDeltas`/`ptsTimes` rows and shows the diff, and the `0320 -> 0419` composition is its own item | the rig run is ours; 1ns owes the patch plus its isolated Linux test |
| `implement-join-path-carries-its-status` | in2 | cut 2026-12-23 04:32:11, packet `packets/dia-20261223-0425/`, packet_commit `7e75bdd87`, MANIFEST `1321cf61` (13 rows), 14 ledger rows placed | the acceptance is `sync.js:511` `changeCode()` carrying the status (0 when undefined), `:398` and `:288-295` unchanged, and the lab's own test showing the failed `changeCode` carries the status; no base file in the packet | distribution when the base file (`sync.js` at middots `9148d1f8`) goes over the private channel |

Rules landed today and their measured state: 193 (a packet carries the base bytes), 195 (a verdict names a target the workflow executes and the run printed its own line for it), 196 (a packet carries the card's text, never the base file). `tools/check-packet-no-base-bytes.py` in its blocking mode reads the cut directories this tree adds or changes and reports 0 violations; `--all` names the 3,743 shipped source files the historical corpus still carries and does not block, and there is no exemption file. `tools/check-verdict-targets.py` is wired into `docs/bridge/precut.sh` and prints VERDICT_TARGETS_NO_INPUT while one of its three inputs is missing, which is green and is not the same as a pass.

What this block is not: the older text under it is the 2026-12-11 line and the 2026-12-14 open card, both left as history rather than rewritten.

labs: 1ns budget: reported to desk / in2 budget: reported to desk, 16 returns (last count taken 2026-12-11 13:30; intake dark since, so this number is unverified, not current), 2 lines integrated and 0 in product. Intake is down: nine returns (1ns-227 v2, 1ns-230 to 236, in2-185 to 187 r2) are not in `returns/` because the desk's only reader was the lab pages and they stopped rendering at 13:30, so no new return has been counted since; the fix is the repository path in `docs/bridge/RETURN-PATH.md` and it needs a write-access decision above the desk

2026-12-11 00:05, from both labs' channels and the desk's own records.

| Lab | Budget | Open cards | Returns today | Lines in product today | waiting on |
| --- | --- | --- | --- | --- | --- |
| 1ns | budget: reported to desk | 9 (209, 210, 211, 218 to 223) | 7 (G1179 to G1185, 13:15 to 13:30) | 0: 212 to 216 are INTEGRATE decisions with no Linux run yet, 217 is REVISE | 1ns-209/210/211 were waiting on the desk's G1179 answer; answered 00:05 |
| in2 | budget: reported to desk | 6 (182-revise, 183 to 187) | 9 (176 to 182 at 14:20; 174 and 170 v3 at round 127) | 2: in2-174 and in2-170 v3 INTEGRATED on goreda/gorav main 5d90e4a7fd7ecb1304e9a01eb54fb87866b693fe (ff fcee6af9..5d90e4a7), four files, merged-tree re-run Swift 6.0.3: core-seek-tests pass=20 fail=0, cue-output-tests 220755 PASS 0 FAIL | in2-182-revise and 183 to 187, the lab, since 2026-12-10 14:25 and 19:38 |

Desk defects named by this line, per 2355-add K: 1ns sat under the 50 percent target block G sets, and the measured figure is recorded outside this repository (rule 27). The cause is corrected at 03:40 on newer evidence: the earlier reading said the lab had nothing to run because the queue had no backlog, and the sharper fact is that nine cards were open and none was startable, because 209, 210 and 211 waited on the desk's G1179 answer that came at 00:05, 10 h 50 min late, and five returns landed within minutes of it, three of them exactly the cards that answer released; the queue was not empty, it was full of cards only the desk could open, and the desk owed 1ns an answer for 10 h 50 min against a 30-minute service time.

Vocabulary, restated 2026-12-11 04:15 under block 0205 A: the two lines earlier reported as "in product" (in2-174 and in2-170 v3) are **integrated** on gorav main, not product, because neither has been built green by the owner's `./build.sh --update` nor shown as a `[gorav]` log line in a diag bundle during real playback. No gorav module can be product today: no gorav file emits a `[gorav]` line at all (see `docs/bridge/GORAV-PATH-MAP.md`).

Budget cell rule, 2026-12-11 02:20 (block `dia-20261211-0220` A, which withdraws the wording of `dia-20261211-0215` E): in2's cell reads `budget: reported to desk`, the same wording as 1ns's, and nothing else. No percentage, no figure, no unit, no inference, and the earlier "STATE entry awaiting owner" wording is withdrawn. The reason is not tidiness: `goreda/bridge` is public, and a lab's quota usage is account data that does not belong on the open internet. The figure goes to the owner, and the owner says where it may live.

## Open desk card, 2026-12-14 12:50 +03: which round counter is canonical

**Owner:** desk seat - the desk's own card, not a lab card.
**Done when:** the canonical counter is declared in the file that owns it, as one line in `docs/bridge/DESK-RULES.md` rule 80 naming the counter, and the other file carries a header line saying its numbers are a separate series and are not to be read against the first.
**Why it cannot stay a note:** measured 2026-12-14 12:48 +03 through the API, `QUEUE-1NS.md` carries 126 `## Round` headers with 388 the highest, and `docs/bridge/BRIDGE-LOG.md` carries 169 `round ` lines with 331 the highest. On 12 December the queue was four behind the log; today it is 57 ahead. They are not one series: the queue stops at 325 and resumes at 356 in file order, which is a different series rather than a gap, and the two files have different writers (rule 41).
**The evidence that the log is the record by rule 80's test** - the four rounds the queue never carried: 326, the Package.swift limit corrected into rule 70, structure by `swift package dump-package` here and compile on the Mac; 327, the transcribe landing sheet's "base blob" column holding content sha256 where the desk checked git blob sha1, eleven patches refused on a naming error; 328, nine transcribe patches landed on `goreda/middots` main with two reds named; 328b, the disk cleanup that deleted `/tmp/bridge` and took the worktree's parent with it; 329, `scripts/lua_dead_fields.py` verified both ways here, plus the don't-delete-a-worktree's-parent rule.
