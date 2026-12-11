# EVIDENCE REPORT - system review, phase 1

Block: `dia-20261211-0300` (owner-directed) and its amend `dia-20261211-0300-amend`, phase 1 only.
Written by goreda; the drafting window was 2026-12-11 03:05-03:35 +03 and the corrections below were added at 03:15. The time that counts is the commit time of the text: the corrections before the correction section are commit `90576f30`, dated `Fri, 11 Dec 2026 03:09:37 +0300` in its own record. Every claim below carries a file:line at a named ref, or a commit.

## 1. What was read, at which ref

| source | ref | sha (read live this session) |
|---|---|---|
| goreda/instinct (Private) | `main` | `dc0e278a71c25c91027466993be8893f1158fdff` |
| goreda/instinct (Private) | `mac-source-sync-20261103` | `afce4dce78932a612b234c6f3dea661ed8043d7b` |
| goreda/gorav (Private) | `main` | `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71` |
| goreda/bridge (Public) | `main` | `b1cbc113f106e566a47c3e2b4fb7ee6f9f929e6f` (full clone, 1083 commits) |

Read: `archive/systems/` (S1 root records, `s2-os-v2/` in full, `s3-architect-direct/` in full, `seats-inactive.md`), `archive/PRINCIPLES.md`, `archive/PROJECT-STATE.md` head, `archive/gor/{STATE,JOURNAL,BUG-LOG,LANE-STATE,DELIVERY-FORMAT}.md`, `archive/gor/history/BUILD-SH-VERSIONS.md`; `START.md`, `docs/{SYSTEM,SEATS,STATE,WORKLIST,OWNER-LOG,REACH,RULES-V4,TRIGGERS,OPEN-WORK,DECISIONS,FAILURE-PATTERNS}.md`, `docs/architecture/AGENTS.md`, `docs/ARCHITECT-INBOX.md` (263,123 B, 102 entries) and `archive/systems/s3-architect-direct/ARCHITECT-INBOX.md` (57,680 B, the S3 copy that the 0232 B divergence rule is about), `docs/blocks/` (32 files), `docs/delivery/` (61 paths, 20 receipts); the full per-file commit history of `archive/gor/build.sh` on both refs (36 commits on the delivery ref, 11 on `main`); the delivery ref's commit list and the changed-path set of each of its 35 most recent commits; `goreda/gorav` `PLAN.md` (v6 addendum + v5) and the 35 most recent `main` commits; `goreda/bridge` in full: every round commit, `docs/bridge/DESK-RULES.md`, `docs/bridge/RETURN-PATH.md`, `LAB-BOARD.md`, `INBOX-1NS.md`, `INBOX-IN2TINCT.md`, `REACH.md`, 522 `returns/` directories, 418 `packets/` directories.

Method and its limits, stated so the numbers can be re-run:
- The private repositories were read through the GitHub contents API, the per-commit patch endpoint and code search for path lists. **No credential for either private repository exists in this workspace, so neither was cloned.** Consequences: `git log --follow`, `git blame`, reflog and "which branch contains X" questions could not be answered from a local object store; commit lists come from the commits page at the ref and are one page deep (35-36 entries) unless stated.
- The bridge was cloned and read as a git repository; its history is complete.
- Counts are printed with the command that produced them in section 9.

## R1 - Timeline S1 to S4, in each system's own words

**S1 - project records (to 2026-10-24).** Form: one instinct, one project STATE/JOURNAL per project, a decision register, recovery runbooks, owner commands `goreda` / `goreda audit` (`archive/systems/README.md:5-7`). What moved product: not stated in the record as product movement; the register is a record system. Why it ended, in the archive's own words: "one writer could not keep up with several projects; records grew faster than product" (`archive/systems/README.md:8`). The S1 decision register states its own form: decisions are recorded once with their scope, approvals are closed facts, no failure claim without readback (`archive/PRINCIPLES.md:3-13`, P1-P4).

**S2 - operating system v2 (2026-10-24 to 2026-11-28).** Form: "two accounts (gdb on the computer, goreda on the phone), 25 workers each, cards in queue/, lanes per file owner, two labs (1nstinct, in2tinct) fed through bridge W- packets, the architect writing numbered blocks (87..199ep) into the inbox, approvals register, hourly owner messages, i2i relays" (`archive/systems/README.md:12`). What worked: "lanes by file ownership; labs for generic algorithms and fixtures; the five gates; English-only records" (`:13`). Why it ended, in its own words: "documents grew faster than code (RULES.md 25 KB, receipts, custody hashes, per-message confirmations); [figure withheld - private report]; many seats, little compile: Swift was rarely built before delivery; work reported as done before it ran on the owner's Mac; long chains of relays between the owner, the architect and the writers" (`:14`). Its own rule file is 25,637 B (`archive/systems/s2-os-v2/RULES.md`, `wc -c`), which is the "RULES.md 25 KB" in that sentence.

**S3 - architect-direct (2026-11-28 to 2026-12-06 03:00).** Form: no agent writer; the architect read code and logs and wrote "one self-checking patch script per change; the owner pasted it in Terminal, the script checked its anchors, committed both branches and ran ./build.sh --update" (`archive/systems/README.md:17`). What worked: "product moved every round (Gofile, camera live, record, 3D fixes); one state line was enough to resume; every feature logged its chain" (`:19`). Why it ended: "the owner did manual work every round (copy, run, send logs); one-shot anchors broke when the branch moved; the architect's usage limit stopped everything for 12 hours" (`:20`). The S3 record's first line is a STATE line written by the owner: `archive/systems/s3-architect-direct/ARCHITECT.md:1` "STATE 2026-11-28 (owner edit, overrides everything below until a new writer exists)".

**S3b - suspended interval (2026-12-06 03:00 to 14:59).** goreda and its push agent took over from the STATE line and the architect's last script; it shipped "camera stages 1 to 12 and the W1..W4 branches"; its lesson: "records that let another seat resume are worth keeping; gates pinned to fixed SHAs break when the branch moves" (`archive/systems/README.md:21-23`).

