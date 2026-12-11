# SYSTEM DESIGN - goreda

Block `dia-20261211-0300`, phase 2, sealed deposit. Written 2026-12-11 03:15-03:55 +03 by goreda, from `docs/review/EVIDENCE-REPORT.md` (landed on `main`, commits `5bce6682` and `90576f30`) and from sources read directly at the refs that report names. No lab design was read, requested or received before this file was written; the deposit order the block sets (goreda first) is met.

Refs used here, as read in phase 1: `goreda/instinct` `main@dc0e278a71c25c91027466993be8893f1158fdff`, delivery ref `mac-source-sync-20261103@afce4dce78932a612b234c6f3dea661ed8043d7b`, `goreda/gorav` `main@0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`, `goreda/bridge` `main@b1cbc113f106e566a47c3e2b4fb7ee6f9f929e6f`. Counts and the commands behind them are in the evidence report, section 9.

## D1 The problem in one paragraph, with the three facts it rests on

The product of this system is a change the owner has tested on his own Mac. S4 was built to make that cheap: one writer, one block, one round, the owner only builds and tests (`docs/SYSTEM.md:16-23`, `archive/systems/README.md:27`). It made the distance long instead. A unit of work crosses eight or nine steps, three of them through the owner, and the last hop measured 12h55m on 12-10 (`docs/OWNER-LOG.md:14` then `:7`). In the same weeks the record became the largest artifact the system produces (`goreda/bridge`: 522 `returns/`, 418 `packets/`, an 810-line `LAB-BOARD.md`, 100 commits in one day) while the classes that damage the owner's tree stayed open behind text rules. This design moves the two things that decide both speed and safety: the first compiler moves from the owner's build to landing, and the record becomes receipts a script can check.

The three facts it rests on:

1. **Output is low and falling.** 61 rows of `docs/OWNER-LOG.md` name owner evidence in the 9 days of S3/S3b; 6 rows do in the 4.5 days of S4 (`main@dc0e278`, counts in report section 9). Two green owner builds exist in the whole record and one of them crashed at launch (`:164`).
2. **The distance is the cost.** 8 to 9 steps from a unit of work to the owner's Mac, 3 of them through the owner; the owner build on record is tree `a6f11541` at 12-08 19:55 and `docs/REACH.md:3` marks it "NOT receipt-verified". The delivery ref took 35 commits in the last 2h25m of the record, 17 of which touch no code or test.
3. **Rules hold as code and fail as text, and a code rule can fail twice: not invoked, or invoked where the failure is not.** About 100 live text rules against about 20 code gates, and every code gate in the inventory has a named incident behind it (report R4). B27, written 12-08 to stop destructive pushes, did not stop the 1,803-file retire on 12-10 (`AGENTS.md:50`, `OWNER-LOG.md:7`). The compile rule that names the FaceHold break exists as code (`tools/push_gate.py` B1: `Type.member` where the type is in the tree and no such member is declared), it is not invoked where landings happen, and it never reads the tree the failure was in: `push_gate.py:106` skips anything under `Tests/`, and the same skip repeats at `:197` and `:208` (read from the file this session).

## D2 Roles

