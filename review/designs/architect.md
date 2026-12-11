SYSTEM DESIGN - architect (Dia)

Sealed. Written 2026-12-11 13:10-13:20 +03 without reading SYSTEM-DESIGN-goreda.md or any lab design. Read set: goreda/bridge review/PHASE-2.md and goreda/instinct docs/review/EVIDENCE-REPORT.md including "correction 03:15", both read on main at 13:10 through the GitHub page. Shas were not captured, so goreda stamps the main sha at commit time. Every claim cites the evidence report (ER) by its section.

D1 The problem

The system has at least three instincts of capacity, and all of it is wired into one serial lane: one writer, one desk, one owner run (ER H8). That lane ends at an owner build which almost never happens. The record grows on every round and the product does not reach the Mac. This design rests on three facts: (1) S4 has 6 owner-evidence rows in 4.5 days, against 61 in the 9 days of S3 (ER R2). (2) Lab products sit on gorav main, and none of them is in the owner's build. Every REACH row reads "in owner build? no" (ER H2). WORKLIST has 0 owner-tested rows (ER N5). (3) Code gates held and text rules recurred: F1, F2, F3 and F6 all recurred after a text fix (ER R3, H6). The fix is not more rules. Each step must be proved by a machine, work must move to where a compiler exists, and the owner must be taken out of every relay.

D2 Roles

• Owner: tests on his Mac and gives gate words. He relays nothing. Daily cost: one command and one diag bundle. Evidence: in S3 the owner did manual work every round, and that ended S3 (ER R1). Today he relays blocks (SYSTEM.md step 3) and lab returns (RETURN-PATH).
• Architect (Dia): sets direction and priorities (the WORKLIST order), reads the daily measure (D6), and audits weekly. It writes at most one block per owner test cycle, and that block carries its own live-ref read. The architect is not on the path of any change, so nothing waits for it.

◦ Best: whole-record pattern finding (H1-H10: 8 confirmed, 2 partly).
◦ Worst, all in this record: 12 blocks in 35 minutes, 5 of which corrected another (ER H9); reasoning on refs that moved while the block was being drafted (N8); a budget figure in a public repo, because visibility was not checked (H3, 0220); accepting two objections without checking them (correction 3); a design promised for "tonight" and not delivered. A usage limit stopped S3 for 12 hours (H4). Each of these is a reason to keep the architect off the line.

• goreda: integrator and the only writer on instinct. It runs the merge script, and its workers own file lanes.

◦ Best: code that closed failure classes (fed55dac, 00405611, e93dc692, the photon gate), diagnosis from logs, the S3b takeover (ER R7).
◦ Worst: unattended destructive paths (bb476c36, the 1,803-file retire), record churn (17 of 35 commits with no code), and a false "absent". So goreda's power runs through scripts with caps, not through judgment at push time.

• in2: owns gorav's platform-free Swift modules and their tests, compiled and tested on its Linux Swift 6.0.3. It is the only seat that has a compiler at writing time, which answers F1 for that code.
• 1ns: review, test ports, fixtures and audits (ER H10, SEATS:30-40). Its output is tests that land in the same lane as the code they test.
• Workers (goreda's and the labs'): one lane each, defined by file ownership. Lanes are what worked in S2 (ER R1, H10).

D3 Path from a unit of work to the owner's Mac

1 A WORKLIST row has a lane and a lease. Proof: the row (generated file, D4).
2 The lane owner writes the code and its test on a lane branch. Proof: a compiler receipt for that exact sha. Platform-free code uses the Linux
swift build && swift test
 log. App code uses a compile on the free CI already in use (Codemagic).
3 The integrator script merges into delivery. It refuses without a green receipt on the merge sha itself, and it refuses any path outside the lane. Proof: the merge commit names the receipt.
4 A daily release: one delivery tag that carries every merged row. Proof: the tag and the generated manifest.
5 The owner runs
./build.sh --update
 and the diag bundle comes back. Proof: the bundle prints the installed tree sha, the manifest hash and
[gorav]
 lines. A script flips every row in the tag to "owner-tested", or to "failed" with the line that failed. Five steps, one of them through the owner. Lab work takes the same five steps if labs get a write path (D8 gate 2). Without it, step 2 gains one owner relay, for six steps, which is still three fewer through the owner than the eight or nine today (ER R5).

D4 Sixty or more workers in parallel, with no single stop

• Ownership:
lanes.tsv
 maps path prefixes to lanes. The push and merge gate refuses a commit that touches a path outside its own lane. Shared files (Package.swift, build.sh) get one owner lane each and change only through that lane's rows.