**S4 - instinct v4 (from 2026-12-06 16:00, live).** Form: "one writer, one block per round, owner only builds and tests, Codemagic only for risky changes, tiny records" (`archive/systems/README.md:27`). The round is defined as "one round = one owner test cycle" with five numbered steps, and step 3 is the owner pasting the block to goreda: "the only manual step left, because the architect has no write path" (`docs/SYSTEM.md:16-23`). Team line: "owner | architect Dia | goreda (deputy architect, orchestrator, only writer) | in2 (lab) | 1ns (lab ...)" (`docs/SEATS.md:1`).

What moved product, era by era, measured rather than asserted: S3 and S3b are the only eras where the record ties a product change to an owner test in the same row (61 of the 165 `docs/OWNER-LOG.md` rows name owner evidence, all of them before 2026-12-06 16:00; see R2). S4 has moved product too - the photon SDR-gamma fix, the wt_server admission fix and the installer retire authority are product - but in S4 the same row records "written" far more often than "built" (`docs/OWNER-LOG.md:2-5`).

## R2 - Throughput per day since S1

**The method, first, because the count depends on it.** `docs/OWNER-LOG.md` is the only append-only per-change record that spans S3 and S4 ("append-only, one line per change, newest first", `:1`). It starts at 2026-11-28 19:43 with the row that creates it ("OWNER-LOG started", L144), so **it cannot measure S1 or S2**: no per-change owner log exists for those eras. For S1 and S2 the only throughput evidence in the repository is the narrative in `archive/systems/README.md:8,14` and the S2 owner records (`archive/systems/s2-os-v2/docs/OWNER-RECORDS.md`, 33,457 B; `queue/ORDERS.md`, 202,126 B) - counts from those would be counts of orders, not of owner-tested changes. **I did not manufacture a per-day rate for S1/S2.** Everything below is S3 onward, measured from `docs/OWNER-LOG.md` at `main@dc0e278`.

Rows per day (`grep -cE '^-\s+2026'` per date, 165 rows total, 2026-11-28 to 2026-12-10):

| date | rows | era |
|---|---|---|
| 11-28 | 16 | S3 |
| 11-29 | 28 | S3 |
| 11-30 | 16 | S3 |
| 12-01 | 5 | S3 |
| 12-02 | 6 | S3 |
| 12-03 | 9 | S3 |
| 12-04 | 14 | S3 |
| 12-05 | 11 | S3 |
| 12-06 | 34 | S3b + S4 (S4 starts 16:00) |
| 12-07 | 4 | S4 |
| 12-08 | 7 | S4 |
| 12-09 | 1 | S4 |
| 12-10 | 14 | S4 |

Rows that name owner evidence (a log, a test, a run, a build on the Mac), by era: S3/S3b 61, S4a (12-07) 1, S4b (12-08) 2, S4c (12-09/10) 3. **S4 has 6 owner-evidence rows in 4.5 days against 61 in the 9 S3 days.**

Owner builds, red and green, as recorded: five consecutive build breaks on 12-07 (`docs/OWNER-LOG.md:24-28`, "first" through "fifth build break"), a red build at 11-29 01:22 (`:133`), a red build at 11-30 21:15 (`:97`), a red build at 12-05 23:40 (`:58`), a red Mac build at 12-06 02:45 (`:39`), a red build at 12-06 19:18 (`:168`), a green build at 12-08 03:20 ("update installed without errors, SELFTEST 3/3 PASS, 60 s watch clean", `:23`), a red owner run at 12-10 18:48 that "deleted 1803 files from the installed tree" (`:7`), and a red owner run at 12-11 02:17 on `6fefb63` (block `dia-20261211-0240` A: "compile/sign/install green in 133s, selftest 3/4, test gate failed on 250/593 installed vs 246/584 delivered"). Green owner builds in the whole record: the 12-08 03:20 row above, and the 12-06 19:05 build that crashed at launch and was fixed at 19:14 (`:164`). **Two rows state a verdict in green words, one of which crashed; the builds that ran are evidenced by the 67 owner-evidence rows, not by that count (correction 03:15, item 4).**

Time from a change being written to it running on the owner's Mac: the record's own latest verified tree is 2026-12-08 19:55 (`docs/REACH.md:3`, "owner build: tree a6f1154102b5 ... at 2026-12-08 19:55 ... provenance: by elimination + timestamps, NOT receipt-verified"). Between that tree and this report the delivery ref took 35 commits in the last 2h25m alone (R6/H1 below), and `docs/STATE.md:1` still reads "Owner build on record is still tree a6f11541 (12-08 19:55); no owner log since is held". Measured latencies that do exist in the record: delivery 05:53 -> owner run 18:48 is 12h55m (`docs/OWNER-LOG.md:14` then `:7`); gorav sync 04:13 -> delivery 05:53 is 1h40m (`:11`, `:14`).

One further count, because it is the vocabulary the system says it uses: `docs/WORKLIST.md` has 72 rows and its status column reads 28 "not started", 18 "written", 1 "built", **0 "owner-tested"** (`docs/WORKLIST.md:5` defines the value; the count is in section 9).

## R3 - Every failure since S1 that reached the owner's tree or stopped work

Classes, not incidents, with each incident's own record. "Recurred" means an instance after the fix.