| seat | where it sits in this design | why, from evidence | its own worst, same standard |
|---|---|---|---|
| owner | builds and tests a **batch**, not a round; his line is the only receipt that counts | the only receipt-verified truth in the record is his diag bundle; today he does one paste and one build per round (`SYSTEM.md:20-22`), which is the step that produced the 12h55m latency | his reports repeat because nothing closes them: the CGorExport folder survived several rounds (owner messages 12-11 02:40-03:00, translated) |
| goreda | integration, the delivery ref, and the receipts; **not** unilateral destructive authority | best record: S3 patch rounds (61 owner-evidence rows), code that closed classes (`fed55dac`, `00405611`, `e93dc692`, the photon scope gate), diagnosis from a log inside the hour (`OWNER-LOG.md:16`), the test-gate diagnosis that reached the architect's 0240 from the other side | `bb476c36` removed 34,561 files from `main` by pushing an empty-index copy (`AGENTS.md:54`); the 12-10 18:48 retire removed 1,803 files from the owner's disk (`OWNER-LOG.md:7`); a false "absent" about `docs/STATE.md` with no command behind it (block `0225` A); 17 of 35 delivery commits in 2h25m touch no code; a lab budget figure published into the public bridge (block `0220` A); 26 desk rules written in 2h08m and then three counting defects in three rounds (`DESK-RULES.md` rule 26). One shape covers all of them: goreda acted on a model of the tree instead of the tree, and wrote record instead of measuring |
| in2, 1ns | own disjoint module and test paths, own compile, returns as a directory | strong on algorithms, fixtures, tests and review (`SEATS.md:30-40`; four counted products landed at `e12c045ae`) | nine returns never reached the desk between 12-10 13:30 and 12-11 02:15 (`RETURN-PATH.md:7`) - the transport failed, not the work |
| architect | diagnosis and review of a batch, no write path, and **no gate that can stop the line** | A12 already says nothing may wait for it (`AGENTS.md:16`), and S3 lost 12 hours to its usage limit (`archive/systems/README.md:20`); 12 blocks in 35 minutes with 5 of them correcting the previous one is the measurement that it reviews batches, not commits (report R6/H9) | approved photon from diffs and it crashed (`OWNER-LOG.md:4`); published figures without checking repo visibility (block `0220` A, its own words) |
| desk | a queue reader and a checksum checker, no clock | its own rule set records the failure of the clock form: rounds stamped ahead of the clock, three counting defects in three rounds (`DESK-RULES.md:7`, `:20`, `:26`) | the same 26 rules |

goreda's role is deliberately cut in two: **integration** (a writer, batched) and **the record** (a script that writes from receipts). The incidents above are prose incidents; the countermeasure is that goreda no longer authors the numbers it is judged by.

## D3 The path from a unit of work to the owner's Mac

| # | step | who acts | what proves it |
|---|---|---|---|
| 1 | cut and write the unit inside a snapshot at a named `gorav` sha | lab | the snapshot directory is named by sha; the unit manifest lists paths and hashes |
| 2 | compile and test the unit | lab | the test log, attached to the return; a unit that cannot compile on the lab toolchain is returned marked NOT COMPILED with the reason and does not count |
| 3 | return | lab | `returns/<id>/` in the bridge with `SHA256SUMS`, the log, and a receipt line; **the directory is the channel**, so there is no recipient field to leave empty |
| 4 | check and mirror | desk | `SHA256SUMS` verified, secret scan, mirror to the desk's tree, one decision (integrate / revise / reject), one round maximum |
| 5 | integrate and vendor as one batch | goreda | one batch commit on `gorav main` whose body lists the unit ids, and one commit on the delivery ref that copies exactly that sha |
| 6 | compile the batch | machine | a compile receipt: Linux typecheck for the targets that have no Apple framework dependency, plus one macOS build with tests compiled, no install and no launch; the receipt names the tree sha and the build id |
| 7 | run and test | owner | one `./build.sh --update --no-watch`, one diag bundle, and the batch's own list of what to look at; his line goes into the ledger |

**Seven steps. Two of them are the owner's (6 is a machine, 7 is his run).** Today's path is 8-9 with 3 through the owner (report R5). Two properties do the work: the compile in step 6 happens before step 7 for every change in the batch, so the owner's build is never the first compiler; and the owner's step is batched, so his cost per day is one run per batch, not one per commit.

`build.sh` refuses a tree whose compile receipt is missing or whose sha differs from the tree it is installing. That is a code gate in the installer that already refuses builds and already rolls back (`fed55dac`, "rollback 23 paths" at the 02:17 run).

## D4 Sixty workers without collisions, and no single point

- **Ownership by path.** A lane is a directory prefix plus its test prefix; two lanes never share a path. This is the one thing S2 says worked in its own words ("lanes by file ownership", `archive/systems/README.md:13`).
- **One queue per lane, one card per unit.** A card carries lane, owner, snapshot sha and a done-condition. The desk no longer cuts cards on a clock; queue depth decides what is cut next. The 15-minute round is deleted with the clock (`DESK-RULES.md:7` against `SYSTEM.md:16`).
- **A lease per unit.** The lane lease carries owner id and expiry, so a stalled worker cannot hold a path and two workers cannot write the same file. The lease expires; the card returns to the queue.
- **Serial only where the machine is serial.** The one true serial resource is the macOS compiler and the owner's run. Both are scheduled as a queue with a lock (`build.sh` already takes a build lock), and a batch is the unit that occupies them. Everything else runs at 60 workers without touching the same path.
- **No single point.** The desk is a duty among workers, not a seat; the architect holds no gate (A12); the return channel is a directory, not a person; the owner's step is batched so a missed evening costs one batch, not the line. What remains single is the owner's judgement, and that is not removable by design.