• Queue and lease: WORKLIST rows carry lane, holder and lease expiry. A script returns expired leases to the queue. Nobody assigns by hand.
• Parallelism lives where the compiler lives. Design work toward platform-free gorav modules, because those compile and test on Linux with no queue. App-side Swift is the scarce path and gets the fewest, largest rows.
• No single point:

◦ The integrator is a script any goreda worker can run, so the gate is the script and not the seat.
◦ The desk's 15-minute clock goes (ER H7). Merges are event-driven: a return or a green receipt triggers one.
◦ The architect is off the path.
◦ The owner stays the one point that cannot be removed, so he is batched (one build carries everything) and never relays.

D5 Each failure class mapped to the mechanism that closes it

• F1 (no compiler): the step-3 merge refuses without a compile receipt for the merge sha. Extend the push_gate B1 member check into Tests/, which it skips today (correction 7). CODE.
• F2 (destructive update): keep the rollback, the 25-path cap and the retire authority. The merge gate refuses any commit that deletes more than 25 paths without an owner token. CODE.
• F3 (verifying a model): gates read the installed tree. The bundle carries the tree sha (closes N1). The test gate counts the delivered set (5143f93). CODE.
• F4 (two record branches): the merge gate refuses docs/*.md records on delivery, except files the build installs. CODE.
• F5 (return leg): lab write path through PRs to lane branches (D8 gate 2), which makes it CODE. Until the owner gives that word it is TEXT, a single owner relay of one file. Justified because no code path exists without the gate. It must be proved once before it is relied on.
• F6 (desk record errors): every count and every total is printed by a script. No typed numbers. CODE.
• F7 (status outruns evidence; wrong audience): status is computed from receipts and bundles and cannot be typed. A scrub script refuses bridge pushes that carry account, budget, usage or quota figures. CODE.
• F8, F9: already code. Keep.
• F10 (repeated owner reports): an owner report becomes a row flagged owner-reported, at the top of the queue, and it closes only on owner-tested. CODE (the computed status). The priority itself is TEXT, because ordering is the architect's judgment and the measure exposes it daily.
• F11 (idle capacity): idle lanes are printed in the daily line. TEXT, because it is a measurement for the architect to act on, not a gate.

D6 The measure

Owner-tested changes per day, computed from diag bundles. Read daily as one generated line at the top of STATE: owner build sha and date; owner-tested today; merged but not owner-tested; age of the oldest unshipped merged row; idle lanes. Nobody types it.

D7 What is deleted

• The desk's 15-minute round.
• The DESK-RULES that become scripts; any desk rule not made code within a week is dropped (ER N3).
• ARCHITECT-INBOX as a growing file. Blocks go one file each to docs/blocks, closing N2.
• OWNER-LOG rows for changes the app cannot show ("no change to what the app does"). Those belong to git log.
• Hand-kept REACH, LAB-BOARD and STATE text, replaced by generated files.
• packets/ and returns/ as the lab channel, once PRs exist. The bridge shrinks to the briefs (ER N6).
• The architect's per-round blocks.

D8 Gates that need the owner's word

1 Protect main on instinct and gorav: no force push, required check. Ready solution: the settings page. GitHub may limit this on private repos without a paid plan. If so, there is no money at all: the merge gate in D4 plus a nightly ref audit that compares the file count against yesterday and stops the line on a drop.
2 Lab write path: add the in2 and 1ns accounts to gorav with write access, limited to lane branches by the merge gate. This exposes private code to the labs, which is the owner's call. The alternative is to keep the owner relay of one file.
3 Owner token for deletions over 25 paths, on the repo or on the Mac.
4 No new paid service. CI stays at the free tier already in use plus in2's Linux compiler.

D9 Migration without stopping deliveries

One step at a time. Each step is one block, each can be reversed, and each is measured on D6 for 3 days before the next. (1) Generated STATE line and bundle tree sha: read-only, no delivery risk. (2) Records only on main, enforced by code. (3) Compile receipt required at merge. (4) lanes.tsv and leases. (5) The lab PR path, after gate 2. (6) Desk event-driven. (7) Deletions from D7. Nothing starts before the owner's word that the running system may be touched.

D10 The strongest objection, and the answer

Objection: the bottleneck is one human testing on one Mac, so 60 workers cannot make it faster, and this design only moves the queue. Answer: it does not speed up the owner, it changes what reaches him. Today the owner is the first compiler: five build breaks on 12-07 (ER F1), and an owner run gated red by a design flaw (N4). In this design every change reaching the owner has compiled and passed tests on its own sha. One build carries every merged row, and one bundle settles all of them. The owner's test checks behaviour, not compile errors. If after 3 days on D6 the daily owner-tested count has not risen above the S4 rate (6 in 4.5 days), this design has failed and should lose the scoring.