| # | class | incidents (evidence) | fix | code/text | recurred |
|---|---|---|---|---|---|
| F1 | Swift written where no compiler exists, first compile is the owner's | 11-29 01:22 (`docs/OWNER-LOG.md:133`); 12-05 23:40 (`:58`); 12-06 02:45 (`:39`); five breaks 12-07 (`:24-28`); 12-08 01:38 (`:24`) | fix forward in the next round; `build.sh` now lists every error (f40d2788) | text + code | yes - 12-08 01:38 after the 12-07 five |
| F2 | a destructive update path: retirement or overlay deletes files the delivery does not carry | 12-08 03:16 `bb476c36` removed 34,561 files from `main` (`docs/architecture/AGENTS.md:54`, A17); 12-10 18:48 retired 1,803 files from the installed tree (`docs/OWNER-LOG.md:7`) | B27 push guard (text, `AGENTS.md:50`); 00405611 "a partial overlay never retires" (code); e93dc692 retire authority + 25-path cap (code); fed55dac rollback (code) | text then code | yes - the 1803-file retire is 12-10, after B27 was written 12-08 |
| F3 | verifying a model, a fixture or a stale ref instead of the real tree | R16 (`docs/FAILURE-PATTERNS.md:5-13`); `2ba2e8498`'s gate proven on a ref clone and failing on the installed tree at 02:17 (block `0240` B); three stale-ref failures in one night (block `0232` B) | R16 rule (text, `FAILURE-PATTERNS.md:13`); B28 live-ref rule (text, `AGENTS.md:51`); 0240 C (code: the gate reads the installed tree) | text + code | yes - three times on 12-10/11 |
| F4 | records written to two branches, so a reader's ref is stale | `f97e58f` "the two ARCHITECT-INBOX copies have diverged" (block `0232` B); `docs/STATE.md` stale on the delivery ref | block 0232 B: records go to `main` only (text) | text | open - the rule is 40 minutes old at this writing |
| F5 | the lab return leg | nine returns never reached the desk between 2026-12-10 13:30 and 12-11 02:15 (`docs/bridge/RETURN-PATH.md:7`); zero inbound agent messages from either lab ever (`:40`, `:64`) | RETURN-PATH.md rewritten twice in one night; final channel is the owner relay (`:44-52`) | text | open - "the channel is a plan, not a working pipe" (`:64`) |
| F6 | the desk's own record is wrong: clocks, counts, totals | round 183 stamped "03:40 +03" before 02:06 TR (`docs/bridge/DESK-RULES.md:7` note, `:20`); totals that disagree with their own per-file lines, "third round in a row" (`:26`); a two-method explanation for a count that was false (`:10`) | rules 10, 19, 20, 26 (text, `DESK-RULES.md`) | text | yes - three rounds in a row |
| F7 | status outruns evidence; a figure published to the wrong audience | A4 "38 identical status posts over 6h16m" (`AGENTS.md:8`); a cost figure stood in `goreda/bridge` (Public) until block `0220` A | B1/B13 (text); 0220/0222 sweep (text) | text | partly - A4 is an S2 observation, the public-repo figure is 12-11 |
| F8 | launch crash after a green build | 12-06 19:05 build crashed at launch (`docs/OWNER-LOG.md:164`) | post-launch watch with automatic rollback, `c3eb43eb7` (`:165`) | code | no recurrence in the record |
| F9 | a source file without its `delivery.tsv` row | 12-06 19:18 (`docs/OWNER-LOG.md:168`) | B19 (text, `AGENTS.md` B19) plus build.sh moving unrowed sources out of the build (code) | text + code | no recurrence in the record |
| F10 | the owner's own reports of the same defect, repeated | CGorExport folder present through several rounds (owner messages 12-11 02:40-03:00 in the phone channel, e.g. "how many rounds now and you still have not cleaned the CGorExport folder after gorencode; you keep stalling", translated); pip shortcut window-only; uindex returning nothing | retire path rebuilt over five commits 00405611, e93dc692, fed55dac, ae42b8460, 4a7633248, 15473183d, afce4dce7 | code | open at this writing |
| F11 | capacity idles and relays lengthen (S2 only) | A5 "23 of 28 workers idle" (`AGENTS.md:9`); the relay message cap was hit by per-row messages (`archive/systems/README.md:14`) | B5 triggers, B7 relay-message rule (text) | text | n/a after S2 |

## R4 - Rule inventory: every live text rule and every code gate

Text rules, counted at `main@dc0e278`:

| file | count | origin | ever enforced / removed |
|---|---|---|---|
| `docs/architecture/AGENTS.md` | 18 facts (A1-A18), 25 laws (B1-B23, B27, B28), 1 change rule (`:42`) | each carries its own evidence line, by that file's own law | the change rule at `:42` says a new rule "removes one that the evidence shows is cost"; **no rule in the file records a removal** |
| `docs/SYSTEM.md` | 6 sections, 24 bullets | S4 design, 2026-12-06 | enforced by the writer's push routine; no removal |
| `docs/RULES-V4.md` | 13 bullets | the owner's standing rules, each with a time | n/a (owner's words) |
| `docs/SEATS.md` | 5 seat cards + 7 lab facts + CI paragraph | team line 2026-12-07 14:07 | card facts carry "checked <date>" (B14) |
| `docs/TRIGGERS.md` | 3 rows | "Anything not listed here is stopped" (B15) | one row marked "not yet checked against a live wake list" (`:3`) |
| `docs/FAILURE-PATTERNS.md` | 1 rule (R16) | 2026-12-11 architecture-gate investigation | new, untested |
| `docs/bridge/DESK-RULES.md` (bridge) | 26 rules, in force from 2026-12-11 00:05 | written in one night, most by goreda itself | **rule 3 deletes an older cap** ("The old cap rule is deleted ... was QUEUE-1NS.md:123") - the only recorded rule deletion I found |
| `docs/bridge/RETURN-PATH.md` (bridge) | 1 channel, 4 return states | written twice on 12-11 | the agent-message channel was "withdrawn the same night" (`:36`) |
| `docs/blocks/` | 32 files on `main` | S4 block record | the 14 blocks of 12-11 02:05-02:40 and this review's own block are **not** in it (see N2) |

Code gates, named ones only: `tools/architecture.py` (assessment PASS, findings=0), `Tests/Architecture/manifest_tree_test.py` (2,562 rows, 0 mismatches at the delivery tip), the test gate (`architecture/test-gate.tsv`, 249 suites / 249 rows), `tools/push_gate.py` (160/160), `tools/sha-gate.py`, `tools/check-identity.sh`, `Tests/Photon/photon_scope_gate.py`, the Lua 5.1 bytecode gate, `settle_rule` / `settle_idle` / `cut_summary`, the provider-marker test, `ratchet_deepen_test`, `update_retirement_test`, `docs/delivery/record-lint.py`, the class-S and class-E receipt gates, the feature-presence gate, the production-integrity gate, `retire_tsv_test.py`, and the build.sh gates (release integrity before install, retire authority + 25-path cap, rollback on a refused build, one install state line per run). **Twenty-odd code gates against 100-odd text rules**, and every code gate in the list has a named incident in R3 behind it.