## D5 Each failure class in R3 mapped to the mechanism that closes it

| class (report R3) | mechanism | code or text |
|---|---|---|
| F1 Swift written where no compiler exists; the first compile is the owner's | the batch compile receipt (D3 step 6) plus `build.sh` refusing a tree without one; and the existing B1 gate (`tools/push_gate.py`, quoted from ops' account: the file is not at `main`, 404, and the delivery ref has no `tools/` at its root) wired into the landing step for the half it covers, `Sources/` and `Packages/`, with its `Tests/` skip at `:106`, `:197` and `:208` named as the uncovered half | code |
| F2 a destructive update path deletes what the delivery does not carry | retire diffed against a fetched ref; the 25-path cap (`e93dc692`); partial overlay never retires (`00405611`); rollback (`fed55dac`) | code |
| F3 verifying a model, a fixture or a stale ref instead of the real tree | a claim line carries its command and that command's output; `docs/delivery/record-lint.py` refuses a claim without them; `tools/sha-gate.py` refuses a sha that is not the tip fetched at write time | code |
| F4 records written to two branches | records on `main` only; `record-lint` fails a delivery-ref push that touches `docs/` | code |
| F5 the lab return leg | the return is a directory with checksums and a receipt, and the desk's queue is its listing; rule 25 ("a channel names its recipient") becomes structure | code |
| F6 the desk's own record is wrong: clocks, counts, totals | counts, stamps and totals computed by the script from the per-file lines (`settle_rule`, `settle_idle`, `cut_summary`), never typed by a writer | code |
| F7 status outruns evidence; a figure reaches the wrong audience | status generated from receipts, not written; the push gate refuses a diff to a public repository that contains a money or quota pattern, with visibility read live at push time | code |
| F8 launch crash after a green build | post-launch watch with automatic rollback (`c3eb43eb7`), kept as is | code |
| F9 a source file without its `delivery.tsv` row | manifest test plus `build.sh` moving unrowed sources out of the build | code |
| F10 the owner's own reports of the same defect, repeated | an owner-report ledger: a row closes only on a diag-bundle receipt that names the fix, and a repeat of the same report reopens it automatically | code, with one text sentence (below) |
| F11 capacity idles and relays lengthen | queue depth and lease age are read daily (D6); no rule is written about it | code |

**Why the compile receipt and not a rule, measured.** There is no compiler before the cloud build, and it is not an omission: a typecheck cannot run. `swiftc -typecheck Sources/gor/Controller/Input.swift` fails on the first import with `error: no such module 'AppKit'`, because the build box is Linux Swift 6.0.3 x86_64 and the file imports AppKit, CoreImage, IOKit, CoreGraphics and QuartzCore. What does exist locally is `swiftc -parse` over all of `Sources/gor` in about a second: syntax only, and it would have missed both of tonight's defects. One gate does call swiftc, `Tests/ShortcutRouting/run.py`, but it extracts only the `PlayerKeyRoute` enum block from `Input.swift` and compiles that, so it checks the table and not the call site that broke. The blocker is the absence of a macOS SDK or toolchain in the box. The ways out are a self-hosted macOS runner or a provisioned SDK, and both are the owner's decision, not a rule a worker can write. (These measurements are ops' report of its own build box; the file locations I could read, the toolchain behaviour I could not.)

Two justifications, as the template requires:

- **F3 and F4 (text in form, code in enforcement).** The artifact is prose, so the check must run on prose. It is still marked code because the mechanism is a linter at the write boundary that refuses the write, not a rule a worker has to remember. The difference is the whole finding: B28 was the same sentence as a rule and broke three times in one night (`AGENTS.md:51`).
- **F10 (the one text part).** The ledger's header states what counts as the owner's evidence: a diag bundle line naming the fix, or his own sentence about the build that contains it. That sentence cannot be computed, so it is text; everything that acts on it (closing, reopening, counting) is code.

**The FaceHold instance, because it is the cleanest proof of the whole table.** The test file `archive/gor/Tests/gorTests/FaceHoldEyeRectChecks.swift` was added in `2abaff4b58a703063e62812ce0e4beaaeb1d6850` (12-07, dia-1545) calling `FaceHold.reason` and `FaceHold.resumeAfterGood`, which existed then as `enum FaceHold` at `Wireframe.swift:1276` of that commit. The camera fold `a9331fb92c5ce2117aa7c97ed018640ddee64b2d` (12-08 04:54, "Camera: fold FaceHold, EyeRectResolver, HandInputChoice, MaskSmoother") touched seven paths and **not the test file**; the wire-side type is `enum WireFaceHold` at `Wireframe.swift:1316` by that commit, and `struct FaceHold` (`FaceHoldMachine.swift:154`) has no `reason` and no `resumeAfterGood`. The test could not compile from that day on, and nothing compiled it until the audio build `6b1b3726` on the `ci/compile-audio-env` branch went red at 23:57Z on 12-10 with ten `no member 'reason'` and two `no member 'resumeAfterGood'` errors (the build's own record, reported by ops). `21d095abf6cb148d889044808def3b35b4d59ff7` (12-11 00:10:15 +03, by `zuellue`) changed exactly six lines, `FaceHold.` to `WireFaceHold.`, and no assertion. I did not open the build log myself: it is a Codemagic build and `docs/STATE.md:1` records that the Codemagic web UI renders empty to fetch. What is proven from the repository is the part that matters for D5: a rename left a test calling a type that had moved, the landing path had no compiler, and the rule that names this exact shape (B1) is code that both was not running at landing and does not read `Tests/` at all.

## D6 The measure the system optimises, and how it is read daily

**Owner-tested changes per day.** A change counts once, when its ledger row quotes the owner's own line about the build and test that included it. The script reads it from `docs/OWNER-LOG.md` and the ledger, and prints three numbers every morning:

1. the count, per day and per week;
2. the latency from a change landing on the delivery ref to the owner run that contained it (today's record has one such measurement: 12h55m);
3. receipt coverage: claim lines that carry a command and its output, over all claim lines.

Explicitly not measured, and deleted from the daily line: rounds, cards, commits, returns, blocks, record size. A day with 90 bridge rounds and zero owner-tested changes is a red day (bridge rounds 105 to 194 in 22h31m, report R6/H1).

## D7 What is deleted from today's system

- the 15-minute desk round and the 26 desk rules (`DESK-RULES.md:7`, rule 26);
- about 90 of the roughly 100 live text rules: keep the ones with a code gate behind them, delete the rest under the clause that has never been used (`AGENTS.md:42`);
- the block record's phone-only copy: a block lands in `docs/blocks/` in the hour it is sent (14 blocks of 12-11 exist only in a transcript, report N2);
- `docs/ARCHITECT-INBOX.md` as a mailbox (263 KB, 102 entries); it becomes the block record;
- the two-branch record split;
- the bridge as a second product: `LAB-BOARD.md` (810 lines), `REACH.md` (475 lines), and the 522 return directories pruned to the ones a live batch names;
- the relay steps owner, then goreda, then desk, for returns;
- the CGorExport legacy path from the retire list, closed by a receipt rather than by another round;
- the desk's clock stamps.

## D8 Gates that need the owner's word

1. **Branch protection** on `gorav main` and on the delivery ref, with the compile receipt as the required check. Today `gorav main` "isn't protected" (read live at `github.com/goreda/gorav/branches`, report R6/H5). Ready: one setting per repository.
2. **Compile capacity and who pays for it.** One macOS compile per batch. Ready: measure in week 0 (landings per day, minutes per compile) before anything depends on it; if the free allowance does not cover the batch rate, the smallest paid option and its monthly cost, for him to decide. This is money, so it waits for him.
3. **Lab access.** The labs read only the public bridge, and private repositories 404 for them (A7, `AGENTS.md:11`). If a lab is to compile against the real module headers, it needs read access to `gorav`; otherwise it compiles against the per-unit public snapshot. Ready either way: a read-only key per lab, or the snapshot cut. His word on access.
4. **Deleting the rules.** The ~90 text rules and the 26 desk rules, one line each with the code gate that covers it. Ready as a list.
5. **The retire list paths** for the CGorExport cleanup: his words are the authority, and the list is short enough to read in one line.

## D9 Migration from today, without stopping deliveries

- **Week 0, additive only.** Land the compile receipt gate and `record-lint` on `main` and run both in shadow mode against the last 35 delivery commits of the record, reporting what each would have refused. This is the proof that the gate closes F1 and it costs nothing: no path changes, no rule changes.
- **Week 1.** New returns use the return directory; the desk reads the directory instead of the message relay. Batches begin at one per day, with the owner's `--update` line unchanged.
- **Week 2.** `build.sh` refuses a tree without a green compile receipt. The owner's paste stops being the trigger for integration; integration happens when a batch is ready.
- **Week 3.** Delete the desk clock, the 26 desk rules and the text rules the gates cover; prune the board. Delete only what the new path has already made unused for a week.
- **Every step is reversible by itself**: until a step's replacement has run for a week, the old path still works, so a failed step costs a revert and not a stop. The owner's line, the delivery branch shape and the installed-tree rules never change.

## D10 The strongest objection to this design, and the answer

**The objection.** This design is written by the party whose failure mode it claims to fix, and it answers a system that drowned in record with two more mechanisms: a compile gate with its own queue, and a receipt ledger with its own format. The author of that ledger produced a 263 KB inbox, 26 desk rules in one night and 17 record-only commits in two hours; nothing in the design explains why the next record will be shorter than the last. Worse, the design's central claim, that the first compiler can move off the owner's Mac, is unproven: the free allowance may not cover one macOS compile per batch, and the Linux typecheck may cover too little to catch the class that actually broke the build, since `FaceHoldEyeRectChecks` imports XCTest and uses CoreGraphics rectangles, neither of which exists on a Linux toolchain. If both hold, the design adds a step, adds a queue and keeps the owner as the first compiler: the worst of both.

**The answer, in four parts, each falsifiable in week 0 or week 1.**

1. **The gate is not new machinery, and the objection is right about the half it does not cover.** B1 exists as code and fails twice over: it is not invoked where landings happen, and it skips `Tests/` at `push_gate.py:106`, `:197`, `:208`, which is exactly where tonight's failure was. The design does not claim the existing rule would have caught it; it invokes the existing rule for `Sources/` and `Packages/`, and it closes the `Tests/` half with the compile receipt, which is the only mechanism that reads a test target at all. A rule is not the missing piece, and the design will not say "gates need strengthening", because that sentence lets the next reader believe a rule would have caught it. The gap, measured: there is no compiler before the cloud build. A typecheck of a single app file dies on its first import (`error: no such module 'AppKit'`) because the box is Linux; `swiftc -parse` runs over all of `Sources/gor` in about a second and is syntax only, which would have missed both of tonight's defects; and the one gate that calls swiftc compiles an extracted enum block, not the call site that broke. Two Swift defects reached the delivery ref tonight because the first compiler is a seven-minute cloud build after the push, and no rule closes that gap. Only a compiler that runs earlier does, and there are two routes to one: a self-hosted macOS runner, or a provisioned macOS SDK. Both are the owner's decision. Week 0 therefore measures the batch rate against those two routes, and nothing here assumes a rule can stand in for a compiler.

A rule that is code but scoped away from the failure is the sharpest form of the text-rule finding, and it is why the receipt, not the rule, carries F1. One limit stated where it belongs: B1's content and its line numbers are ops' account of the file, not a file I read, because `tools/push_gate.py` is absent at `main` and the delivery ref has no `tools/` directory.
2. **The record shrinks by construction, and by a count.** It deletes 26 desk rules, ~90 text rules, a 263 KB inbox and an 810-line board, and what remains is written by scripts from receipts. D6 prints receipt coverage daily; if the record does not fall in week 1, the deletion steps in week 3 do not proceed and the design's own measure has failed.
3. **The compile capacity is measured before it is depended on.** Week 0's shadow run produces landings per day and minutes per compile against the actual allowance. If the allowance does not cover it, the fallback is one compile per day for the day's batch on the account that already exists: every change in that batch still stops being the owner's first compile, and the cost is latency inside a batch, which no owner step waits on.
4. **The guard on goreda is the part that is code.** No destructive push without a fetched-ref diff; the 25-path cap stays; the record is written by a script. goreda's two worst incidents were both writes against a model of the tree, and both shapes are now refused by code that already exists and has held (the cap and the rollback are in the R4 list of gates that held).

**What I accept as still weak.** If the owner wants a build per change rather than per batch, the path returns to eight steps and the speed claim falls back to the compile gate alone. And the owner's judgement cannot be replaced by any of this: the design shortens what he waits for, not what he decides.