One rule was retired by code, not text: the 150-line lower bound on new station files ("retired in both `tools/check-structure.sh` and `tools/push_gate.py`", `docs/ARCHITECT-INBOX.md:13`). Its wording is stale in `check-structure.sh` while the enforcement is gone - the file's own words.

## R5 - Capacity versus path

**Capacity.** The owner's statement that each instinct can run at least 20 workers is **not in `docs/SEATS.md`**: `grep -i "worker" docs/SEATS.md` returns three lines, none a count (`:2` names goreda's three workers, `:23` "has its workers write product", `:24` the desk as "one standing goreda worker"). The only worker numbers in the repository are historical: "25 workers each" for S2 (`archive/systems/README.md:12`) and "23 of 28 workers idle, [figure withheld - private report]" (`docs/architecture/AGENTS.md:9`). **Today's worker count per instinct is not recorded anywhere I could read.** So "at least 20 per instinct" is confirmed only as an owner statement, not from SEATS.

**The path a unit of lab work takes, counted at today's rules:**
1. the desk cuts a card from a `snapshots/main-bytes/gorav-<sha12>/` directory (`DESK-RULES.md` rule 15);
2. the lab writes the module and its tests (Linux);
3. the lab publishes the return (today: attach to its message to the owner);
4. the owner forwards it to goreda, goreda hands it to the desk (`RETURN-PATH.md:44-52`);
5. the desk verifies `SHA256SUMS`, secret-scans, mirrors to `returns/<id>/`, decides integrate / revise / reject (`:55-60`);
6. goreda integrates on `gorav main`;
7. the vendor refresh (C6) copies `gorav main` into `archive/gor/Packages/gorav` on the delivery ref;
8. the owner runs `./build.sh --update --no-watch` and sends the diag bundle;
9. (the architect's own definition of "product" adds a third proof: a `[gorav]` log line in the owner's diag bundle, block `dia-20261211-0205` A).

**Eight to nine steps, three of them through the owner.** Time at each step where the record has it: desk round 15 minutes (`DESK-RULES.md:7`), card cut to return 2-4 lab hours (rule 2), return to mirror one round, gorav merge to delivery 1h40m on 12-10 (`OWNER-LOG:11` -> `:14`), delivery to owner run 12h55m on 12-10 (`:14` -> `:7`). Where it waited: on the owner (one paste and one build per round, `SYSTEM.md:20-22`), on the architect's usage limit (12 h, `archive/systems/README.md:20`), on the lab transport (9 returns, `RETURN-PATH.md:7`), and on CI (the Codemagic queue, `docs/STATE.md:1`).

## R6 - The architect's findings, tested

**H1 - records outgrow product. CONFIRMED, and understated.**
- S1 and S2 say it themselves (`archive/systems/README.md:8`, `:14`).
- Bridge rounds 105 to 194 run from 2026-12-10 03:43 (`docs/OWNER-LOG.md:13`) to 2026-12-11 02:14 (`b1cbc113`, "bridge: desk round 194"): 90 rounds in 22h31m, and 40 of them landed between 00:19 and 02:14 on 12-11 (`git log` on the bridge).
- The delivery ref took **35 commits between 12-11 00:36 and 03:01** (commits page at `mac-source-sync-20261103`). I read the changed-path set of every one of the 35 from its `.patch`: **17 of the 35 touch no file under `archive/gor/Sources`, `archive/gor/Resources`, `archive/gor/Tests` or `archive/gor/Package.swift`**; 18 touch code or tests (counts in section 9).
- The architect's phrase "no change to what the app does" does not appear in either record: `grep -c "no change to what the app does" docs/OWNER-LOG.md` -> `0`, and the same grep over the bridge clone -> `0`. The substance is confirmed; the quoted log line is the architect's summary, not a line in the record. **Correction 03:15, item 1: the phrase is in the delivery ref's `docs/OWNER-LOG.md` twelve times; this paragraph was wrong and the objection is withdrawn.**

**H2 - distance to the owner's Mac decides speed. CONFIRMED.**
- S3 was one step and "product moved every round" (`archive/systems/README.md:17-19`).
- Today the owner build on record is tree `a6f11541` (= delivery `a5e9c0ac`) at 2026-12-08 19:55, and REACH marks it "NOT receipt-verified" (`docs/REACH.md:3`).
- The vendored gorav on the delivery ref is `8ff97f2` (block `dia-20261211-0205` A: "gorav last vendored 8ff97f2, 64eae5c"). `gorav main` has taken at least 35 commits since (`0c01c0c70` back to `fa2f3fe42` on one page, none of them `8ff97f2`), and four counted lab products landed on it at 12-11 01:30 (`e12c045ae`, "Subtitles: land the four counted round-162 lab products"). So: lab products on `gorav main`, zero in the owner's build.
- Every row of `docs/REACH.md` from line 7 down reads "in owner build? no (tree a6f11541)".

**H3 - the dominant damage class is verifying a model instead of the real tree. CONFIRMED.**
- 12-10 18:48 partial overlay read as a full delivery, 1,803 files retired (`docs/OWNER-LOG.md:7`).
- `2ba2e8498` gate proven on a ref clone, failing on the installed tree at 02:17 (block `0240` B, and 0240's own numbers: 250/593 installed vs 246/584 delivered).
- Three stale-ref failures in one night, with the root cause named: records written to two branches (block `0232` B).
- R16 fixture-as-proof (`docs/FAILURE-PATTERNS.md:5-13`).
- The architect approved photon from diffs and it crashed: `photon.lua` died on `math_max`/`math_abs` resolving to nil because they were locals declared later in the file (`docs/OWNER-LOG.md:4`, mpv.log:166). Confirmed from the row.
- Figures published without checking repo visibility: `goreda/bridge` is Public and carried a [figure withheld - private report] until block `0220` A; visibility then read live at 02:16 TR as "goreda/bridge Public, goreda/instinct Private" (`0222` A). Confirmed. The architect names itself as the cause in `0220` A ("Fact missed by the architect").

**H4 - a single point stops everything. CONFIRMED.**
- The architect's usage limit stopped S3 for 12 hours (`archive/systems/README.md:20`); A12 says the same as a fact ("nothing may wait for it", `AGENTS.md:16`).
- One desk answer took 10h50m: the RETURN-PATH record dates the transport break at 2026-12-10 13:30 and the replacement channel at 2026-12-11 02:15 (`RETURN-PATH.md:7`, `:36`), which is 12h45m; the desk's own first line about it is round 183 at 02:01 (`440ee1fd`). Either way the order of magnitude is confirmed; the exact 10h50m is not in the record I read. **Correction 03:15, item 2: the figure is in the record at bridge `440ee1f` (`INBOX-1NS.md:223`, `STATE.md:12`) and it measures the G1179 answer delay.**
- Lab returns had no recipient: confirmed in the desk's own words ("zero inbound agent messages", `RETURN-PATH.md:40`; "the channel is a plan, not a working pipe", `:64`).

**H5 - destructive operations run unattended. CONFIRMED.**
- `bb476c36` removed 34,561 files from `main` (`AGENTS.md:54`, A17; `docs/OWNER-LOG.md:22`).
- build.sh retired 1,803 files on the owner's disk (`docs/OWNER-LOG.md:7`).
- `gorav main` branch protection: read live this session at `github.com/goreda/gorav/branches` (HTTP 200) - the page says **"main branch isn't protected"**. Confirmed at `gorav@0c01c0c7`.

**H6 - rules hold when they are code and fail when they are text. PARTLY.**
- Held as code: the rollback (fed55dac, "a refused build undoes its own install, byte for byte") - the 02:17 run reports "rollback 23 paths" (block `0240` A); the 25-path cap (e93dc692, quoted at `docs/ARCHITECT-INBOX.md:1311`); the photon scope gate (`photon_scope_gate.py`, `docs/OWNER-LOG.md:4`).
- Failed as text: B28 "live ref before any sha claim" broke three times on 12-10/11 (block `0232` B names the cause), and A18 already recorded three stale-read corrections on 12-10 (`AGENTS.md:55`).
- "The AGENTS clause that removes a costly rule was never used": confirmed. `AGENTS.md:42` is the clause; the file contains no record of a rule removed by it, and the only deletions of rules I found are in the desk's own rules (`DESK-RULES.md` rule 3) and the 150-line retirement in code (`ARCHITECT-INBOX.md:13`).
- One correction to the hypothesis: a text rule did hold tonight - rule 25 (a channel names its recipient) is what killed the agent-message channel within an hour (`RETURN-PATH.md:36-40`). Text held where the failure was cheap to see.

**H7 - "round" drifted. CONFIRMED.**
- `docs/SYSTEM.md:16` "one round = one owner test cycle".
- `docs/bridge/DESK-RULES.md:7` "A desk round every 15 minutes, day and night. Rounds do not wait for returns", with the correction that the round was 30 minutes at 00:02 and 15 from then.
- The bridge history shows the drift in the data: 40 round commits between 00:19 and 02:14.
- Attribution: the desk's rules were written by goreda (the desk is a goreda worker, `docs/SEATS.md:24`), under architect blocks 2355/0005. The drift is the desk's practice under the architect's blocks; the block that renamed the round is `dia-20261211-0210` C.

**H8 - capacity is wired into one serial lane. PARTLY.**
- One writer: `docs/SEATS.md:1` ("only writer"), `SYSTEM.md:31-32`.
- One desk: `SEATS.md:24`.
- One owner run: `SYSTEM.md:20-22`.
- The 60+ worker figure is not recorded (R5). What is recorded is 25 per account in S2 (`archive/systems/README.md:12`) and 28 in A5. Three accounts at those numbers reach 60-75, so the arithmetic is plausible, but **no current record states it**.
- "The labs read only the public bridge; gorav is private": confirmed by visibility - `goreda/bridge` Public, `goreda/gorav` Private (`github list-repos` this session), and A7 "private repos 404" for the labs (`AGENTS.md:11`).

**H9 - architect reflex. CONFIRMED, with the count I can prove.**
- The owner's own channel carries, between 02:05 and 02:40 on 12-11: `dia-20261211-0205`, `0210`, `0210-add`, `0215`, `0215-add`, `0220`, `0222`, `0225`, `0228`, `0232`, `0240`, `0240-add` - **12 blocks in 35 minutes**, plus a note ("0222 stands as sent; two notes on the 0220 ack") and a "PRE-FLIGHT for dia-20261211-0222 (filed after the fact)".
- Five of the 12 correct the one before them, by their own words: `0222` "amends 0220"; the 0222 note revises the 0220 ack; `0225` "STOP: goreda/instinct docs/STATE.md exists" corrects the premise of the round; `0228` corrects `0225` ("8585a06 is off main; nothing lost; do not push it"); `0232` corrects `0228` ("Correction to the 0228 ack"). **Five corrections to 12 blocks in 35 minutes.**
- None of these 12 is in `docs/blocks/` (N2).

**H10 - what worked and must survive. CONFIRMED.**
- S3's every-round product movement (`archive/systems/README.md:19`).
- S2's file-ownership lanes (`:13`).
- Labs strong on algorithms, fixtures, tests, review (`docs/SEATS.md:30-40`; four counted products landed at `e12c045ae`).
- Rollback (fed55dac; 02:17 "rollback 23 paths", block `0240` A).
- Diagnosis from the owner's diag bundle inside an hour: 12-09 00:36 the jitter cause is named from the log in the same row (`docs/OWNER-LOG.md:16`).

## Findings the architect did not list

**N1 - the "0 in the owner build" figure is itself unverified.** REACH says the owner build tree is known "by elimination + timestamps, NOT receipt-verified" (`docs/REACH.md:3`). H2's zero is therefore a zero against an inferred tree, not against a receipt. The fix is one line in the owner's diag bundle, not a new gate.

**N2 - the block record is not durable.** `docs/blocks/` ends at `dia-20261210-1840`. The 12 blocks of 02:05-02:40, the 0155 and 0300 blocks, and this review's own block exist only in the owner's chat. `SYSTEM.md` makes the block the only channel from architect to writer (`:18-22`), and the only copy of 14 blocks from tonight is a phone transcript. Two consequences: the writer cannot re-read a block after a reset, and the review's own specification is not in the repository.

**N3 - the desk wrote itself a code of conduct during the night.** 26 rules in `docs/bridge/DESK-RULES.md` between 00:05 and 02:13, most authored by the desk itself ("goreda, 2026-12-11 00:15", rules 10-26). The block `0300` amend withdrew the freeze (`dia-20261211-0300-amend` B), so the review freezes no rule and these 26 predate it and are constrained by nothing in the review (correction 03:15, item 5). Whatever the review decides, this is the clearest instance of the record growing by rule rather than by measurement: 26 rules in 2h08m, and the same document records three counting defects in three consecutive rounds (rule 26).

**N4 - the test gate is red by construction on any installed tree.** 0240 B: the gate compares `architecture/test-gate.tsv` against the tree, and the owner's installed tree keeps files no delivery carries "by design". A gate that fails on the designed state of the machine it measures will be read as noise and then ignored - which is what happened at 02:17, where the compile was green and the gate was red.

**N5 - the owner's worklist has no owner-tested row.** 72 rows: 0 at "owner-tested", 18 "written", 1 "built", 28 "not started" (`docs/WORKLIST.md:5`). The status vocabulary exists and is unused, which means the one live list cannot answer "what has the owner actually tested".

**N6 - the bridge is a second product.** 522 `returns/` directories, 418 `packets/` directories, an 810-line `LAB-BOARD.md`, a 475-line `REACH.md`, 100 commits since 12-10 00:00 and 49 already on 12-11. It is public, it is the labs' only channel, and it is where the desk's 26 rules live. Nobody counts it as a deliverable, and it is the largest single artifact the system produces.

**N7 - the record's own file history shows the churn.** `archive/gor/build.sh` took 36 commits on the delivery ref since 2026-11-25, of which the last 9 are all install/retire/rollback/gate work between 12-10 18:57 and 12-11 02:53 (`afce4dce7`, `15473183d`, `4a7633248`, `ae42b8460`, `4778abbda`, `2ba2e8498`, `f0fe6b1c1`, `f26c19986`, `e93dc6920`, `fed55dac1`, `00405611d`). The installer is the most-edited file in the product and the only one whose edits are all damage control.

**N8 - the architect's own read set is one page deep.** Block `0155` reads "delivery ee60c46", block `0205` reads "gorav last vendored 8ff97f2", block `0228` reads `dc0e278`. Each is a fresh read, which is the rule; but each block then reasons about a branch that moved during the block's own drafting, and 0232 B names exactly that failure.

## R7 - goreda's own record

Where goreda produced most value, by the same evidence:
- **S3 patch-script rounds.** The record ties each round to an owner test in the same row: 61 of 165 rows name owner evidence, all before 12-06 16:00 (`docs/OWNER-LOG.md`, counts in section 9). The Gofile fix, the camera stages, the export path and the 3D fixes are in those rows.
- **S3b takeover.** "camera stages 1 to 12 and the W1..W4 branches" shipped while the architect was out (`archive/systems/README.md:21`).
- **Code that closed a failure class.** fed55dac (rollback), 00405611 (partial overlay), e93dc692 (retire authority + 25-path cap), the test gate, the photon scope gate, the provider marker. These are the rules in R4 that held.
- **Diagnosis from a log.** 12-09 00:36, cause named in the row (`docs/OWNER-LOG.md:16`); 12-11 02:22-02:24, the test-gate diagnosis reached before the architect's 0240 and agreeing with it (block `0240-add` A).

Where goreda over-produced or erred, same standard:
- **`bb476c36`**: pushed `main` from an empty-index copy and removed 34,561 files (`AGENTS.md:54`). Restored at `c8f4f6ce` (`docs/OWNER-LOG.md:22`). Goreda's own.
- **The 1,803-file retire** on 12-10 18:48 (`docs/OWNER-LOG.md:7`): a destructive path ran unattended on the owner's disk.
- **Stale refs and a false "absent"**: the 02:25 block records goreda claiming `docs/STATE.md` was "not present, only under archive" with no command behind it, when it existed on `main` (block `0225` A). The rule that would have caught it (a "none" statement quotes its command) was written 14 minutes earlier.
- **Record churn.** 17 of 35 delivery commits in the last 2h25m touch no code or test file; `docs/ARCHITECT-INBOX.md` is 263 KB over 102 entries; `docs/STATE.md` carries 8 rewrite stamps in its first line; the desk wrote 26 rules in one night and then recorded three counting defects in three rounds.
- **Reading numbers off a table one position wrong** and reporting a disagreement that did not exist (`DESK-RULES.md` rule 10), and **stamping rounds with times ahead of the clock** (rule 20). Both are goreda's, both are in goreda's own rule file.
- **Publishing a [figure withheld - private report] into a public repository** (block `0220` A). The architect names itself for missing the visibility; the file was written by the desk.

## What could not be read, and why

1. **A full clone of `goreda/instinct` and `goreda/gorav`.** No credential for either private repository exists in this workspace. Read through the API instead. Therefore: no `git log --follow` on any path (the build.sh history in N7 is the commits page for that path, one page deep), no `git blame`, no reflog, no "which branches contain this commit" answer.
2. **The owner's Mac.** No diag bundle, no `app.log`, no installed-tree listing. Every statement about what is running on his machine is a statement about a record, and REACH says that record is inferred (`docs/REACH.md:3`).
3. **S1 and S2 throughput.** No per-change owner log exists for either era. `docs/OWNER-LOG.md` starts 2026-11-28 19:43. `archive/systems/s2-os-v2/docs/OWNER-RECORDS.md` and `queue/ORDERS.md` are order records; counting them would count orders, not tested changes. I did not convert one into the other.
4. **`archive/PROJECT-STATE.md` (241 KB), `archive/gor/JOURNAL.md` (180 KB), `archive/DECISIONS.md` (123 KB), `archive/SESSION-LOG.md` (96 KB), `archive/systems/s2-os-v2/queue/ORDERS.md` (202 KB).** Read at head and by grep for the specific facts cited; not read end to end. Nothing in R1-R7 rests on a claim from those files that I did not read directly.
5. **The labs' own pages and their returns.** Read only through the bridge clone and the desk's records. The nine lost returns are lost to me for the same reason they were lost to the desk (`RETURN-PATH.md:7`).
6. **Codemagic and Actions logs.** Not read. Every compile claim in this report is either an owner run or a receipt named in a row, never a CI page.

## 9. Commands behind the counts and the "none/absent" statements

```
# refs, read live 2026-12-11 03:03-03:05 +03 from github.com/<owner>/<repo>/commits/<branch>
instinct main                 dc0e278a71c25c91027466993be8893f1158fdff
instinct mac-source-sync-20261103  afce4dce78932a612b234c6f3dea661ed8043d7b
gorav main                    0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71
bridge main                   b1cbc113f106e566a47c3e2b4fb7ee6f9f929e6f

# OWNER-LOG rows and per-era split
grep -cE '^-\s+2026' docs/OWNER-LOG.md            -> 165
rows naming owner evidence (regex owner log|owner test|owner run|owner check|owner build|...)
                                                   -> 67 (S3/S3b 61, 12-07 1, 12-08 2, 12-09/10 3)

# WORKLIST status column
72 rows; owner-tested 0; written 18; built 1; not started 28

# delivery ref, last 35 commits 2026-12-11 00:36-03:01
for each commit: fetch /commit/<sha>.patch, count paths, count paths under
archive/gor/{Sources,Resources,Tests}/ and archive/gor/Package.swift
                                                   -> 17 of 35 with zero such paths

# phrase the architect quotes
grep -c "no change to what the app does" docs/OWNER-LOG.md      -> 0
grep -rn "no change to what the app does" (bridge clone)        -> 0

# worker counts in SEATS
grep -i "worker" docs/SEATS.md                                  -> 3 lines, none a count
grep -n "25 workers each" archive/systems/README.md             -> :12

# branch protection, live read
github.com/goreda/gorav/branches -> "main branch isn't protected"

# bridge size
ls returns | wc -l -> 522 ; ls packets | wc -l -> 418 ; wc -l LAB-BOARD.md -> 810
git log --since='2026-12-10 00:00' --oneline | wc -l -> 100
git log --since='2026-12-11 00:00' --oneline | wc -l -> 49

# blocks committed vs delivered
ls docs/blocks -> 32 files, last dia-20261210-1840
blocks in the owner's channel 12-11 02:05-02:40 -> 12 (+1 note, +1 pre-flight)
```

## correction 03:15

Block `dia-20261211-0315` items B, C and F, plus the FaceHold instance the ops answer produced and one limit on R4 that the same answer exposed. Six statements in this report were wrong, unsupported or understated as written. Each is corrected below with the command re-run, and where an objection is withdrawn it says so.

### 1. "no change to what the app does" does exist, on the other ref (H1). Wrong as written.

The report said the phrase "does not appear in either record". It appears twelve times in the delivery ref's `docs/OWNER-LOG.md` and zero times in `main`'s, and the report grepped `main@dc0e278` only.

```
tools github get-file-content --path docs/OWNER-LOG.md --ref main --json | jq -r .content | grep -c "no change to what the app does"
-> 0            (main@dc0e278, 170 lines)
tools github get-file-content --path docs/OWNER-LOG.md --ref mac-source-sync-20261103 --json | jq -r .content | grep -c "no change to what the app does"
-> 12           (mac-source-sync-20261103@afce4dce, 191 lines)
grep -rc "no change to what the app does" /downloads/bridge
-> 0            (bridge main@b1cbc113, every file)
```

The delivery ref's own rows, quoted: 2026-12-11 01:49 "the Space gate's test now checks for the call itself rather than any name starting with it ... no change to what the app does; test tooling only"; 01:45, the same closing words; 01:40 "PPController.swift was 4074 lines against a 4000 ceiling, so its geometry half moved into PPController+Geometry.swift ... no change to what the app does; a file split, no code change".

So the objection I raised against the architect is withdrawn. H1's substance stands and its evidence is stronger than I wrote: the writer's own log says, in the writer's own words, that these rows changed nothing the app does.

### 2. "10 h 50 min" is in the record, and it measures a different thing (H4). Wrong as written.

It is in the bridge at `440ee1fd9610836d89fcf09fbeeb74b4ef162a35` (committed 2026-12-11T02:01:48+03:00, "bridge: desk round 183"). `INBOX-1NS.md:223` at that commit reads "arrived at 00:05 against a 30-minute service time, 10 h 50 min late"; `STATE.md:12` at the same commit reads "the desk owed 1ns an answer for 10 h 50 min against a 30-minute service time".

```
git show 440ee1f:INBOX-1NS.md | sed -n '223p'          -> the sentence above
git show 440ee1f:STATE.md     | grep -n "10 h 50 min"  -> 12: the sentence above
```

It measures the G1179 answer delay, not the 13:30-02:15 transport break. H4 is therefore confirmed with its own figure restored, and my note that the figure was unsourced is withdrawn. The transport break stays as measured (13:30 to 02:15, 12h45m), as a separate fact.

### 3. The architect accepted both refuted objections without checking them.

Recorded as block `0315` B states it: at 03:09 the architect accepted the two objections above before either ref was re-read, and both turned out to be wrong. It is the same class as H3 on the reviewer's side, and it is why the two corrections above are quoted with their commands.

### 4. R2's "two green builds" counted green words, not builds.

`grep -cE "PASS|green|installed without errors|SELFTEST"` over `docs/OWNER-LOG.md` returns 12 rows at `main` and 14 at the delivery ref, and several of those rows are not build verdicts at all (a policy row, a merge candidate, a shader probe). The log does not record a verdict per build, so "two green builds in the whole record, one of which crashed" counted the rows that use green language, not builds that ran.

The figure that is actually in the record, and the one the rest of this report uses, is the owner-evidence count: 61 rows in S3/S3b and 6 in S4 name a log, a test, a run or a build, and a change the owner tested ran on a built app. Corrected sentence: **the log states a build verdict in green words twice (12-06 19:05, which crashed at launch, and 12-08 03:20); the builds that ran are evidenced by the 67 owner-evidence rows, not by that count.**

### 5. N3: the amend withdrew the rule freeze.

`dia-20261211-0300-amend` B withdraws PURPOSE line 2, the whole "DURING THE REVIEW" section and PRE-FLIGHT 3's freeze sentence, and A says the review changes nothing in the running system. The review therefore freezes no rule, and the desk's 26 rules are constrained by nothing in this review. N3's last sentence is corrected to: the amend withdrew the freeze, so N3 stands as an observation about the record growing by rule, not as a conflict with a freeze.

### 6. Header time.

The header time was the drafting window, not the commit. The text as first landed is commit `5bce668265b47a25440545d454af59fee85c0abc`; the corrections before this section are commit `90576f30793c88bd040926fb03ea354a6c9b7550`, whose own record reads `Date: Fri, 11 Dec 2026 03:09:37 +0300`. The header now carries the drafting window and names the commit time as the authority.

### 7. The FaceHold instance (H3), and a sharper H6.

- `archive/gor/Tests/gorTests/FaceHoldEyeRectChecks.swift` arrived in `2abaff4b58a703063e62812ce0e4beaaeb1d6850` (12-07, dia-1545) calling `FaceHold.reason` and `FaceHold.resumeAfterGood`, which existed then as `enum FaceHold` at `Wireframe.swift:1276` of that commit.
- The camera fold `a9331fb92c5ce2117aa7c97ed018640ddee64b2d` (12-08 04:54, "Camera: fold FaceHold, EyeRectResolver, HandInputChoice, MaskSmoother") touched seven paths and not the test. By that commit the wire type is `enum WireFaceHold` at `Wireframe.swift:1316`, and `struct FaceHold` at `FaceHoldMachine.swift:154` has no `reason` and no `resumeAfterGood`. From that day the test could not compile.
- The first compiler was a Codemagic build, `6b1b3726` on `ci/compile-audio-env`, red at 23:57Z on 12-10: ten `type 'FaceHold' has no member 'reason'` and two `type 'FaceHold' has no member 'resumeAfterGood'`. **The count's source is ops' report, not the log**: the Codemagic web UI renders empty to fetch (`docs/STATE.md:1`), so I did not read the log myself.
- The repair `21d095abf6cb148d889044808def3b35b4d59ff7` (12-11 00:10:15 +03) changes exactly six lines, `FaceHold.` to `WireFaceHold.`, and no assertion: `diff` of the file at `2abaff4` against the file at `21d095ab` is those six lines.
- **H3 instance:** code landed on the strength of a description rather than a compile. It reached the delivery ref and would have reached the owner's tree had the audio build not been the first to compile it.
- **H6, sharper than the hypothesis:** the rule that names this shape is code (`tools/push_gate.py` B1, "Type.member where the type is declared in the tree and no declaration of that member exists"), and it fails twice. It is not invoked at the landing point, and it does not read the tree the failure was in: `push_gate.py:106` skips anything under `Tests/`, and the same skip repeats at `:197` and `:208`. A rule that is code but scoped away from the failure is a text rule with extra steps. The `Tests/` skip is quoted from ops' account of the file; item 8 says why I could not read the file itself.

### 8. `tools/push_gate.py`: the file is not at either ref I can read, which limits R4.

R4 lists `tools/push_gate.py (160/160)` as a code gate. The file is not at `main` (`tools/push_gate.py` returns HTTP 404) and the delivery ref has no `tools/` directory at its root (root listing read at `mac-source-sync-20261103`). Ops runs it from its own clone, which is the Mac push flow. So R4's entry for that gate rests on the record's own references and on ops' account of the file, not on a file I read, and the line numbers in item 7 are ops'.

### 9. Absence claims, and the refs and files each one searched.

Every "none / absent / not in the record" statement in this report, with what it covered. Unless the row says otherwise the claim was checked at `main@dc0e278`; where the delivery ref `mac-source-sync-20261103@afce4dce` carries the file it was checked there too, and where it does not, the row says so.

| claim | refs and files searched | result |
|---|---|---|
| the phrase "no change to what the app does" is in neither record (H1) | `docs/OWNER-LOG.md` at both refs; bridge clone, every file | **wrong**: 12 at the delivery ref, 0 at main, 0 in the bridge (item 1) |
| the 10 h 50 min figure is not in the record (H4) | bridge clone, every file, and at `440ee1f` | **wrong**: in two files at `440ee1f` (item 2) |
| today's worker count per instinct is not recorded (R5) | `docs/SEATS.md` at main (`grep -i worker` returns three lines, none a count); `archive/systems/README.md` (25 per account, S2); `docs/architecture/AGENTS.md:9` (23 of 28 idle). `docs/SEATS.md` and `docs/architecture/AGENTS.md` return HTTP 404 at the delivery ref, so those two were checked at main only | stands |
| the 60-worker figure appears nowhere (H8) | the same three files, same refs | stands |
| `docs/blocks` ends at `dia-20261210-1840` (N2) | main: `docs/blocks` listing, 32 files; delivery ref: `docs/blocks/dia-20261210-1840.md` returns HTTP 404, and the delivery ref's root listing has no `docs/blocks` directory | stands |
| no rule in `AGENTS.md` records a removal (R4) | `docs/architecture/AGENTS.md` at main, read in full; 404 at the delivery ref | stands, at main only |
| `docs/FAILURE-PATTERNS.md` carries one rule (R4) | at main; 404 at the delivery ref | stands, at main only |
| no credential for either private repository exists in this workspace | the workspace itself | stands |
