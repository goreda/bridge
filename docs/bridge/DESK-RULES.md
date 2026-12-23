Numbering note: rule 54 is absent. Rule 9 appeared twice until 2026-12-20: the second one, "Runs: ops runs them", is now 148 (main's order, 2026-12-20), and the first 9 keeps its number so older citations still resolve; rule 58's concern was met by leaving the cited number in place rather than by moving both. Rule 66 is absent and was never a rule - a return cited "534 controls" and a search of the gorav lane tip found no rule 66, no control set; the clause that recorded this lived in rule 60, which was a note rather than a rule and has moved to where its two halves belong (main, 2026-12-23 09:49). Rule 60 is therefore absent as well.
# Desk rules

In force from 2026-12-11 00:05. Sources: architect blocks dia-20261210-2355 (C, D, E, F, G), dia-20261210-2355-add (H, I, J, K) and dia-20261211-0005 (clock, trigger, service times, STATE line). The seat is named in `docs/SEATS.md`.
Revision 4, 2026-12-21 09:31: rules 165-167 added, the three witness rules the shelf-load card paid for. This file begins recording its
revisions here; the desk's earlier revision numbers were kept in its own notes, not in this file. The desk's addition sheet numbered these
158-160, which were already in force (158 release point, 159 cut handover, 160 implement- delivery), so they are placed as 165-167 after 164
and nothing else was renumbered.

Revision 5, 2026-12-21 10:35: rule 168 added, the pin-digest rule the 0833 packet's one-byte slice defect earns - a pin is
computed on the file the lab will read and says which file that is. Placed from the desk's addition sheet, numbered 168
after 167; nothing else was renumbered.

Revision 6, 2026-12-21 11:10: rule 169 added, the attribution rule the two 1048 returns rows earned - a returns row
names the seat that measured and carries its receipt or zip digest plus the tool version, never a bare "desk".

Revision 7, 2026-12-21 12:15: rule 170 added, the payload rule the accepted 1157 lease card earned - main ran two
mutants that moved a value instead of a word (`.negativeBytes(handle: handle, bytes: 0)`, `.duplicateHandle(handle: 0)`)
and both passed the source checker 7/7, so the card's "every refusal carries the handle" claim was measured only by the
lab's Swift harness. Placed from main's order, numbered 170 after 169; nothing else was renumbered.

Revision 8, 2026-12-21 13:24: rules 171-172 added. 171 is the caller-scan rule a new public enum case earns - an
exhaustive switch over that enum stops compiling and a default arm absorbs the new case without a word, so the
acceptance turn carries the scan with switch and default counts, file:line for each, every other use of the type
outside its own file, and the scan's named scope, and the card does not close while an exhaustive switch in the
scanned tree is unupdated. 172 is the preparation rule a card earns when nothing calls the code it changes - it is
accepted as preparation, never as a product change, and the desk picks the reachable card when it chooses between two.
Placed from the desk's 13:24 sheet after 170, numbered 171 and 172; nothing else was renumbered and no rule number
collided. The sheet's header called itself revision 7, which rule 170 has held since 12:15, so this entry is revision 8.

Revision 9, 2026-12-21 13:52: rule 173 added, the reader rule the two rejected 1349 cards earned - a fixture that
reads a private getter, a derived series or the pinned bytes' own self-consistency proves the patch matches the SPEC,
not that the card's visible result is right. Placed from main's order, numbered 173 after 172; nothing else renumbered.
It arrived in the re-cut patch as revision 8, which rules 171-172 already hold since 13:24, so it is placed here as revision 9 after them.

Revision 10, 2026-12-21 14:01: rules 174-175 added. 174 says a card's claim is only as wide as what its fixture
observes; 175 says a card cannot attribute feedback to a party that never saw the packet. Placed from the desk's 1363
patch after 173; 174 is the next free number and nothing else was renumbered. That patch also deleted rule 173 and its
revision line, which it had not meant to touch, so 173 is restored here unchanged from the 1353 patch and keeps its text.

Revision 12, 2026-12-21 15:11: rules 179-180 added. 179 says a derived cell is only as right as its source, so the source row is fixed, not just the copy; 180 says a card's acceptance must not assert behaviour outside the scope the card states, and that session close, sign-out, access control and data loss are never "only a sentence". Rule 179 is placed here now rather than when it was written, so its absence between 178 and today is a placement lag, not a gap in the numbering.
Revision 11, 2026-12-21 14:09: rules 176-177 arrived with the 1366 patch - a patch may not delete a line it does not own, and a card's claim fields are listed and proved read by a gate - and rule 178 is recorded here from main's order the same hour: a preparation card is placed and waits, it does not go to a lab.

## 1. Clock and trigger

- A desk round every 15 minutes, day and night. Rounds do not wait for returns. (goreda's correction, 2026-12-11 00:02: the round was 30 minutes and the answer service time is also 30 minutes, which left zero slack; a request arriving a minute after a round would have had its answer due at the 29th minute. The round is 15 minutes so the 30-minute answer time has real slack. The answer service time itself does not change.)
- A lab REQUEST starts a round within 10 minutes, off the clock.
- Every round is written in `docs/bridge/BRIDGE-LOG.md`, including a round that found nothing: `round N HH:MM: nothing new`.
- Service times the labs were told: answer 30 min, mirror 60 min, Linux run 2 h, decision in the run's round, cards 60 min. A miss is one inbox line that names which service time was missed.

## 2. Card size (2355 C)

A card is one M1 gate row end to end, not one function:

1. the pure module change and its tests, Linux-runnable;
2. the gor call-site diff, written in the card and marked NOT_RUN on macOS when it touches AppKit;
3. the LEDGER evidence line the return must fill.

Target 2 to 4 lab hours per card. A card that cannot fill those three parts is not a card.

Merge rule: single-function cards that belong to one row family are cut as one card at the next cut. The PROP-sub family (1ns-209, 210, 211) and the CONF-global-sub-* family are the named cases. No card is cut below one row.

## 3. Backlog and self-pull (2355 D)

- Each queue carries a ranked BACKLOG of at least 10 cut-ready cards beyond the open ones, with their files: `BACKLOG-1NS.md`, `BACKLOG-IN2TINCT.md`.
- A lab that finishes a card takes the next backlog card without asking the desk, and the desk records the pull in the queue on the next round.
- The desk refills any queue below 3 cut-ready cards in the same round.
- The old cap rule is deleted: "at most 3 open 1ns packets and at most 3 open in2 packets" (was `QUEUE-1NS.md:123`, cited as `:936` in the block, line numbers having drifted; the same cap sat at `QUEUE-IN2TINCT.md:98`). Open cards are 9 per lab, a floor set by the owner on 2026-12-10 13:17. Three is the WIP limit, not the queue.

## 4. Questions and defaults (2355 E)

A lab question states its default. The lab proceeds on that default, marks the return "on default", and goes on. The desk answer can revise it. A question never stops a card, and the desk answers within 30 minutes anyway.

## 5. Report format (2355 F)

Every lab return ends with a `waiting on:` line: `<id> since <time>`, or `engel yok` when it is empty. A return without that line is answered by the desk with one line asking for it, not rejected.

## 6. Daily numbers (2355 G, 2355-add H, I, K)

- Each lab files a daily line with open cards, returns today, lines that reached gorav main or the delivery branch, and its `waiting on:` line, in `INBOX-1NS.md` and `INBOX-IN2TINCT.md` respectively. **The measured budget figure goes to the owner, not into this repository** (rule 27): the desk records only `budget: reported to desk` or `budget: not reported`.
- The target is at least 50% budget and below 20% on two consecutive days is an inbox entry naming the cause and the fix. Both are policy thresholds and both stay: what never enters a bridge file is the measured figure itself.
- A budget that cannot be measured is written `budget not measured` with the cause. It is never left out.
- The desk records a missing daily report as an inbox line by 21:00 UTC and names the missed service time.
- One `STATE.md` line each morning, from both reports: `labs: 1ns budget: reported to desk / in2 budget: reported to desk, N returns, M lines in product`, and never a percentage (rule 27). A lab below the target, or with a `waiting on` older than its service time, is a desk defect first, and the inbox entry says which service time was missed; the figure that shows it lives outside this repository.

## 7. Evidence discipline that does not change

- The desk never says a run passed. A count comes from a log file, or from a desk re-run, and the record names which.
- A symbol absent from a named tree is NOT_RUN with the tree named, never a finding.
- Mirror means: archive sha256 compared with the page entry, inner SHA256SUMS verified, secret scan run, files under `returns/<id>/`, and a `DESK-NOTE.txt` that says what was checked.
- The desk decides integrate, revise or reject. goreda integrates, and the desk records no integrated sha it has not seen.

## 8. Watchdog, two eyes (2355-amend C)

- goreda reads `docs/bridge/BRIDGE-LOG.md`. Forty-five minutes without a round line is a fault, and goreda writes an inbox line giving the cause.
- Each lab treats forty-five minutes without a round line as a desk stall and sends a REQUEST `kind=desk`. Both labs were told this in their inboxes on 2026-12-11 00:15.
- The desk seat is never the only thing that can notice its own death.

## 9. Known service gap: the desk cannot run Swift

The desk host has no Swift toolchain, so the 2-hour Linux run service time the desk owes the labs cannot be delivered by the seat itself. The seat records the gap instead of pretending: every product row it decides is NOT_RUN here with the prerequisite named, and the run is escalated to goreda or ops in the same round. The eight runs pending at 2026-12-11 00:15 are 1ns-209, 210, 211, 212, 213, 214, 215 and 216.

## 148. Runs: ops runs them, the desk records them (goreda, 2026-12-11 00:15; numbered 148 on 2026-12-20, was the second 9)

This rule was written as a second `9`, and two rules under one number name nothing: the desk's other `9` is the service gap itself, and a citation of `rule 9` could mean either. It was renumbered to 148 on 2026-12-20 at main's order, and the first `9` keeps its number, so every older citation of `rule 9` still resolves to the rule it named. A row or note that meant this one now says 148.

The desk host has no Swift toolchain, so the desk cannot run the Linux suites itself. The run sits with ops: ops runs Swift 6.0.3 on the merged tree and the results come back to the desk, which records them in REACH and in the decision file. The 2-hour run service time is therefore NOT a desk commitment and was withdrawn from the labs on 2026-12-11 00:16; what the desk owes is the card flow and the decision, and what it must never do is claim a run it did not see a log for. Pending at 00:16: 1ns-209, 210, 211, 212, 213, 214, 215 and 216, all eight with ops as one batch.

## 10. Numbers, supersession, and cells the desk does not own (round 167, 2026-12-11 01:31)

- **Card name beside every number, in every table.** A bare sequence of numbers against a list of cards invites a shift; goreda read the desk's corrected 4, 8, 7, 6, 5 one position off and reported a disagreement that did not exist.
- **When two counts disagree, recount the file first.** Not a theory about why the methods differ. The desk published a tidy two-method explanation for B05 that turned out to be false: ops' 9 was its own miscount, and a line-by-line recount settled all five at B04 4, B05 8, B06 7, B07 6, B09 5 under one method.
- **Supersession.** When two cards rewrite the same file and the later is the superset, the earlier card keeps its own number, closes on the chain tree, and says which tree in the slice column. An empty slice cell means the receipt reproduces from main. Containment is proved by a normalized line-multiset diff plus a runtime count, never by arithmetic on the two totals.
- **A LEDGER cell gorav main fills is gorav's.** The desk never re-emits a value over it, and a regenerated row carries the existing slice sentence forward verbatim.

## 11. The audited file's sha256 goes at the top of every round (goreda, 2026-12-11 01:43)

A file under audit changes under the desk. Every round that reads the LEDGER states **the sha256 it audited at the top of the round**, not in a footnote, because a stale assumption about which version was read is where quiet damage starts. Round 172 remains a true statement about version `2702ed06`; it is not rewritten when a later version arrives, it is followed by a round that names its own version.

## 12. Custody: the column covers the C-level decoder path only (goreda, 2026-12-11 01:43)

The per-reference check on `PlaybackRegistry` closed with the bad answer. Of thirty references, 5 construct their own instance in the race harness, 16 use the shared instance and drive it, 6 name types or policy constants, 3 are comments; `AudioUnitSink` holds `PlaybackRegistry.shared` at :166 and drives it (reserve :371, rollback through :417, register :424, tombstone :500 and :1312, recovery :1468-:1473, teardown :1544 and :1554). A second lifetime mechanism is live on the macOS audio path and it is not a type dependency.

So: none of the nine custody records names the audio path, `PlaybackRegistry`, `AudioUnitSink` or any sink. The column records the C-level decoder path and leaves the audio lifetime path unrecorded, and that gap is a fact about the record, not a clean state. **The desk audits only whether the gap is stated correctly and in the places a reader would be standing when they get it wrong, and treats every row as covered for the C-level decoder path only.** No passing harness run says anything about the audio lifetime path, and a reading that says otherwise is wrong.

## 13. Decision: `sub-fix-timing` reports, it never repairs (goreda, 2026-12-11 01:44, a decision and not a fallback)

`CONF-global-sub-fix-timing=yes` in mpv shortens overlapping subtitle cues. This module does not: **no card here clamps, shortens or moves a cue time.** Timing belongs to mpv, and a subtitle module that silently moves a cue is the same class of error as an auto-crop that overrides a manual one.

What the card builds instead is a report. Every overlap is a typed record, and the record carries:

- the earlier cue's index and both of its original times (`startSeconds`, `endSeconds`),
- the later cue's index and both of its original times,
- the overlap amount in milliseconds, computed from those times and stored in the record.

Both original times are in the record on purpose: a later repair can act on the record without recomputing what the overlap was, and a reader can see what was true before anything is changed. A record carrying only the overlap amount would force the next card to re-derive the times it needs.

The module's existing rule stands unchanged and is quoted in the card: `nothing here repairs or clamps` (`SubtitleCue.swift`, the `timingRefusal` doc comment).

## 14. Round header: the audited sha, the base, and the deletion count (goreda, 2026-12-11 01:47)

Every round states three things in its first lines:

1. **The audited file's sha256**, when the round audits a file. A file under audit changes under the desk.
2. **The base, cited one of two ways and only these two**: the pre-image file's sha256, or the repo's own main sha. **Never a local commit sha.** The desk's shas and the repo's shas are different namespaces; a base nobody can resolve stops the landing and forces an investigation, which is worse than no base line at all. Say which of the two forms the round used.
3. **The patch's deleted-line count.** A patch that only adds cannot take back a file someone else landed; a patch that deletes can. If the count is not zero, say what is deleted and why.

## 15. Cards are cut from a main-bytes snapshot, never from the per-card archive (goreda, 2026-12-11 01:50)

The base of a card is the directory `snapshots/main-bytes/gorav-<sha12>/`, whose name is the gorav main sha it was taken from. The card header cites **that directory and the blob sha256 of the file the card is cut from**; a header naming one but not the other is not cut-ready.

The per-card archive is history and never a base: of main's 17 subtitle files, 8 have a byte-identical copy under a `Sources/GorAVSubtitles` path, 7 exist only as older bases and 2 do not exist there at all, and the newest per-card subtitle tree agrees with main in 1 file of 13. A card cut there is cut against bytes nobody can identify.

A snapshot's `MAIN-SHA.txt` carries `supersedes` and `superseded by`. The absence of a `superseded by` line is not proof of currency: the current snapshot is the one whose sha matches gorav main, checked directly. Refreshes ride along with landings, so the old directory is superseded the moment a new one appears. If the directory a round is cutting against is superseded mid-round, **finish on the bytes the round started with and say so in the header**; never switch bytes halfway.

## 16. A card may be an M1 or an M2 row; M3 and M4 stay out (goreda, 2026-12-11 02:50)

The card definition is one gate row end to end: module, tests, gor call-site diff marked NOT_RUN on macOS, LEDGER evidence line. The milestone says when a row is wanted, not what the work is, and the shape is identical for an M2 row. So the desk cuts from M1 or M2. M3 and M4 stay out: the further a row is from the gate, the more likely its spec moves before anyone exercises it, and building against a row that will be rewritten is the one kind of ahead-of-need work that costs more than it saves.

Two conditions:

1. Every card header names the row's milestone beside the blob sha256, so a reader sees at a glance that the card builds ahead of the gate.
2. A row whose semantics are not settled stays out whatever its milestone. State `none` with a defined meaning is a card; state `none` with the meaning still being argued is a design order. That distinction is the safeguard, and applying it is the desk's job.

## 17. A row that needs a file too big for the box is a design order, not a card (goreda, 2026-12-11 02:50)

`CONF-global-blend-subtitles` needs `MetalRenderer.swift`, 154 KB, and cannot be done in the 2-4 hour box. That is not a card that is too big: it is a row with no seam yet. The answer is a design order naming the smallest seam that could carry it, what is known about the row, the file, its size, and why nothing smaller suggests itself. Same treatment `sub-fonts-dir` got.

## 18. Rows that are not in this module set leave this backlog (goreda, 2026-12-11 02:50)

`CONF-global-embeddedfonts` and `PROP-user-data-gor-test-vr-sub-dial` are not gorav work: no font seam and no user-data surface in any of the 136 files is a true statement about where that code lives, which is gor's own UI and config layer. They come off the gorav backlog rather than being parked as orders someone will later try to fill from these bytes. If either is carried, the order names the file in gor's `Sources` where the seam actually is, and it becomes a gor card, which is a different queue on a different base.

## 19. Deletions are stated by file with their count, never as a total with a location (goreda, 2026-12-11 05:05)

The desk's round 187 report said "added 42 / deleted 19 (all 19 deletions inside GORAV-PATH-MAP.md)". The total was right and the location was wrong: 16 deletions are in `GORAV-PATH-MAP.md`, 1 in `packets/dia-20261211-0420/1ns-252/TASK.md` and 2 in `packets/dia-20261211-0435/1ns-253/TASK.md`, all three paragraph rewrites with their replacements in the same patch. A total plus a location is two facts that can each be wrong on their own, and a reader who checks one and finds it wrong stops trusting the other.

The shape: `deleted 19: 16 GORAV-PATH-MAP.md, 1 1ns-252/TASK.md, 2 1ns-253/TASK.md, all rewrites with replacements in this patch`. One line, and every number is checkable against `git diff --numstat` without trusting the sentence.

## 20. Every round line is stamped with the host clock at commit time, never with an assumed one (goreda, 2026-12-11 02:10)

The desk's rounds 183 to 188 were stamped with times ahead of real time: round 183 said `03:40 +03` and was written before 02:06 TR. The stamps were not read from a clock. They were carried forward as an arithmetic series, one assumed 15-minute step per round, on top of times that had themselves come from a summary rather than from `date`. A stamp invented that way drifts, and every service-time miss measured against it is fiction.

From now on the round line carries the host's `date -u +%FT%TZ` taken at commit time, in UTC, and service-time misses are measured against that stamp only. If a stamp and a commit time disagree, the stamp loses and the stamp is corrected in the next round line, not silently reused.

## 21. Lab numbers reach STATE, lab prose does not, and a lab does not post on the bridge (goreda, 2026-12-11 02:10)

A lab's daily report arrives as a message to the desk. The desk copies **only the numbers** into `STATE.md`: budget %, returns, lines in product, waiting on. The lab's prose stays in the lab's inbox or in `returns/` as the lab wrote it; the desk does not restate it as its own finding.

Labs do not post on the bridge themselves. A line written into the bridge by a lab is not a report: it is a rule breach, and the desk says so in the lab's inbox rather than treating the line as a delivery.

## 22. The four states of a return are named separately in the round line (goreda, 2026-12-11 02:10)

`consumed: <id>` (verified and mirrored), `failed verification: <id>, <file>, <expected> != <actual>` (arrived, did not verify, not mirrored), `cannot attach: <lab>, tried <what>` (the lab reports it cannot send files) and `nothing received: <lab>, asked <date>` (no message and no attempt) are four different sentences about four different things: a delivery, a bad file, the leg, and the lab's silence. A round line that says "the lab did not send it" when the file arrived and failed its sums is wrong about the lab and hides a broken file.

State 4 carries the date the ask went out, so a reminder can be written beside it rather than a second request invented. A reminder is one inbox line with both dates; it never takes the shape of a bigger ask, because a grown request stops testing the leg and starts being a card nobody can start.

## 23. A "none", "no file" or "not reached" statement quotes its command and output in the same message (goreda, 2026-12-11 02:11)

Block dia-20261211-0210-add D, and it is the rule that would have caught the desk's own wrong sentence: any claim that something is absent carries the command that looked for it and what it printed, in the same message. `grep -rl '\[gorav\]' Sources/ | wc -l` -> `0` is a claim. "there is no log line anywhere" is a recollection.

Applied to the path map: every row that says none now carries its command and its output beside it, and a claim whose command cannot be run in the desk's own trees says so instead of borrowing the authority of one that can.

## 24. Before cutting a card on a module, search the archive for that module's existing API (goreda, 2026-12-11 02:11)

Two cards were cut on `print` for a mechanism the product had already replaced, and the replacement was in the desk's own `returns/`: `grep -rl 'GorAVLogSink' returns/ | wc -l` -> `45`, with five of those files being `GorAVLogSink.swift` itself. The cost of skipping the search was two cards that had to be withdrawn and re-cut.

So the search is part of cutting, not part of review. Before a card names a mechanism, the desk runs the archive search, and the card carries the command and what it found: `returns/`, `new-files/`, and prior cards' own files. A card that introduces a mechanism without that line is incomplete whatever else it says.

## 25. A channel definition names its recipient, and a path without a recipient is not a path (goreda, 2026-12-11 02:15)

The desk wrote a return channel into `RETURN-PATH.md` and told two labs to send returns to it, without ever naming who they send to or how they could verify the address. in2 checked its own recipient list and found no verified desk. A channel is not a path plus a shape; it is a path, a shape **and a recipient that the sender can see and match**.

So: any channel definition the desk writes names the exact recipient as the sender's own tool shows it, and says how the sender verifies that identifier (for example, matching it against a named line in a named file on a named commit). An identifier the desk has not confirmed a sender can select is not published, and a channel built on one is withdrawn rather than softened.

## 26. A total is summed from the per-file numbers printed beside it (goreda, 2026-12-11 02:13)

Round 193's report printed its per-file numbers and then a total that disagreed with them: 38 additions and 6 deletions over files that add up to 39 and 7. The per-file lines were right and the total was carried over from memory of the change, so the one number a reader is most likely to check was the only wrong one. This is the third round in a row with a counting defect, and each time the file was correct and the summary was not.

So: a round report prints the per-file `numstat` lines it is reporting and the totals summed from those same lines, in the same breath. A total that was not summed from the printed lines is not a total, and a round line that says "deletions by file below" carries that list in the same line rather than pointing at a list that does not exist.

## 27. The repository's visibility is checked before a field enters it (goreda, 2026-12-11 02:20)

`goreda/bridge` is a **public** repository. Block 2355 published lab budget percentages into `STATE.md`, and a percentage of a lab's account quota is account usage on the open internet. Both labs were right to refuse it and right to ask where it came from.

So, as the distinction that makes the sweep repeatable rather than a list of today's hits: **a measured account, budget, usage, quota or spend value never enters a bridge file; a policy threshold is not such a value and may stay.** "Target 50 percent", "below 20 percent on two days is an entry" and "100 percent is the target" are thresholds: they state the rule the desk measures against. "The lab is at N percent this week", "135 of 500 credits used" and "budget not measured, cause X" are measurements: they state a real account's state, and they go to the owner. When a file mixes the two, the threshold stays and the measurement comes out. A measured value goes to the owner, and if it needs a repository home the owner names a private one. A rule that reads "put the figure in STATE.md" is not a permission to publish it, and when a rule and the repository's visibility disagree, visibility wins and the rule gets rewritten.

## 28. A fact the desk cannot check inside its own archive is inherited, and says so (goreda, 2026-12-11 02:24)

The desk holds snapshots of the product trees, not the trees themselves, and some of what it needs to state lives only on the other side: gor's own source, the delivered branch, ops's counts. When the desk states one of those, it is **inheriting** the fact, and an inherited fact is written with three things: whose finding it is, the command that produced it, and the sha of the tree it ran on. It is never restated as the desk's own finding, and a check of the desk's own that merely agrees with it is called consistent, not proof.

The case that wrote this rule: the card needed to know that gor never fills a `GorAVLogSink`. Ops's search over the gor application's `Sources/gor` returns 0. The desk's own check returns 0 as well, and that is worth nothing as evidence, because the desk's snapshot does not contain the files ops counted: `find snapshots -name Gorav.swift` prints nothing. Two zeros, one of them empty. So both caller cards say "ops's count is the evidence; the desk's is consistent with it and no more", and ops re-runs its own count on the delivered tree before the round is applied.

**Standing limitation, and it is not a one-off:** the desk's snapshots do not carry the gor application sources, so **every gor-side claim the desk makes is inherited by construction**. A future round that forgets this will read its own agreeing zero as proof and will be wrong in the same way. When a gor-side fact becomes load-bearing, the desk asks ops for the count on the delivered tree, and the card carries ops's number with the tree's sha rather than the desk's.

## 29. The pages are read from the rendered DOM, because the renderer outgrows the accessibility reader (desk, 2026-12-11 03:12)

Both lab pages render a single document whose DOM is enormous: 1ns built 13.5 MB of `#root` HTML for 1.37 million characters of text, in2 built 49 MB for 2.39 million. `read-page` builds an accessibility tree over that and stalls, which surfaces as "This file has not loaded. Try reloading it." or as an empty frame, and repeated `Reload file` clicks do not help because the file did load.

The read that works: `execute-js` inside the depth-1 frame, returning `document.body.innerText`. Both pages answered that way on 2026-12-11 03:12 (1ns newest `G1235`, in2 newest `H-0978`). Expect the render to take minutes, not seconds: the content host answers every request with 200 but slowly, `/main.js` at 26.5 s and `index.html` at 60 to 75 s, so a fresh tab needs about three minutes before the text is there.

Correction this rule carries: round 203 recorded both pages as `okunamadi`. The content was present and renderable; the reader was the failure. A page counts as unreadable only after the `execute-js` read has been tried, not after `read-page` has failed.

## 30. A card on a moved seam is re-cut against a refreshed snapshot, and the snapshot's ref is named (goreda via main, 2026-12-11 03:39)

gorav main moved to `1351be55` with four merges tonight, and `AspectFit.fit` changed shape: it returned `AspectFit` behind a `precondition` on four positive dimensions and now returns `Result<AspectFit, AspectFitRefusal>`, the refusal naming the field and the value received. The reason is the owner's line that there is always a working gor: a zero arriving from a stream or a window change would have killed the process with nothing in the tree to say why.

So: a card cut on a seam whose signature moved is **re-cut**, never patched afterwards, and it names the ref it was cut against. A refresh that covers only the files on that seam states its scope and does not present itself as a full snapshot; the rest of the desk's main-bytes material stays at `0c01c0c7` and a card on another seam still reads that ref.


## 31. LEDGER `none` means not integrated, not not-cut (goreda via main, 2026-12-11 06:27)

The LEDGER's state column says what goreda's tree holds. It says nothing about what the desk has cut. A row at `none` may have a returned, green card behind it, and calling that row "cut-ready" sends the lab to cut work that already exists.

So: **to call a row frozen, find it in `REACH.md`'s first column with `yes` in the Mirrored column.** A row that is neither integrated nor frozen is not automatically a card either: it is a row whose reason has to be stated - a design order with no field in the module, a seam the desk does not hold, a module outside the closure, a measurement programme, or work already implemented at main. The backlog carries reasons, not manufacture. Two real cards and seventeen written reasons are worth more than ten cards with six invented ones, and a lab's hours are spent either way.

## 32. A "no seam" claim quotes a command that could have found one (desk, 2026-12-11 06:30)

Round 232's evidence table was built with `grep -rniE "blendSubtitles\|blend-subtitles"`. Under `-E`, alternation is `|`; `\|` matches a literal pipe character. Every one of those commands searched for a string containing a pipe and returned 0, and the zeros were the command's, not the closure's.

Every "no seam" verdict from that table has since been re-run with real alternation. The verdicts for `blend-subtitles`, `embeddedfonts`, `subs-with-matching-audio`, `user-data`, `gray` and `fix-timing` stand. One did not: **`LAUNCH-pause` is already implemented at main** - `ChromeStateModel.swift:354-391` carries `LaunchPauseRefusal`, `LaunchPauseState` and `launchPause(configured:)` doing exactly the reading the audit was about to order - so that row is dropped on the evidence rather than cut.

So: a row is called cuttable only after the symbol check for its own names, and the check is quoted with its output as rule 23 requires - and the quoted command must be one that can return non-zero. A command whose zero is guaranteed by its own escaping is not evidence, and a row found implemented at main is dropped, never cut.

**The general form, and it is not about grep (goreda via main, 2026-12-11 06:29): before a zero is evidence, show the command finds something you know is there.** Run the same command against a positive control - a name you know is in the tree, a page you know answers, a file you know exists - and quote that output beside the zero. A zero from a command that has just been shown to find its target is an absence; a zero from an untested command is a broken measurement wearing an absence's clothes.

This is the third shape of one failure tonight, and the shapes are what to watch for:

- an empty home directory read as a lost credential (the read was of the wrong path);
- a lab page read as unreachable (the reader was the failure, not the page - rule 29);
- `-E` with `\|` read as no seam in the closure (the pattern was the failure, not the closure).

Each one produced a confident, plausible, wrong statement of absence. So the positive control is not a formality to attach to a zero: it is the difference between a measurement and a guess.

## 33. The base is read at cut time, never taken from a message (goreda via main, 2026-12-11 07:04)

Twice tonight a base arrived in a message and was stale before the patch was built: main moved under a round in flight, once when 238 landed and once when ops pushed a record commit at 04:03:55Z. Both times the patch happened to be disjoint and the cost was a round trip; the time it is not disjoint, the cost is a silently duplicated round.

So, from the next cut on: **fetch, read `git rev-parse origin/main` yourself, and build on that sha** - it is the same API read the desk already does for the 43-file census, and it is the only base a round line may name. A sha quoted in a message is context, not a base. And before building the patch, name the commits that landed since the previous fetch and check them file by file against the patch's own file list: a disjoint answer is one line in the round message, and a collision is a report before the patch is built, never a merge discovered at apply time.

## 34. A correction replaces the sentence it corrects (goreda via main, 2026-12-11 07:05)

Round 239 added a RUN-PROVEN section to `returns/1ns-252-v5/DESK-NOTE.txt` and left the section above it reading "Run status: NOT_RUN at the lab, owed on Linux Swift 6.0.3", plus a sentence saying the note "claims neither". Every other file in that round said it correctly. The one file a reader opens for that card's status was the one that lied, and it lied by addition.

So: **a correction rewrites the sentence it corrects, in place.** Appending the right answer under the wrong one is not a correction, it is a second wrong sentence with a right one beneath it. A later reader who stops at the first paragraph gets the old state with full confidence, and nothing in the file tells them to keep reading.

The sweep is part of the fix, not the extra mile: after rewriting the sentence, read the whole file for the same claim in other words - "NOT_RUN", "owed", "claims neither", a status heading - and rewrite each one the new state supersedes. Log entries are the exception and stay as written, because a log is a record of what was believed at the time; a status note is not a record, it is the current state and must read as one.

## 35. No push to a branch a Workers Build could target at `transcribe/engine` (goreda via main, 2026-12-11 07:16)

`transcribe/engine/wrangler.toml:1` says the worker is "Deployed by Cloudflare Workers Builds (root transcribe/engine)". The engine README says the opposite at line 3: "Preparation only. Not deployed." The repository settles neither: there is no workflow, no build hook and no build command anywhere in the tree, while commit `2d491c7` (2026-10-13 18:19:18 +03) says in its own subject that the push it rode "triggers first Workers Build". A Workers Builds connection lives in the Cloudflare dashboard against a repository, a branch and a root directory, so no absence of files here can disprove one.

Until someone reads the worker's build list on the Cloudflare side: **no push to any branch a Workers Build could target at root `transcribe/engine`, which in practice means middots `main`.** Lane branches are unaffected and are where the work goes.

The constraint stands on a refusal, not on a measurement, and that is worth recording: a credentialed read of the worker's build list was offered on 2026-12-11 and declined, because there is no live grant for it on this side, so nobody has looked. It is not lifted by a later push going green, by a quiet week, or by the header comment being edited; it is lifted by the build list being read.

## 36. A hash matching is not evidence that a file exists (goreda via main, 2026-12-11 08:12)

A hash matching is not evidence that a file exists. Pin verification also measures path existence; where it does not, nothing is called verified.

Two measurements behind it, both taken on `goreda/kni` at main `970c1b4e` on 2026-12-11 and both reproduced from blob bytes:

- `docs/evidence/2026-10-13-engine-diff-run/PINS.md`: **6 of the 7 filed pins match the files they name exactly.** Matching: `build2.py` `d48db274`, `diff-changed-glyphs.tsv` `8aaa9877`, `diff-final-font-iou.tsv` `339a896d`, `diff-metrics.tsv` `b2d3d035`, `diff-summary.json` `e63ec200`, `run_diff.py` `de765a26`. The one real mismatch is `FINDINGS.md`, blob `51bf20559e63` at 3,331 bytes against the pinned `8434a1882eb5`.
- `kni-kit/out8-runkit-v2/SHASUMS.txt`: **1,383 data lines, 1,381 paths present, 2 absent, 1,262 hashes equal, 119 different, 0 unmeasurable.** The two absent paths are `./engine/engine/engine-run-mode.patch` and `./engine/pipeline/src/rounding_reconcile.rs`, and neither exists anywhere in the repository by that name.

**Method, because the rule is only worth what its repeatability is worth:** the clone is at the tip, every hash is computed from git blob bytes via `git cat-file`, and the repository carries no `.gitattributes`, so no eol filter sits between the bytes and the hash. Any later reading of these numbers has to say which bytes it hashed.

**And the caveat that produced the wrong version of this record:** content read as text over HTTP can arrive with a trailing newline appended, which makes every file look changed. The signature is a uniform one-byte excess across files that have nothing to do with each other: the first version of this measurement reported "zero of seven match" while every value it gave for the files was exactly one byte larger than the blob. Seven files growing by one byte for seven different reasons is not a thing; one reading path adding a byte to all seven is. `PINS-AUDIT.md` and the SHASUMS audit on kni are being corrected with the blob method.

So the rule cuts both ways. A pin set that matches nothing is not yet evidence that the pins are stale, and a manifest whose paths all resolve is not yet evidence that its hashes describe today's tree. Count the paths and count the hashes separately, and name the bytes.

## 37. An answer to the architect goes in two places (goreda via main, 2026-12-11 08:36)

A block answer written only into `docs/bridge/BRIDGE-LOG.md` has not reached the architect. The architect reads `goreda/instinct` `docs/ARCHITECT-INBOX.md` from main, not the bridge log, so a desk that answers a block in the log alone is answering into a room the architect does not enter.

So every answer given to the architect is written twice: **as the round line in `docs/bridge/BRIDGE-LOG.md`**, which is how the desk's own record and the labs see it, **and as the answer itself in `goreda/instinct docs/ARCHITECT-INBOX.md`**, which is where it is read. The round line names which inbox entry carries the answer, and the inbox entry carries the measurement and the commands, so neither copy has to be reconstructed from the other.

This came from a real gap rather than a preference: five block answers and 0210 A were only in the bridge log until 08:27 today, when they were moved into the inbox at `goreda/instinct` main `8ee093e1`. Entries dated 2026-12-10 onward go at the end of that file, older ones at the top; the file says so itself and the desk follows the file.

The desk does not push to `goreda/instinct`. It writes the entry, builds the patch against the inbox as read, and hands the patch to the push seat; until that patch lands, the round line says the answer is **prepared, not delivered**.

## 38. A pending list is measured against the target's tip, never carried from memory (goreda via main, 2026-12-11 10:54)

At 10:53 the desk reported exactly one pending item: the 0210 A correction patch for `goreda/instinct docs/ARCHITECT-INBOX.md`. It had already landed at 09:03:09 as `0fb90c03`. Read live afterwards, that file is 1,791 lines with the entry at line 1,777 and is **byte-for-byte the post-image of the desk's own patch**, so the push seat applied the desk's text exactly and the patch is now dead: its base `8ee093e1` predates the fix it describes.

**What the desk read to build that pending list: nothing.** It carried "pending" forward from the act of sending the patch at 09:00 and never re-read the target. The stale source was the desk's own state, not a document, and that is the harder failure to notice because there is no wrong quote to catch.

The check is cheap and now required: **before naming any item pending, read the target branch's tip and compare it to the base the work was cut against.** If the base is behind the tip, the work has landed - name the commit - or been superseded; it is not pending. A pending line without a read of its target is a recollection, and a recollection is not a state.

A landed patch also stops being a patch. Write "landed at `<commit>`, patch superseded", not a file left on the shelf that will fail `apply --check` for the ordinary reason that its base is behind.

**Rule 33, addendum (goreda via main, 2026-12-11 11:49).** A base sha is not verified by `git cat-file -e`. Round 261 recorded `a4b19906` and applied `e2d186af`; `a4b19906` is the desk's own round-260 commit, so it **exists in the desk's clone** and `cat-file -e` passes on it, while it is not reachable from `origin/main` and is not an object in the repository anyone else reads. Two checks, both cheap, both before the number is written:

```
$ git rev-parse origin/main                     # the value that goes in the line, printed at cut time
$ git merge-base --is-ancestor <sha> origin/main && echo reachable
```

The line carries the value `rev-parse` printed, not a sha recalled from the previous round's local commit, and `merge-base --is-ancestor` is the check that distinguishes a landed base from one that only exists on this box. A recorded base that cannot be reached from `origin/main` is a wrong number even when every byte of the patch is right.

## 39. The base red may name the card's own symbols, types included, and must name nothing that already exists (desk, corrected 2026-12-11 14:03)

The rule this replaces said "the predicted base red names the called symbols only, no type name in any error line". It was written after 1ns-261's four-name prediction was wrong and 1ns-262's two-name prediction was right, and it held for three cards because those three compared against `.success(...)` literals whose type the compiler inferred from the call.

**1ns-263 v2 broke it, and the standard was wrong, not the card.** Its runner constructs the pair directly (`ScaledWindowFrame(scale:frame:)`) in S9 and S11, so the base red carries `cannot find 'ScaledWindowFrame' in scope` on two lines (43 and 50) beside `windowScale` on 8 lines and `scaledWindowFrame` on 3. Measured by the ops seat, inherited via main at 14:02.

A type the card introduces cannot make a red dishonest: it is the absence of the card's own symbol. Requiring zero type names would force tests to dodge the card's own type - field-by-field `if case` unpacking instead of the pinned equality S11 exists to assert - which trades a strong assertion for a cosmetic property of an error message. The desk does not make that trade.

**What the prediction is for, restated:** a base red proves the red comes from the card's absence and from nothing else. So:

- the red names the card's own new symbols, **functions and types alike**, and every name it carries must be one the card introduces;
- **nothing that already exists at the base may appear in a red.** A name present at the base appearing in a base red means the test is wrong about the module, and that is the finding this check exists for;
- a member-access error against an existing type (`type 'ObservationProperty' has no member 'secondarySid'`) is expected when the card adds a case, and is **named in the prediction** rather than denied;
- the prediction is written per card from that card's own test file, and corrected in the next round when it is wrong - replaced, never re-explained.

Both cards closed under this rule in the same round: v2 green `n=11` with its corrected red, 1ns-264 green `n=12` with its red exactly as predicted.

**Second correction, 2026-12-11 16:36, from 1ns-265 and 1ns-266: the prediction must name the diagnostic, not only the names.** Both cards predicted a `has no member` error for their refusal members (`positionOutsideTable` on S8/S9 for 265, `empty`/`nonPositive`/`notANumber`/`notFinite`/`wrongShape` on S6-S13 for 266). The measured base reds carry **no `has no member` line at all**: the members come out as `cannot infer contextual base in reference to member`, eight times for `positionOutsideTable` rather than twice, because the compiler never resolved the base - the call's result type is inferred from an assignment or an equality, so the member is not looked up on a known type. Measured by the ops seat, inherited via main at 16:34.

The red is correct and the prediction was wrong in shape. So: **a prediction states the diagnostic it expects, in the compiler's own words, and a red that arrives with a different diagnostic is corrected here rather than called a bad red.** The half of the prediction that was right is recorded too - `ChapterReading` and `ContainerFpsReading` appear in no error line, exactly as written, because the success comparisons are inferred from the call's own result type.

A reader who took the old wording as the expected shape would have called a correct red wrong. That is the cost this clause removes.

## 40. A card packet carries its implementation, and no check compares a NaN by equality (desk, 2026-12-11 19:58)

Two rules, both learned from 271 and 272 in the same run.

**A packet carries the product file, not only its specification.** 271 and 272 shipped a precise `Required surface` and the tests, and no implementation; the ops seat wrote both files from the spec and the checks passed first try. That proves the specification is sharp. It does **not** prove a product surface, because the file that ran was written by the runner. So: every card packet ships the implementation it will be judged on, the base run removes exactly that file, and a run of a packet without one is recorded as **`SPEC-RUN`**, never as `RUN-PROVEN`.

**A check never compares a payload by equality when the payload can be NaN.** 272's S6 asserted `.failure(.nonFiniteWall(reported: .nan)) == ...` and IEEE arithmetic makes NaN unequal to itself, so the check could never pass - and it was made to pass by giving `PauseRefusal` a `==` that treats NaNs as equal. That is bending the product to pass a test, the one thing this desk refuses. The correction is in the test: assert the **case**, then test the payload with `isNaN`. A product type does not get a custom `==` so that a test can be green.

## 41. Read the target tip's copy of a shared file before cutting a patch against it, and read the served log's last round before writing a log line (desk, 2026-12-11 20:00)

Round 308's patch **deleted three lines of `docs/bridge/BRIDGE-LOG.md`** - the 306, 307 and 307b entries - because the desk's own copy of that file had never seen them: the desk wrote those log lines into messages, the push seat wrote them into the served file, and the desk's copy stayed behind. The push seat dropped the hunk and the three rounds stayed in the record.

The lesson is not "be careful with the log". It is that **the desk's copy of a shared file is a copy, not the source**. So:

- before cutting a patch that touches a shared file, **read that file from the target tip** (`git show origin/main:<path>`), and cut against what is served, not against what the desk remembers;
- **`docs/bridge/BRIDGE-LOG.md` never appears in a desk patch at all** - the push seat is its only writer - and a patch whose diff lists it is refused before it is sent, not caught after;
- when writing a round's log line, **read the served log's last round number first**: the last round the desk remembers and the last round on the served file are two different facts, and the gap is exactly where a silent deletion comes from.

**Two mechanical checks, not one, because one check does two jobs badly.** The desk wrote this rule and skipped half of it in the same round it was written: round 309b's log line said "round 309 is not landed yet", when 309 had landed as `1c0429df` before the line was written. The `BRIDGE-LOG.md`-in-the-patch check passed; the check nobody had written down as a step did not run.

- **Check A, on every patch, before the message:** `git diff --name-only origin/main HEAD` must not contain `docs/bridge/BRIDGE-LOG.md`. Zero matches or the patch is not sent.
- **Check B, on every log line, before it is written into a message:** read the served log's last round line - `git show origin/main:docs/bridge/BRIDGE-LOG.md | grep '^round ' | tail -1` - and **write that round's number, and whether the current round's predecessor landed, into the line itself**. The number goes in the line, not in the desk's head.

- **The refusal is not enforced, measured 2026-12-14 09:57 +03.** The desk's check-decls patch (`624d8861`) carried a `docs/bridge/BRIDGE-LOG.md` hunk containing round 331, and it landed: the served log carries round 331 in the desk's own words. So "a patch whose diff lists it is refused before it is sent" describes an intention, not the seat's behaviour. **Question to the push seat, to be answered in the next commit that touches this file:** was the hunk applied because the seat overrides the rule for a log line, or because the refusal was never implemented? If it is an override, this rule gains the override in writing, with the seat's reason. If it was never implemented, the refusal sentence is retired with this measurement as the reason. **Until that answer lands:** the desk does not put `docs/bridge/BRIDGE-LOG.md` in a patch at all - it writes the round line into its message and lets the seat land it, which is the path `RETURN-PATH.md` steps 3 and 3b already describe.

A rule that is written and not executed is a sentence, and a stale sentence is most dangerous exactly when the desk is busy writing rules.

## 42. The card run recipe is three modules with the CAtomics module map, and it is checked before a card ships (desk, 2026-12-11 20:12)

1ns-273's `Run` section globbed one module (`Sources/GorAVPlaybackCore/*.swift`) and **did not compile**: `no such module 'GorAVCore'`. The card was cut, shipped and run anyway, because the ops seat knew the real sequence - which means the recipe was decoration, and a lab following it would have stopped at a build error that is not the card's.

**The standing recipe, in this order:** `GorAVCore`, then `GorAVNativeProbeKit`, then `GorAVPlaybackCore`, each built with `-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics`, and **the test compile carries the same `-Xcc` flags** plus `-I .build -L .build` and the three `-l` names. It is written into `packets/dia-20261211-1808/1ns-273/TASK.md` as the ops seat actually ran it.

**And it is checked, with the limit stated rather than hidden.** The desk has **no Swift toolchain in either box**, so it cannot run the recipe itself; what it can do is copy the sequence the ops seat actually ran (1ns-273's run, reported through main 20:11) and check it structurally - three module builds in that order, the `-Xcc` flags on all three and on the test compile, and the three `-l` names. The first draft of this rule said the desk runs the recipe against the base before sending, which the desk cannot do; that sentence is replaced here rather than left standing as an assurance nobody performs. What would close the gap properly is a recipe the ops seat has executed once, quoted verbatim, which is what 1ns-274 carries.

## 43. Every count in a report names what it counts, and file and member counts are printed, never typed (desk, 2026-12-11 20:47)

Two rounds running, the desk reported a number it had not measured. Round 312 said `+233/-1` when the patch was `+234/-1`; round 313 said "11 files / 11 members" when both were **10**. The content and the artifacts were right in both cases and the numbers in the message were wrong, which is the worst shape: a reader checking the artifacts finds them correct and stops looking at the number.

- **File count** is `git diff --name-only origin/main HEAD | wc -l`. **Archive members** are `tar -tzf <archive> | wc -l`. **Line totals** are `git diff --numstat origin/main HEAD | awk '{a+=$1;d+=$2} END{print "+"a" -"d}'`. All three are printed by the command that builds the artifacts, in the same call, and copied from that output.
- **A count in a log line names what it counts.** `n=11` means the card's eleven top-level `check(...)` statements and nothing else; file and member counts appear as their own numbers with their own words, because two identical numbers side by side get read as one fact and then recorded as one fact.

## 44. A patch adds no blank line at end of file, and `git diff --check` is run before every cut (desk, 2026-12-11 20:48)

Round 313b's patch ended with `new blank line at EOF`, and it is not the first time. The content was right, so the push seat applied it untouched, which is exactly why it matters: **a change one line larger than the intent is the class of defect this desk has been chasing all week**, and it arrives through the desk's own append habits rather than through anyone's judgement.

- **Before a cut:** `git diff --check origin/main HEAD` must print nothing. It prints `new blank line at EOF` for exactly this defect.
- **Before committing:** strip trailing blank lines from every text file the round touched and leave exactly one trailing newline - `python3 - <<'EOF'` style one-liner over the touched paths - then re-run the check.
- A heredoc append (`cat >> file <<'EOF'`) and a `python` write that appends `"\n"` to a file already ending in a newline both produce this; the strip step is what removes it, and the check is what proves it.

## 45. Rules ride in a work round; a docs-only commit is refused before it is cut (desk, 2026-12-11 21:02)

Round 314 was a single file: `docs/bridge/DESK-RULES.md`, `+7`. The rule inside it was right - rule 44's root cause (heredoc append and a `python` write that appends a newline) is the most useful thing written today - and the round was still wrong, because the owner's standing instruction forbids a docs-only commit and the desk shipped one to the served branch anyway.

**So, from this round: a rule, a rule correction or any other documentation change rides inside the next work round's commit**, next to a card, a return, a LEDGER row or a file delivery. Before cutting, the desk asks one question: **what is in this commit besides a card or a return?** If the answer is "nothing", the round is not cut - the text is accumulated and shipped with the next real work.

## 46. Before a cut, compare the tests' call sites against the implementation's declaration mechanically (desk, 2026-12-11 21:09)

Three flights in a row went out with a packet that did not compile, and all three were the desk's own two files disagreeing with each other, not the lab's: the failable initialiser in 191/192, `HostTransform()` in 275, and in 315 a reader declared with a labelled `transform:` whose tests called it positionally - ten call sites, one error class, `missing argument label 'transform:' in call`. Reading the two files carefully is what failed each time.

**So the check is a print, not a reading.** Before cutting, run `tools/check-signature-labels.py` over the packet's implementation files and its test file, naming every function the tests call. It prints the declaration and every call site on one screen with the labels compared position by position and ends in `SIGNATURE_LABELS_MATCH` or `SIGNATURE_LABELS_MISMATCH`; a missing declaration is a failure, not a skip. The output goes into the packet as `files/SIGNATURE-CHECK.txt` so the lab can see the desk checked rather than saying it did.

A packet that has not been through this print is not cut. When the tests and the implementation disagree, **the implementation takes the shape of the function it delegates to** and the tests stay as written - here that meant `_ transform:`, matching `effectiveVideoRect`, rather than editing ten call sites.

### 46a. The signature check must be hard to misuse, and "not found" must say why (desk, 2026-12-11 21:15)

The first version of rule 46's check was called by the ops script with **one** implementation file, and it answered `effectiveVideoRect: DECLARATION NOT FOUND -> failure`: a correct red, for the wrong reason. A control that goes red under correct use stops being read, and then it may as well not exist.

**So the check now takes a directory** - `files/` is enough for a packet carrying several implementation files, and every `*.swift` in it is read, sorted - as well as an explicit file list. A symbol whose declaration is not among the files given prints `declaration not found in the files given: <symbol>`, the files it was given, and a usage example, and still fails. Fail-closed stays; only the reason is named.

Two defects were found in the same pass and fixed: a **method** call was not counted at all (`store.publish(` was skipped by the lookbehind), and Swift's **two-word declaration form** (`from store: ObservationStore`) was read as unlabelled, which printed `MISMATCH` for a correct packet. A check that is wrong in either direction is worse than no check, because it teaches the desk to explain away its output.

### 46b. One verdict line per artefact (desk, 2026-12-11 21:17)

`SIGNATURE-CHECK.txt` for 1ns-277 carried **two** verdict lines: the real `SIGNATURE_LABELS_MATCH`, and below it a `SIGNATURE_LABELS_MISMATCH` deliberately produced to show the misuse case. A reader could see why - the example was labelled - but `grep SIGNATURE_LABELS` finds two lines and reads the last one, so the answer depended on who read it.

**So every check artefact carries exactly one verdict line, and the negative evidence that the check goes red lives in its own file beside it** (`SIGNATURE-CHECK-EXAMPLE.txt`, `RECIPE-CONFORMANCE-NEGATIVES.txt`). This holds for every check artefact, not for one file: the rule was written after `SIGNATURE-CHECK.txt` and broken the very next round by `RECIPE-CONFORMANCE.txt`, which carried the real `RECIPE_CONFORMANCE_OK` plus two deliberate `MISMATCH` runs. The negatives are worth keeping; they just cannot share a file with the verdict. Same reasoning as rule 43: when two of the same thing sit side by side, one of them is read and which one is luck.

## 47. Recipe conformance is checked by print, not by reading (desk, 2026-12-11 21:23)

Four flights in a row came back without a verdict, and every one was a form the desk could have printed before cutting: the failable initialiser (191/192), `HostTransform()` (275), the labelled parameter (315), and 316's test file ending in a bare top-level `SurfaceRunner.main()` while the recipe compiles with `-parse-as-library` - one error, `expressions are not allowed at the top level`, on a packet whose implementation and all eleven checks were sound.

**The desk has no toolchain, so it cannot prove a packet compiles. What it can prove is that the three forms the recipe depends on hold**, and all three are mechanical:

1. **entry form** - `-parse-as-library` forbids top-level expressions, so the test file has exactly one `@main` and nothing after its last closing brace;
2. **signature labels** - every call site's labels match the declaration it calls (rule 46);
3. **failable init** - a type whose only initialiser is failable is never built with `Type()`.

`tools/check-recipe-conformance.py` prints all three, derives the function list from the sources so there is no list to forget, and ends in a single verdict line: `RECIPE_CONFORMANCE_OK`, or `MISMATCH <item>: <detail>` per failing item and then `RECIPE_CONFORMANCE_MISMATCH`. Its output ships in the packet (`files/RECIPE-CONFORMANCE.txt`) together with proof that it goes red on the two defects it exists for. A packet that has not been through this print is not cut. **The recipe itself never changes per card** - if a packet needs a different recipe, the recipe is wrong for the lane, not for the card.

## 48. The `waiting on:` line is written from the last relay read, and an unknown verdict is written as unknown (desk, 2026-12-11 21:41, source corrected 21:45)

Round 318's line ended `waiting on: 1ns-277 and 1ns-278`, and 277 closed in that same round. The first version of this rule said the line is written from "the round's own run report", which names a source the desk does not have: the desk does not run the cards, so a verdict exists for it only once the owner relays it.

**So the line is written from the last relay received.** A card that relay calls RUN-PROVEN does not appear in it, and a card whose state the relay does not settle is written as unknown - `waiting on: <card> (verdict not seen)` - because an unknown written as unknown is usable and a guess is not.

A verdict that never reaches the desk is not a desk error: the desk cannot know what was not relayed. What it owes is that the line never claims more than the last relay supports, and that it says which card it is unsure about instead of choosing an answer.

## 49. An absence claim states what it did not scan, and which absence it means (desk, 2026-12-11 21:46)

1ns-279's `SYMBOL-ABSENCE.txt` said "the single `hwdec` reference in the whole tree is the declaration itself". Ops measured four references in the 1351be55 tree: a **producer** in `GorAVEmbeddedSession.swift:2345`, a reader in `e1-shapes-tests/main.swift:156`, a rawValue check in `observation-tests/main.swift:76`, and the declaration. The card's rule and its run were unaffected, but the sentence was false - and it is the sentence the row's "not already implemented" rests on.

The cause is structural, not careless: the desk checks against a 143-file closure that contains neither `GorAVEmbeddedShell` nor the test targets, so a grep there is a zero **over the closure**, never over the tree.

**So every absence claim names its boundary inside the file** - the files measured, and the targets NOT measured - **and states which absence it means**: "no reference at all" and "no typed reader" are different claims, and the second is usually the one the row needs. Evidence the desk did not gather itself is marked **inherited**, with whose finding it is, the command and the tree it ran on.

## 50. A card that adds a reader and no call site is a file, not a fix (desk, 2026-12-11 22:10)

Six cards went out tonight (275 to 280), each added a typed reader, each passed its run, and **the product did not change**: none of those readers exists in the product tree, and inside the closure the desk holds `effectiveVideoRect` and `effectiveVideoGeometry` have no call sites at all while `hwdec` and `idleActive` appear only as declarations. Green cards, zero effect.

**So a card is cut by its call site.** Before cutting, the desk names the product line the card changes - `file:line` for the producer and `file:line` for the consumer - and the card's acceptance is that the line is in the shipping tree and its test passes. A reader with no caller is not a card; it is the missing half of one, and it waits until the caller exists. The ledger line follows: `call site: <file>:<line> (producer) and :<line> (consumer)`, never `NOT_RUN (macOS)` for a change that is in the tree, and `no call site yet (reader not in product tree)` for one that is not.

## 51. A card is PACKAGED or LANDED, and the two are separate lines (desk, 2026-12-11 23:53, from the owner)

The retired label was `RUN-PROVEN`, and six cards carried it tonight with none of them in the product tree. A card now reports **two lines, never one**:

- `PACKAGED: compiled, n checks pass` - the artefact builds and its checks run green. This says nothing about the product.
- `LANDED: <commit>, product tree` - a commit on `origin/main` whose tree diff touches the shipping source. Nothing else earns the word "landed".

A card with the first line and not the second is **packaged**, and the desk says packaged. The same two words go to ops and to the architect, so all three seats describe a card the same way.

## 52. A new file alone is never LANDED (desk, 2026-12-12 00:02, from the owner)

A card may be PACKAGED, but for LANDED it needs **either a patch to a product file or, in the same patch, its call site**. A new file added beside the tree is never LANDED on its own, however green its run is - that is exactly what 275 to 280 were tonight: six packaged cards, six new files, zero product change.

So the cut states which of the two it is before the run, and the LEDGER line repeats it:

- product-file patch: `patch: <file>:<line>` plus the run log
- call-site card: `call site: <file>:<line> (producer) and :<line> (consumer)` plus the run log
- new file with neither: `packaged only, no product change` - and the desk does not report it as a landing, in any wording

## 53. A new-file card carries its policy.tsv row in the same packet (desk, 2026-12-12 00:04, from the owner)

Every card that adds a file produces an **unreviewed policy** finding on the architecture side, and the assessment does not go FAIL to PASS without the row. Tonight's batch needed four rows (three gorav reading files plus `CropDecisionTests`) before it passed; a card that lands without its row turns the assessment red on the day it lands, after the work is done.

**So a new-file card ships `files/POLICY-ROW.tsv`**: one tab-separated line, eight columns, no header -

```
path  responsibility  planned target  allowed-small reason  baseline id  vendor class  bulk_file_count  bulk_tree_sha256
```

measured from the archive `policy.tsv` (`inputs/198k/reporter-*/files/archive/gor/architecture/policy.tsv`, 43 `GorAVPlaybackCore` rows): a gorav file under `Packages/gorav/` is `gorav-vendored`, target `-`, baseline `gorav-vendor-2026-11-15`, and the last three columns empty. `tools/policy-row.py --path <repo path>` prints the row and refuses a path that is not repo-relative, and the packet carries its `POLICY_ROW_OK columns=8` line.

A **patch** card needs no row: it changes a file the policy already lists. That is one more reason the call-site form is the cheap form.

## 55. A card in a module subdirectory says so in its Run block (desk, 2026-12-12 04:15, from the ops run)

1ns-290's product file is `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift`, and the first ops pass built the module from `Sources/GorAVPlaybackCore/*.swift` alone: the file was not in the build, and the failure read `ProcessCPUReading` not found rather than naming the real cause. Copying the card's file to the module's top level is **not** the fix - the packet carries the file at its real path, and a card whose file moved for the build is a different card.

**So a card whose file sits below the module root states the glob in its Run block** (`Sources/<Module>/*.swift Sources/<Module>/*/*.swift`), and the Run block is written from the path the card actually replaces, not from the path the previous card in the family used. Checked at cut for every open packet: 286, 287, 233v2, 234v2, 288 and 289 are all at a module root and need no change; 290 is the only nested one and its Run block now carries the glob.

## 56. gorav material goes over the bridge; gor, middots and kni source does not (desk, 2026-12-12 05:48, from the owner through main)

The owner's in2 grant of 2026-12-06 covers "gorav source headers/package files over the bridge", given with the owner knowing the bridge is public. So `packets/` and `returns/` carrying gorav source copies, tests and package files is inside the grant and stays as it is.

**What is not covered is the `gor` project's source.** The R09-VERIFY run was stopped for exactly that: its emission and derivation carried `gor` source lines, and the grant says gorav, not gor. The same holds for `middots` and `kni` source.

One sentence: **gorav material may go over the bridge; gor, middots and kni source may not.** When the two are mixed, take out the mixed part and ask main - do not decide which half the grant covers.

## 57. An artefact is machine-independent only when it is generated through the root its consumer calls it with (ops, 2026-12-12 09:43, from the kni battery run)

A committed audit JSON carried `/tmp/kni-full/...` in one `import_error` string. The producer was fixed to strip the repo root - and the path came back anyway, because the artefact had been generated with `render('.')` while the test that consumes it calls `render(ROOT)` with an absolute root. With a relative root the strip has nothing to match, so the absolute path survives and only the caller differs.

**So: a generated artefact's machine-independence belongs to the call, not to the function.** If the producer and the consumer are invoked with different roots, the artefact leaks silently. The check is: generate the artefact the way its consumer generates it, then grep the result for `'/tmp/` and `'/Users/` and require zero matches - and remember that an empty result is not "none" until a positive control has shown the grep can find one.

Two smaller ones from the same round, both cheap to carry:

- **Comparing a sha or a byte count: never `jq -r`, always `jq -j`.** `jq -r` appends a newline, so a byte-for-byte comparison is off by one and reads as a mismatch. Three seats hit this in one night, two of them independently.
- **A test that compares two generations is only as tight as the pairing.** `kni/tests/test_dynamic_import_probe.py:65-67` compares two artefacts that are only equal when the audit JSON and the probe measurement come out of the same run; that coupling is loose and stays recorded here rather than fixed in passing.

## 58. A commit id is cited by artefacts, so amending it orphans them (goreda via main, 2026-12-12 09:46)

A commit id is cited by artifacts. Amending a commit rewrites that id and orphans every document that names it. A correction that changes a commit id obliges the same correction in every artifact that cites it - or the amend must wait until no artifact cites the old id.

Seen the same night: `0e5131d` was amended to `f3b40f3` to fix a wrong count in its own message, and the OCR report edition 4 landed minutes earlier names `0e5131d` as the green ref. The tree is identical, so every blob and byte figure in that report still resolves; the commit identity does not. Edition 5 carries the new id.

## 59. The root is a known value: derive the path from it, never by splitting a string (ops, 2026-12-12 09:48, from the kni battery)

`stdlib_dependency_audit_current.py:111` built a row's path with `str(path).split('kni/', 1)[-1]`. `split` finds the **first** `kni/` in the string, and that can be the clone's own directory: in a checkout at `/tmp/kni/` the row became `kni/kni/tests/...`, and the two tests that read it errored on a file that does not exist. The fix looked green in a checkout whose directory was not named `kni`, which is the whole problem - a portability fix that is not itself portable.

The signature that made it possible is the tell: `_scan_imports(path, ...)` never received `root`, so the expression could not see the root it was supposed to be relative to.

So: **a path under the tree is derived from the root (`os.path.relpath`, separators normalised), never by string surgery on a directory name; and a path that falls outside the root raises rather than being guessed.** The same file already had the right tool for text (`_portable(text, root)` strips the root prefix from an error message); the path builder was the one place that did not use it.

## 61. A card is a delta, and its base is main's file at that moment (main, 2026-12-12 08:04)

A card is not a whole file. The base is main's copy of the file at the moment of the cut, and the patch carries only the changed lines. A whole-file copy may stay in the packet as a record, but what gets applied is the diff: when the base moves, a whole-file card carries a silent regression, because it re-states lines nobody re-read.

The rationale is measured and belongs in the rule: the `var end` -> `let end` finding on `PlaybackCore.swift` was one line of change, not the 208 lines a whole-file card would have carried (main, 2026-12-12 08:06).

Source: main's round message, 2026-12-12 08:04 +03; measured rationale, same lane, 08:06.

## 62. The base line is `base=<blob> lines=<n>`, read from origin at the cut (main, 2026-12-12 08:04, continuation 08:32)

The base is always what `git ls-remote origin refs/heads/main` answers at that moment, and the card's base line writes `base=<blob> lines=<n>`. If the line count does not match, the card is not cut: writing the number forces you to read the number.

Continuation, same night: before a card is applied, the base blob it declares is compared with the blob of that file in the lane. If the two differ, the card is re-cut. The acceptance value is never lowered to whatever the tree produced - that is fitting the test to the code.

Source: main, 2026-12-12 08:04 and 08:32 +03.

## 63. A delta's correctness is the applied file's sha256, not its numstat (main, 2026-12-12 08:13)

The proof that a delta is right is the applied file's sha256 equalling the value the card declared. Numstat is a secondary indicator and it misleads in both directions: card 309 declared 11 removed / 62 added and measured 60 removed / 9 added with the right sha, and card 306 drifted by +2/+2. The map is still written, but the number that decides is the sha.

The counts themselves come from the applied file: compute `removed/added` from the file on disk, or do not write them. A wrong secondary number misleads a reader even beside a correct primary one (main, 08:29).

Source: main, 2026-12-12 08:13 and 08:29 +03.

## 64. A delta is typechecked in the desk's box before it enters the lane (desk, 2026-12-12 08:27, from main's direction)

A delta that does not typecheck does not enter. Four cards (306, 307, 308, 309) reached the lane that night without ever being compiled, and the desk found it afterwards, not the runner: with all four applied, `GorAVPlaybackCore` failed with 4 errors, all `does not conform to protocol 'Error'`.

Where the target cannot be typechecked in the desk's box - `GorAVMetalPresenter` is Metal and AppKit at file scope - the card states that boundary in its own text and carries no "compiled" claim (main, 08:37). Hiding the boundary is what lets a later reader believe the desk verified it.

First written into `QUEUE-1NS.md` (2026-12-12 08:27); recorded here so the rule list is one place.

## 65. The application-time base check refuses the card; it never re-bases it (main, 2026-12-12 08:35)

At application the push seat compares the base blob the card declares with the blob in the lane. A mismatch returns the card, and the card is re-cut against the blob the lane actually holds. Cutting blind and then changing the base afterwards empties the rule: the check exists to stop a patch landing on a file nobody measured.

It passed without a re-cut for the first time on card 2 - declared base blob matched, result sha matched, `?? 0` in source 0 (main, 08:37).

Source: main, 2026-12-12 08:35 and 08:37 +03.

## 66. For every new type the whole lane is compiled, not the card (main, 2026-12-12 08:37)

Cards compiled one at a time prove nothing together: if two cards touch one file, or define one type differently, the result is something no single card saw. Every time a card adds a type, the lane at that moment is compiled in one pass and the errors are counted.

Counting, so the next reader counts the same way: a check is a line beginning `PASS `, or the harness's own `ALL_CHECKS_PASS n=<count>`; a failure is a line beginning `FAIL`, anchored at the start, which is why expected negative-control rows print as `FLIP` instead. The first run of this rule, on lane `8f468176`, counted 534 checks - 112 from the nine `Tests/1ns-deltas` harnesses (COMMIT 13, DARK 10, LOAD 16, LOOK 12, SAMPLE 29, LEASE 7, FEED 15, REPLACE 10), 268 `PASS` lines from `race-witness-tests`, 154 from `timing-ledger-tests` - with `FAIL` 0 everywhere; the logs and `SUMMARY.txt` are in `bridge-rule66-8f468176.tar.gz`, delivered 2026-12-12 09:13.

This does not contradict rule 60: 60 says no artefact of that name exists in the gorav lane tree; this rule names the command, tree and log that produce the count.

Source: main, 2026-12-12 08:37 +03; run record 2026-12-12 09:13 +03.

## 67. Counting a `FAIL` counter means splitting the log first (main, 2026-12-12 09:57)

A `FAIL` count in a log depends on which section of the log it came from. Deliberate negative controls (`FLIP`, mutant runs, expected drops) can print with the same line prefix as real failures. Before counting, split the log at its markers and count each section inside itself. An unsplit `FAIL` counter produces both a false red and a false green.

The case that produced this rule, measured: `transport-vector-tests` printed 37 lines beginning `FAIL` and exited 0. Read as one section that is a contradiction - "the exit code lies" - and it was reported that way. The file is a mutation harness: before the `--- reference candidate ---` marker it runs seven mutants, and every one of them is supposed to fall, so those 37 lines are the negative control biting. After the marker: 0 `FAIL`, 19 `PASS`, rc 0.

So the marker is part of the evidence, not decoration: a log whose sections are not named cannot be counted, and a count quoted without its section is not a count.

Source: main, 2026-12-12 09:57 +03, from the `transport-vector-tests` run of the same night.

## 68. A base claim is a measurement, not a memory: fetch first, then cite the timestamp (desk, 2026-12-12 10:51, from the owner through main)

A sentence that names a base - `origin/main` is X, the tip is Y, the lane is Z - measures a moving ref, and it is true only at the moment it was read. Written from memory it is a guess wearing a hash.

So: before any sentence names a base, run `git fetch` and `git rev-parse origin/main`, and carry that command's output time next to the claim. Tonight the same mistake happened three times in three seats: a rules file read before a fetch (56 rules quoted when 60 had landed), a branch measured against `9133cfd9` when the tip was `7bf845d4` (a `0 1` that would have read `2 1`), and a lane tip quoted from an earlier round. Each one was corrected by somebody else's measurement, never by the writer's care.

A base claim without its timestamp is a hypothesis and is labelled as one.

And the measurement expires the moment the tip moves: if main advances between the measurement and the push, the branch is rebased onto the new tip and the base line is written as **the instant it was read**, never as the current state. Measured twice in one hour on 2026-12-12: `7bf845d4` read at 10:52, `ab6de9f9` at 10:55 - both readings correct, and the second one arrived while a commit was being prepared against the first.

Source: main, 2026-12-12 10:51 +03; the three cases are from the same night.

## 69. A hash names its kind, and a blob sha is read from the repo, never hashed from a download (desk, 2026-12-12 11:40, from the owner through main)

`f257ee4d` and `e96d93b8` were quoted in the same hour for the same file and looked like a contradiction. They are the same 91,489 bytes: the first is a **git blob sha1**, the second a **content sha256**. A hash written without its kind is not a measurement, it is a riddle for the next reader.

So every hash in a card, a report or a state cell carries its kind: `blob sha1` or `content sha256`, and for a file the size and line count beside it.

And a file's blob is **read**, not reconstructed: `git rev-parse <ref>:<path>` gives it directly, while downloading the content and hashing it mixes the transport into the measurement. This round produced exactly that failure: a print step appended a newline, nine files looked one byte short of shipped, a defect was diagnosed and then withdrawn - and for an hour the desk believed the export pipeline was corrupting files. The `jq -r` detail is a footnote; the rule is the direct read.

Source: main, 2026-12-12 11:40 +03; the case is this desk's own, the correction came from ops through main.

**A hash is never written without its function: `blob <sha1>` or `sha256 <hex>`, never bare "sha".** `git blob sha1` is what GitHub and `git hash-object` show - `sha1("blob <len>\0" + content)`. `content sha256` is what a plain `sha256sum` of the file gives. They are different numbers for the same bytes, and writing one under the other's name cost three separate investigations on 2026-12-12: the source pin, `index.html` at root versus the version directory, and the transcribe landing sheet. That sheet carried one column labelled "base blob" and filled it with content sha256, so every base looked wrong against `git hash-object` and all eleven patches were refused - and the refusal read as "the patches are wrong" when the column was. Measured both ways before the rule was written: the same five files give blob sha1 `84f9b9f1`, `4423490a`, `ca5ea3fd`, `76fd1682`, `b78d356c` and content sha256 `b2c897ac`, `9ddb50f1`, `4bc295ee`, `d74c4ec5`, `c834c3f1`. Both sets are right; only their names were wrong.

## 70. A lost toolchain is reinstalled by one recorded command, not by an hour of research (desk, 2026-12-12 11:50, from the owner through main)

The workspace box was reset at 11:47 and took the Swift toolchain, the repo clone, the page payloads and `/downloads` with it. Nothing local is permanent, so the thing that has to be permanent is the **instruction to rebuild it**.

The desk's toolchain, measured on Ubuntu 22.04 x86_64:

```
curl -sSL -o /tmp/swift603.tar.gz \
  https://download.swift.org/swift-6.0.3-release/ubuntu2204/swift-6.0.3-RELEASE/swift-6.0.3-RELEASE-ubuntu22.04.tar.gz
echo "09d0a53fbddf2878673dd12c1504e7143c788f195caec9f2329740946eba525c  /tmp/swift603.tar.gz" | sha256sum -c -
mkdir -p /tmp/swift && tar -xzf /tmp/swift603.tar.gz -C /tmp/swift
export PATH=/tmp/swift/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin:$PATH
swiftc --version   # Swift version 6.0.3 (swift-6.0.3-RELEASE)
```

Size 784,207,421 B; the download took 15 s on this host. `/opt` is not writable for this user, so the toolchain lives under `/tmp` and is expected to vanish with the box - which is exactly why this rule exists.

The same lesson covers the rest of the desk's local state: the page fetcher (`/tmp/pages/fetch.py`, 29 lines, the direct-HTTP route through the frame URL's `configuration`), the page timestamp file, and the repo clone. Each is one command to rebuild, and a round that rebuilds them is cheaper than a round that rediscovers them.

**The toolchain is also what makes a manifest checkable here, and that limit was declared without being tested.** A `Package.swift` edit asks two separate questions and they have two separate tools:

```
swift package dump-package > /tmp/dump.json; echo rc=$?      # structure: is it valid, how many targets, which names
python3 -c "import json;print([t['name'] for t in json.load(open('/tmp/dump.json'))['targets']])"
```

- **structure** - `dump-package` evaluates the manifest, here, with no Mac. Exit 0 plus the expected target list is the gate.
- **compile** - whether the types hold, only on the Mac.

Measured both ways on 2026-12-12: on the pre-fix manifest `dump-package` exits 1 and prints `Package.swift:252:10: error: static member 'executableTarget' cannot be used on instance of type 'Target'` - byte-identical to what the Mac's compile printed - and on the fixed manifest it exits 0 and lists all eight `deltas-*` targets. A bracket count is not this gate: `()` was 275/275 and `[]` 336/336 while the manifest was wrong, because **a count imitates structure**.

So every `Package.swift` edit is parsed here first (rc 0 and the expected target count) and only then sent to the Mac, and the Mac round is for the compile, not to learn whether the manifest is valid. And the wider lesson is the one this rule cost: **before declaring a limit, look for the tool that crosses it.** "A manifest change is only verifiable on the Mac" was written five minutes before `dump-package` disproved it - the tool was already installed.

Source: this desk's own reset, 2026-12-12 11:47; the owner's direction, 11:49.

## 71. A file name is a resource: check it before you cut, not after

Before a card is cut, every file name it introduces is run through `docs/bridge/precut-file-check.sh`. The script lists every packet that already carries that name and exits 1 when any does.

```
sh docs/bridge/precut-file-check.sh DisplaySize.swift VideoParams.swift
# TAKEN DisplaySize.swift
#   packets/dia-20261212-1130/in2-206/files
#   packets/dia-20261212-1241/in2-217/files
```

The reason is not tidiness. Two packets carrying one file name with different bytes means the later card silently overwrites the earlier one, and the earlier card's acceptance number (`n=12`) then describes a file that is no longer on main. The number stays in the record and stops being true - the worst shape a receipt can take.

This rule exists because the desk did it twice in one hour on 2026-12-12: `in2-206`/`in2-217` for `OBS-F03`/`OBS-F04` and `in2-207`/`in2-218` for `OBS-F05`. The cause was reading `BACKLOG-IN2TINCT.md`'s "held" line instead of the queue: a backlog says what was cut-ready the day it was written, and only the queue says what is cut now.

Source: ops's read-back of the 217 landing, 12:48; the owner's direction, 12:49.

## 72. Cut, recorded, in-product and taken are four states, and a card closes only when it is in the product

A card is **cut** when its packet exists, **recorded** when its commit is on the bridge's `origin/main`, **in-product** when the fix is in `goreda/gorav` (or `goreda/middots`) main, and **taken** when its return directory carries the lab's own `toolchain:` line (the same line `tools/check-return-evidence.py` gates on). The queue reports all four, never one number for the set.

Avoid the word "landed": it reads as "in the product" and it only ever meant "recorded in the bridge". On 2026-12-12 13:07 the three numbers were `recorded=20, in-product=0, taken=0`, and a queue that said "20 landed" would have been read as "20 fixes shipped".

The rule this replaces said "no new card will be cut for this lab until it produces a return again". That rule was incomplete rather than wrong: it assumed a card's value depends on the lab running it. `in2-217` refutes the assumption - the lab never took it, and the defect it fixes is on `main` at `ca0ab33d`. So the desk cuts, and the value chain is **card -> measurement -> main**; the lab is a bonus leg, not a required one.

What the rule still forbids: calling a cut card progress. `docs/bridge/taken-check.sh` prints `cut=N taken=M open-into-silence=K`, and a round that reports cards without that line is reporting the queue's length, not its work.

Source: the owner's direction, 2026-12-12 12:54; the measurement `cut=27 taken=0` at 12:52.

## 73. Every commit a record names says where it lives

A sha in a queue row, a report or a message carries one of three states, and the record says which:

- **`landed: <sha>`** - it is on a main that can be read back, and the read-back was done.
- **`delivered, not landed`** - it was sent to the seat that lands it and is on no main yet.
- **`unverifiable`** - its location is not known.

The rule exists because the desk wrote `c7d0b6a4` into a report as if it were a commit one could fetch, and it existed nowhere: the box that cut it was reset and the sha went with it. Four times tonight a record claimed a delivery and the thing was not on any main (`d89e1369`, the logbook's edition 2, `RECEIPT-TEMPLATE.md`, `c7d0b6a4`). **A delivery is an event; a landing is a fact**, and a record that only knows the event must say so in those words.

Source: the owner's direction, 2026-12-12 13:06.

## 74. The column header carries the question; an edit card's cell is empty, not zero

`in-product` asks one thing: **is the file this card INTRODUCES in the product repo?** The probe answers
a wider question - "does this path exist in `goreda/gorav`" - and for a card that *modifies* a shipped
file those two questions are not the same. Measured 2026-12-12 13:13: `in2-192:IdleReading.swift` and
`in2-202:HostTransform.swift` both probed `in-product`, and both files were shipped before those cards.
Presence there proves nothing, because the file was always there.

So the header, not a footnote, carries the question:

    | in-product (the file the card introduces) |

and the two cells mean different things:

- **`missing`** - measured: the introduced file is not in the product.
- **empty** - not applicable: the card edits a shipped file, so this column has no answer for it.

**An empty cell is not a zero.** `0` says "I measured and there is none"; a blank says "this row cannot
answer this question". Writing `0` over a set of edit cards is a number that looks measured and is not.

`docs/bridge/in-product-check.sh` enforces the split: `<card>:<path>:new` and `<card>:<path>:edit` are
different rows, an edit row never counts as in-product, and a missing kind is refused with rc 2 rather
than defaulted - a default would silently reintroduce the confusion this rule removes. It also probes a
control (`goreda/gorav` `Package.swift`) first, so a probe that cannot reach the product prints
`UNMEASURABLE` instead of a false `MISSING`.

Measured today, three new-file cards, all `missing`: `in2-217:DisplaySize.swift`,
`in2-207:VideoParams.swift`, `in2-214:LabMusicModeBinding.swift`. That is what `in-product = 0` means.

**A row name does not identify a table.** `QUEUE-IN2TINCT.md` holds six tables whose rows begin
`| in2-... |`, and the one at line 417 has a `Packet` column where a path in cell 5 is correct. Counting
"rows with a path in cell 5" across the file therefore mixes two meanings: a reader did exactly that on
2026-12-12 and reported three malformed rows that were the other table's packet paths, while a hand
count of the same file said 32 rows and 17 blanks where the machine count says 32 and 29. Both readers
were looking at real lines. `docs/bridge/queue-shape-check.py` scopes by header, validates 5 cells and
cell 5 in {blank, `missing`, `present`}, and prints every other table that has `in2-` rows with the
meaning of its 5th column, so the difference is answered by the tool instead of re-argued.

## 75. A check that runs after delivery is a report, not a check

`queue-shape-check.py` was written at 13:19 and the very next cut, at 13:25, wrote the new row with four
cells instead of five and left trailing whitespace on it. The check was right; it was simply not in the
routine, so the first reader to see the red was somebody else, in another repo, after the patch had been
delivered. **A control that never fires on your own work is not yet a control** - and the fix is not to
fix the row, it is to put the control in the step that produces rows.

`docs/bridge/precut.sh` is that step. Run it from the repo root **before** the cut commit:

    sh docs/bridge/precut.sh in2-222:NewFile.swift

It runs, in this order: the queue's table shape (`queue-shape-check.py`), trailing whitespace in the
queue, free file names (rule 71, `precut-file-check.sh`), and the recorded/taken counts (rule 72,
`taken-check.sh`). Anything red prints `PRECUT RED - do not cut` and exits non-zero; green prints
`PRECUT GREEN`.

The rule for the desk: **no cut commit without `PRECUT GREEN` in the same run.** Quoting the output in
the report is what makes it checkable; saying "I ran it" is not.

## 76. A green inherited from another card is not a green

Two cards can land on the same field - `in2-221` and `in2-223` both ask for an origin on
`MeasurementMirror` - and then the second card's check goes green because the first card changed the tree.
That green proves nothing about the second card: **it could not go red on its own base**, exactly like a
test that never fires. The day's rule is the same one in a new place - a check that cannot turn red is not
evidence.

So for any check that another card's change could satisfy:

1. **re-verify on the tree the previous card landed in**, not on the base the card was cut against, and
2. show that the check **turns red again when this card's own change is reverted**. If it does not, the check
   is reported as **`inherited`**, not as a green - and an inherited check is not counted in the card's
   acceptance.

The vocabulary is decided once, by the sharper card: the field is `user` / `factory` (from `in2-223`), not
"where it came from" (`in2-221`'s looser phrasing). One field, one name.

## 77. Before you say "it does not exist", write down which ref you looked in

A search that returns nothing answers a narrower question than the one being asked, and the narrow answer
gets written down as the wide one. On 2026-12-12 this happened three times in one afternoon, in both
directions:

- `MagnetBrowser.swift` was called absent from `goreda/gorav` after a default-branch search. True for that
  branch; the app tree is `goreda/instinct` @ `mac-source-sync-20261103`, `archive/gor/`.
- `PPController-Crop.swift` was called a file that does not exist, because the default branch's `archive/gor/`
  has the crop mechanism inside `PPController.swift`. The delivery branch has the file, 2,889 lines.
- `scripts/check-target-sources.py` was called invented, then a scratch artifact, then "not at that path". It
  is real and lives on `lane/gorav/target-sources-gate` (8,664 B, 216 lines, sha256 `d2a6ee3a`); it is simply
  not on `main` yet.

The rule:

1. **Name the ref before the search.** A branch, a tag or a sha - not "the repo". A default-branch code
   search covers one ref, and `get-file-content --ref` covers exactly the ref you pass.
2. **The sentence carries its scope.** "Not in `<repo>` @ `<ref>`" is a measurement. "Does not exist" is a
   claim about every ref in every repo, and no search here establishes that. If you did not check the other
   refs, the sentence says which one you checked.
3. **A zero from a tool is a zero for that tool's scope.** Code search covers repositories; it does not cover
   scratch files, delivery snapshots or lanes. Reading a repo-wide zero as a universal zero is how a real
   tool got called invented.
4. **A path in a record is a promise about where something lives.** If the thing lives on a lane that has not
   landed, say so in the same line - "on `lane/gorav/target-sources-gate`, not yet on `main`" - because the
   next reader will look in `main` and find nothing.

## 78. A file is named by (ref, sha256, git blob, lines) - four fields, each labelled

Two people measured the same two Lua files at the same ref on 2026-12-12 and reported **different hashes with
identical line counts**. Nothing had diverged. They were reporting **different hash functions of the same
bytes**:

| file (`goreda/instinct`, `archive/gor/Resources/vendor/mpv/scripts/`) | ref | lines | sha256 | git blob |
| --- | --- | --- | --- | --- |
| `photon-grain.lua` | `mac-source-sync-20261103` | 2,518 | `77b9709d678f4ebed700f566f7c82107f9e9f03e775a112298c87e491a012a91` | `99f15cc05bf31ad940f186be576df23525cdb117` |
| `photon-grain.lua` | `8a861e1f` | 2,510 | `f8682a6c1cb3c8db83064bb773e5e1494ff0678ac8e091148494ae0547b625c1` | `a07a2da5fa954c6b28ce117699a65a9a5175a015` |
| `photon-hud.lua` | `mac-source-sync-20261103` | 905 | `2752d3b0d4df51c0a8d916631f85fd4f176574f7365c49a24c1bd1731b0e6418` | `0d4972687aa0bad2f7d389296cc0eb923431ef72` |
| `photon-hud.lua` | `8a861e1f` | 896 | `25944da8bfe311a2e2aed772d1e3e02c0d585c4981a9101fde1043362c4145af` | `175b27cbb4c438c86d29e743376dc31de3c1c235` |

The rule:

1. **Write all four, each labelled**: the **ref** it was read at, the **sha256**, the **git blob**, and the
   **line count**. The four together identify a file; any one alone is partial, and a line count alone is not
   an identity at all.
2. **sha256 and git blob are two hashes of one file.** Neither substitutes for the other, and **they are
   never compared to each other**. `77b9709d` and `99f15cc0` are the same bytes; so are `2752d3b0` and
   `0d497268`. A "divergence" between two measurements is not a finding until both sides name the same hash
   function.
3. **Say which hash it is.** A hash without its kind cannot be checked against anything (rule 69).
4. **Reading it back**: `jq -r '.content'` appends a newline, so the bytes that hash to the blob are the
   content with that newline removed - trim, then `git hash-object --stdin`. Hashing the raw jq output
   produces the hash of a file that does not exist.

**And this was the day's most expensive single confusion.** The whole class - "repo sha" vs "content sha256" -
is one mistake wearing different clothes, and every instance today was that same mistake:

- `Viewport/CropDetector.swift`: sha256 `797a4eb1...` and git blob `78e2a28a...` are the same file. One round
  of the day treated the tsv's sha256 column and a blob as two different states of the tree.
- `Controller/PPController-Crop.swift` @ `mac-source-sync-20261103`: sha256 `badfd3be...`, git blob
  `06ee4483...`, 2,889 lines. Again one file, two hashes.
- The two Lua files above, where it looked like the merge target and the product tree had drifted with no
  line changing.

So the naming rule is not bookkeeping: **a hash without its function is the reason three separate "findings"
turned out to be arithmetic.**

Measured today at `goreda/gorav` @ `7e9446b5`, four fields each: `MetalPresenter.swift` 1,522 lines /
sha256 `a2adba08...` / blob `3477b7f5...`; `PhotonGrainRuntime.swift` 194 / `37ee77bd...` / `864ecb15...`;
`LiveControlActuator.swift` 264 / `aeb444e8...` / `34d645a7...`; `LookParameters.swift` 355 / `466f5f0f...` /
`7dc5ab3c...`; `PhotonPresenterProducer.swift` 151 / `aba35db3...` / `535bad14...`.

## 79. A count is never taken from a truncated output

A `head`, a `tail`, a `LIMIT`, a pager or a terminal cut is a window, not a total. A window that ends
mid-list still prints a number of lines, and that number looks exactly like a count. Two counts written
on 2026-12-12 came out of that window and both were wrong: "14 returns carry `RUN-PROVEN`" was a
`grep -rl ... | head -20` whose truncation was reported as a total (the measured number is 18 card
directories), and "none of the 29 never-run rows carries `RUN-PROVEN`" was a scan that never looked at
`DESK-NOTE.txt` (nine of them did).

1. **A truncated command is never the source of a number.** Count with `wc -l`, `grep -c`, a script that
   prints `len(...)`, or not at all. If a listing is truncated, the count is `unknown`, and that word goes
   in the sentence.
2. **Say how the number was produced.** "18, `grep -rl 'RUN-PROVEN' returns/ | wc -l`" can be re-run and
   checked. "18" cannot.
3. **A count that decides a label is re-derived from the whole set, not from the sample that fit on the
   screen.** The label and the count fall together; when the count is a window, the label is a guess.
4. **The same rule applies to a search, not only to a listing.** A scan that misses one file type
   (`DESK-NOTE.txt` here) is a window too, and it fails the same way: it returns a confident zero.

## 80. Aliveness is measured at the file the thing writes to

"Is it still running" is not answered by looking at one file, a todo, or a counter you remember. A
working process that stopped writing where you are looking is indistinguishable from a dead one, and
the two need opposite responses. On 2026-12-12 the desk read as silent for five hours because the todo
carried no update; the work was in the repository the whole time.

1. **Name the file before you judge the liveness.** The queue's round header, the bridge log, the
   inbox, the ledger - a thing is alive at the file it writes, and quiet elsewhere proves nothing.
2. **A counter that exists in two places is two counters.** `QUEUE-1NS.md`'s `## Round N` and the
   `bridge log N` in commit subjects are not one series: on 2026-12-12 the queue was at 385 and the
   bridge-log label at 329, and only four commits carried a bridge-log number at all. Pick the one
   that is a record (dated, one per round, stable id) and say which one it is.
3. **Read the format, not the format you expected.** Thirteen of `QUEUE-1NS.md`'s round headers are
   written `## Round N (date):` and a hundred and one `## Round N, date +03:`. A pattern that matches
   one of the two reports the other as absent - and reports a maximum that is not the maximum.
4. **Say which clock.** A commit timestamp is wall clock at commit time; a process's elapsed time is
   not. "Nothing for five hours" needs the clock named beside it.

## 81. A card is only cut when its packet can stand alone

The lab that receives a card cannot read the product tree; it has the packet and the public record. A card whose acceptance turns on a fact that lives only in the tree - a target's membership, a dependency edge, a manifest line - is not a hard card, it is an uncut one. On 2026-12-14 `1ns-320` was cut with `Sources/GorAVPlaybackCore/SubtitleMarginBox.swift` as its new file because the export's own header named that module, while the types that file needs are defined in another module which the first does not depend on. The lab refused the card as unverifiable and was right: it was withdrawn and recut as `1ns-320v2`.

1. **The packet carries every byte the lab needs to write and check the file.** Base files, the check, and the pinned digests. If the lab would have to fetch a file to understand the card, the packet is missing that file.
2. **No acceptance depends on a fact that lives only in the product tree.** State the rule the card binds - a member of the module that defines the type, named in that module's build manifest - and not the structure that happens to satisfy it today.
3. **A module line is read from the manifest, not from a header.** A header says what a file is about; only the manifest says which target compiles it. Here the two disagreed, and the header won because it was in the packet.
4. **A joint compile is not target evidence.** Two files compiled together prove the types fit, not that the product's build sees them as one module. Name which of the two was measured, every time.

## 82. A block item becomes a queue row in the same round, or is refused with a reason

A block arrives as prose. Nothing in this desk's record turned that prose into a work item, so on 2026-12-14 an item first asked at 01:20 was still not cut at 18:21 - not because the queue was full and not because a card was blocked, but because no row and no card existed at all: `1ns-321` appeared zero times in this repository until the round that cut it. The seventeen-hour delay was a gap with no owner, not a lapse by anyone.

1. **Same round, one of two outcomes.** Every block item either gets a `docs/CROUPIER.tsv` row in the round that reads the block, or a written refusal naming why it is not a card. There is no third state: an item does not sit on a shelf because the step of turning it into work had no owner.
2. **One number per round: "block items with no queue row: N", target 0.** If N is above zero the round line names them.
3. **`docs/CROUPIER.tsv` is the single source for counts.** A figure like "20 open cards" is read there and written with both numbers - rows and distinct cards, 2,843 rows / 545 cards on 2026-12-14. An inbox count is not that figure and must not carry its name; on 2026-12-14 two different definitions shared one name and the inbox one was wrong.

This is the flow-shaped member of the "a check that cannot see something reports it as passed" family: a block item that never became a work item still looked handled.

**Added 2026-12-20 (main): the count carries its age.** A bare "N cards have no DISPATCH row" is not a work figure. The desk
reports it in three buckets, counted from the packet directory's own date - today, the last three days, older - and counts
packet-shaped directories only: a directory that carries `SPEC.md`, `TASK.md`, `CARD.md`, `MANIFEST.tsv` or `run.sh`. A
directory that carries none of those is a tool or an export and is not a card, whatever its name says.

The desk's first count on 2026-12-20 was 97 and it was wrong for exactly that reason: 93 of the 97 were block-named
directories from earlier rounds that carry no card at all. The same command with the structural filter returns **4** at
`03c70a5c`, and the four are listed in the round report with their dates.

A card that is older than three days and still has no DISPATCH row is **dead stock** and is counted separately from the
live figure, so that the number a reader acts on is the one with work behind it.

**A closed card stops counting.** A card whose queue row carries `DROPPED`, `CLOSED`, `NOT A CARD` or `SUPERSEDED` with its
reason is answered, not outstanding, and leaves the figure even though it still has no DISPATCH row - the reason is the
answer, and a count that keeps asking the question after it is answered is the same defect as a row that never says whether
a card was sent. At `5d72326e` the five rowless packet dirs are four closed cards and one new card awaiting dispatch.

## 83. An id is free only when the returns tree is free too

On 2026-12-15 the desk cut `in2-7` for the demuxer admission table, looked for the id in the packet tree and in the queue's card-state table, found neither, and wrote `no returns/in2-7` in the lane row. The lab answered with a filing collision: `returns/in2-7/` had held the 7 December GorAV FaceHold return since that card. The id was in use, the row was false when it was written, and the lab had to invent a dated identity so as not to overwrite a return that was not ours to touch.

1. **Three places, not two.** Before an id is used, check `packets/*/<id>`, the queue's card-state table, and `returns/<id>/`. A card that never got a queue row still has a return directory if it was ever returned.
2. **A "none" about a path is a measurement.** Writing `no returns/<id>` means running `git ls-tree -r --name-only origin/main -- returns/<id>/` and quoting what it printed. An empty result from a command nobody ran is a guess wearing a fact's clothes.
3. **A reused id is named at the cut.** When a block hands over an id already in use, the card says which card it is and the lane row carries both. The second card never inherits the first card's return path.

## 84. A ledger row names the commit the bridge serves, not the desk's local commit

On 2026-12-16 the lab asked which revision of the `1ns-324` packet was meant: both ledgers named `ae854490` and the bridge served `2a94d5fd`. They were the same card. `ae854490` was the desk's own commit in the patch it handed over - the desk cannot push, so the croupier re-commits every patch under its own sha, and a ref only the desk's clone holds is a ref the lab cannot verify. The lab stopped and asked instead of adopting what it found, which is the behaviour this rule wants.

1. **The ledger names the served commit.** `docs/CROUPIER.tsv`'s `source repo@sha` and `docs/DISPATCH.tsv`'s `packet_commit` carry the commit that exists on the served branch, never the commit from the desk's patch.
2. **The row is verified against the served ref before it is written.** The check is a command on the served branch - the file is present at that ref, and its bytes are the bytes the row describes - and it is quoted with the row rather than assumed.
3. **When the served sha is not known at write time, the row says so.** A stated placeholder is honest; a desk-local sha presented as the pin is not. Name the sha the row waits on and who writes it.

## 85. A decision line names who decided, and "owner" needs the owner's own record

On 2026-12-16 the desk wrote "Ruled by the owner at 07:50 +03" against a ruling the acting architect had made, at an hour the owner was asleep. The ruling was real and the row it governed was right; the attribution was not. A decision written in the owner's voice is permanent, and it teaches whoever reads it later that the owner decided something he never saw.

1. **"Owner" only with the owner's record.** The word appears in a decision line only when a record from the owner's own channel carries the decision - his message, his block, his note. Absent that record, the line names whoever decided.
2. **The acting architect is named as such.** A ruling made on the owner's behalf reads "goreda's acting architect", never "the owner" and never a bare "main".
3. **A time is the time of the decision, not of the writing.** If the ruling arrived at 07:50 and the line was typed at 09:10, the line carries 07:50 and says whose clock it is.

4. **A record on the owner's channel is not proof he decided.** The channel carries both directions: on 2026-12-12, 12:22 to 12:47, the messages there are the assistant reporting corrections to him, not him ruling. A record on the channel settles that something was said; it settles who decided only when the record is in his own words.

**Scope, 2026-12-16.** Lines written before this date do not hold the distinction between the owner and the acting architect. Where such a line cites no record, its attribution is unverified, not corrected, and it is not to be cited as the owner's decision. They stay as written: rewriting a record the desk cannot verify damages the record more than a wrong attribution does. Eighteen sites were audited on 2026-12-16 and left in place by the acting architect's ruling of that morning; the single line from the night of 2026-12-16 is corrected, because the acting architect confirmed the order as his own.

## 86. A verdict that compares two lists asks for the lists, not only their counts

On 2026-12-19 the `in2-1101` card asked whether the warning budget prints the list it counted. Its verdict
line carried `real_unaccepted=1 printed_unaccepted=1` and both numbers were right; the lab's return
(H-1007) added what the numbers could not say - the counted entry and the printed entry were different
entries. Two counts can be equal while the sets behind them share nothing, and a card whose whole question
is "are these the same list" must not be answerable with two integers.

1. **When the question is identity, the answer is the sets.** A card that asks whether two lists agree
   asks for the rows of both, compared as sets, with the difference named. Counts may accompany the sets;
   they do not replace them.
2. **A count says what it counts.** `checks=21 cases=5` is two facts and both are written; a single `n=10`
   that is neither is a claim about nothing.
3. **An observation line says what kind it is.** Every line a card asks for is labelled `engine trace` or
   `lexical`. Dictionary order, alphabetical order, a property of the text: none of those is a trace of the
   engine's behaviour, and a reader must not have to guess which one they are holding.
4. **The card's prose is checked against its payload.** A sentence that says a file holds `5` when the file
   holds `68` is a defect of the card, found by comparing the sentence to the bytes before the cut, not
   after the lab has run it.

## 87. A bridge snapshot is not the record; a card input is the repo of record's byte

On 2026-12-19 a card was nearly cut from a stale copy. `DemuxerPolicy.swift` existed on the bridge in two
revisions with the same header: `a056bae2` (92 lines, 5,845 B), which is the byte in both `goreda/gorav` main and
`goreda/instinct`'s delivery tree, and `d90229e6` (83 lines, 5,074 B), which exists only in bridge snapshots,
`snapshots/LATEST`, `snapshots/main-bytes` and `cand-in2-238` among eight copies. The difference is in the body:
one rejects a multi-audio file outright, the other admits it by checking the first audio stream's codec. Both
headers say they are not the pinned r1 member, so the header cannot choose between them, and the snapshot a path
happens to sit under cannot either.

1. **The byte comes from the repo of record.** A file used as a card input is read from `goreda/gorav` or
   `goreda/instinct` at a named commit, or from a delivery tree whose sha matches that repo.
2. **Every bridge file is checked before it is used.** For any file taken out of the bridge, the sha is compared
   with the repo of record first. If the two do not match, the file is not a card input, whatever its path says
   and whatever its header claims.
3. **Snapshots are evidence of what the bridge held, not of what the product is.** A snapshot path answers "what
   did the bridge carry then", never "what is the source now", and a card that pins a snapshot byte states which
   it is doing.
4. **A conflict is named, not resolved by preference.** When two revisions of one file are both on the bridge, the
   card waits for the owner of the line to say which is valid, and the report names both shas, both sizes and the
   body difference. Picking the newer one, the larger one or the one under `LATEST` is a guess wearing a rule's
   clothes.

## 88. A threshold constant carries the space it was chosen in

On 2026-12-19 our own sweep compared a font-unit area against a px squared constant: it measured in font units
(chord 57.01, area 81) and tested the area against 160, a number chosen in source px squared. The same 59 spans
read 3 above the threshold in px squared and 50 in font-unit squared, because one px is 32 font units and one
px squared is 1024 font-unit squared. Nobody could see it afterwards, because nothing in the code said which
space 160 lived in.

1. **A threshold constant carries its unit.** `160` is not a threshold; `160 px2, at a 64 px em` is. A
   constant whose unit is not written down is not a constant yet.
2. **A threshold constant is written in the space it was chosen in, and applied only in that space.** Both
   sides of the comparison are normalised to it before it is applied: an area measured in font-unit squared is
   divided by 1024 before it meets a px squared threshold, and a threshold stated in px squared is multiplied by
   1024 before it meets a font-unit area.
3. **The evidence travels with the rule.** The same 59 spans, measured both ways: 3 above the threshold in px
   squared, 50 above it in font-unit squared. A rule about units that carries no such line is a rule nobody can
   check.
4. **A negative result is a result.** The same card closed with the proxy not separating IoU gain from loss at
   either derivation cap, so 160 fell as a rule and stayed only as a comparison value. A measurement that kills
   its own threshold is worth more than one that confirms it.

## 89. An entry list is read from a fresh frame, never from a cached render

On 2026-12-19 the in2 continuation was read twice inside the same minute. The first read, a 5,000-character text
slice, reported H-1012 as the newest entry; the page's DOM held H-1017, five entries newer, and the read had
been served from a stale render. The second read, on a fresh lease and frame, listed H-1017 first and H-0998
last in document order.

1. **The entry list is read from a fresh frame.** Not from a text slice of whatever render the lease happens to
   hold, and not from a cached copy of the page.
2. **The order is checked, not assumed.** Read the ids in document order and confirm the highest id is the first
   entry before reporting any entry as newest. A slice that starts at the page header and stops at an old id is a
   stale render, not a short page.
3. **A stale render is reported as a read that failed.** It is not "no change": the count moved and the read did
   not see it.

## 90. `placed.tsv` is croupier's file, and a cut carries no hunk of it

On 2026-12-19 a cut put its own row into `docs/feed/placed.tsv`. Croupier owns that file, wrote the row itself,
and the desk's hunk had to be repointed away. The card still has to name its own placed row, because a reader
walks the card to the bytes through it; it names the row, it does not write it.

1. **A cut carries no `placed.tsv` hunk.** The row is croupier's, written in its own commit.
2. **The card names the row it will have.** Packet path, cut timestamp, the manifest sha the row will carry, and
   the commits around it, so the link can be checked the moment the row exists.
3. **A placed row is checked by content.** The row's `post_sha256` is compared with the packet's `MANIFEST.tsv`
   sha, not with the sha a patch claimed.

## 91. A lab's return is counted where it arrives, and an unknown is written as unknown

On 2026-12-19 the desk reported "1ns: two pins, no return" while the 1ns side had returned seven cards that day.
The returns did not arrive on the 1ns page, which carries only that side's own entries; they arrived through main.
A count built on the wrong source is not a low count, it is a wrong one, and a re-send rule run on it sends a GO
line to a lab that has already answered.

1. **A return is counted where it arrives.** The 1ns page carries 1ns's entries; the 1ns returns reach the desk
   through main. Count them there.
2. **An unknown is written as unknown.** When the desk has no record of a return, the line says `bilinmiyor` and
   names the pin. It never says "no return".
3. **No GO repeat comes out of an unknown.** A re-send needs a return that is known to be missing, named by card,
   not a gap in the desk's own record.

## 92. A digest is measured before it is written, and a pin is copied whole

On 2026-12-19 a landed card carried a 41-character pin: a 40-character commit sha with a stray character in it,
written by hand into a link table. Nothing checked it, so nothing failed, and the defect surfaced as a link that
resolved to nothing. A truncated digest does not look wrong; it looks like a digest.

1. **Every digest is measured before it is written.** The value comes from a command's output over the file it
   names, never from a message, a memory or an earlier draft.
2. **Only 40 or 64 characters are accepted.** A 40-character value is a git object id, a 64-character value is a
   sha256; anything else is a defect, and the packet's own check refuses it.
3. **A pin is copied from the file that states it, never assembled from parts.** A prefix plus a remembered tail
   is not a pin, and a pin built that way cannot be checked by the reader who trusts it.

## 93. A product card goes to a lab

Replaced 2026-12-19 22:40 on the owner's instruction, relayed by main. The earlier text of this rule sent a
product-source test to neither lab and said a product card was a gor-lane card; the owner's instruction is the
opposite and the instruction outranks the rule, so the rule is rewritten here rather than argued with.

A product card goes to a lab. The labs do not cut product code: they cut the card's question and return measurement
and evidence. A product-code change always lands through `goreda/instinct`, with architect review. Rule 105 forbids
the synthetic card outright, so nothing here may be read as allowing one.

1. **What a lab returns.** A measurement and its evidence, against the question the card asks. The change itself is
   not the lab's, and a card never asks a lab to land one.
2. **Where a change lands.** Through `goreda/instinct`, with the architect's review. The pins a card carries are read
   off that tree by the architect, because the desk cannot read it.
3. **A decline for shape is still a return of sorts, and the table stays the desk's asset.** A card declined because
   its shape was wrong does not get re-cut for the same lab unchanged; what it carried becomes a desk asset.
4. **No pins, no card.** A row that cannot be pinned stays `NEEDS-PIN` in the lab's queue and is reported to main
   as a missing pin, with the question it would ask and the site it would need. Rule 105 forbids the synthetic card
   that the earlier wording of this rule allowed, and the four cut on 2026-12-19 leave the tree with this rule.

**Superseded where a complete packet is supplied (block 2499, 2026-12-19 23:24, relayed by the owner).** When a
card carries the whole job as one packet, with the full base sha, the exact files to touch and their caller and
callee, the tests, the success command and its expected line, and what must not break, this rule no longer routes
the card: in2 writes the patch, 1ns reviews and writes the tests, goreda integrates. The rule stays on the page for
the shape it still governs, a card that carries a fragment and no base.

## 94. Two IoU numbers are only comparable when their fill rules match

On 2026-12-19 the desk compared its ring IoU against the kni lane's and found the corpora were not the same
thing, which was caught before a card was spent. Underneath that sat a second difference the lane named: it fills
nonzero, because even-odd zeroes a self-intersecting path and reads the glyph as broken, and this desk fills
even-odd. Two IoU columns produced under different fill rules are not the same measurement, and a table that puts
them side by side without saying which rule produced each column invites a reader to compare numbers that cannot
be compared.

1. **Every IoU column names its fill rule.** Nonzero or even-odd, in the column header or in a line directly
   under it, per side if the sides differ.
2. **A cross-side comparison states the corpus too.** Same fill rule on different corpora is still two
   measurements; the corpus line is what makes the pair meaningful.
3. **A difference in ruler is a finding, not a defect.** When two rulers disagree, the desk records which ruler
   produced which number and why they diverge, and does not restate one in the other's terms.

## 95. The desk produces patches; landing is not its job

On 2026-12-19 four desk patches sat on `origin/main`'s base for ninety minutes and main asked why the desk's own
queue was not moving. Measured, `git push --dry-run origin HEAD:refs/heads/desk-probe` from this seat returns
`fatal: could not read Username for 'https://github.com': No such device or address`. The desk can fetch; it cannot
push. A patch is a delivery, not a landing, and a path in the desk's own filesystem is not a delivery either.

1. **Every artifact ships as a patch to main.** A file written in the desk's working tree reaches the bridge only
   when main applies it, so the patch itself is the thing that is handed over, not a path to it.
2. **A landing claim is made by content, afterwards.** The files exist on `origin/main`, the packet's MANIFEST
   verifies row by row, and the commit is named. Until then the line says "sent", never "landed".
3. **"The desk can push" is not a fact about this seat.** The 2026-12-12 note that said so described a clone
   boundary, not a credential, and it was read for two days as if the desk could write to the remote.

## 96. A lab's return lands in i2i or the group channel, not on the desk's page

On 2026-12-19 the desk sent a second GO line for `1ns-ring-iou-bold-01` at 19:36 because its page read showed no
new entry. The lab had returned the card at 17:23:43, three minutes after it was placed, as
(private peer message, 2026-12-19) in the group channel, with an 18-row TSV that the i2i side had already
verified and acknowledged. The return was two hours and thirteen minutes old when the desk repeated the GO.

1. **Before writing that a return has not arrived, ask i2i and search the peer record.** The page the desk reads
   carries the lab's own entries; a return arrives as an `agent_peer` message in the group channel. A page read
   cannot see it, so a page read cannot support "no return".
2. **A repeat GO needs a return that is known to be missing, from the peer record.** Rule 91 already said this;
   this is where the record is.
3. **A repeat sent because the desk looked in the wrong place is a desk error.** It is recorded as one, named with
   the message id of the return that was there all along, and it is not counted against the lab.
4. **A return marked private is not filed to the public bridge.** The bytes stay where they were sent, and no byte
   copy is requested or published. `goreda/bridge` is public, so filing the body would move it to an audience its
   sender did not choose.
5. **A private return's public closure carries no message id either.** Date, time and state are enough. An id is an
   identity, and in a public file it is a reference the return did not ask for, even when the id alone publishes
   nothing. Closures written after 2026-12-19 follow this; the ones already landed are left as they are, because
   rewriting a public record to remove a reference changes history in place.

## 97. A card is cut when croupier's placement row exists, not when the patch is made

On 2026-12-19 the desk reported two in2 cards as cut at 21:13 with their packet paths and MANIFEST digests. At
21:18 croupier measured `packets/dia-20261219-2150` and `packets/dia-20261219-2205`: no such directories, zero
ledger rows, on no branch. The patch existed in the desk's own filesystem and had been handed to main, but the
bridge carried nothing, so the lab looked for its dispatch record and correctly found none.

1. **"Cut" means the placement row exists.** The packet is on `origin/main`, croupier's ledger row is present with
   its commit and `post_sha256`, and the desk has read that row. Before then the card is "drafted" or "handed to
   main", never "cut", and never "sent to the lab".
2. **A patch is not a placement.** Rule 95 says the desk cannot push; this is the other half. The desk cannot place
   either, so a card's status comes from croupier's row and not from a file in the desk's own tree.
3. **A lab that cannot find the dispatch record is right to wait.** When a lab says it cannot see a card, the desk
   checks the ledger before it answers, and the answer names the row or says the card is not placed.

## 99. A card names who is accountable, never who is authorised

On 2026-12-19 in2 read a card header that said "Owner of the export render path: ..." as an authority claim, as
if the card were conferring the account owner's permission. The card meant nothing of the kind; the word did the
work. A card is work, not a warrant.

1. **No card carries an `Owner` field.** The header names an accountable person: `Accountable: <name> (lane lead,
   relayed by main)`. Accountability says who answers for the change, not who may make it.
2. **No card carries an authorisation sentence.** "You are authorised", "permission is granted", "on behalf of the
   account" and their neighbours are out. Authority reaches a lab from the user through main, never from the paper
   the card is printed on.
3. **`tools/check-card-headers.py` refuses both.** It prints one line per finding (`OWNER_FIELD`,
   `AUTHORITY_CLAIM`) and exits non-zero, and `tools/test-check-card-headers.py` proves the refusal on three
   fixtures. Cards already on the bridge keep their text: history is not rewritten in place.

## 100. A card takes numbers from a recorded line, never the line itself

On 2026-12-19 two cards were placed with the owner's real plan line inside them: a media file name, a `/Users/`
capture path and a session id, on a bridge that is public. The cards were withdrawn the same evening. The numbers
in them were the point; the line was not.

1. **A card may quote a number, never a line.** `readback=16.6` is a number. The detail string it came from is the
   owner's machine, the owner's media and the owner's session.
2. **A plan line in a card is synthetic, with the same fields.** Same field names, same shapes, invented values,
   and the card says the values are synthetic. Where a real figure is needed, the number travels and the line
   stays home.
3. **No home path, no media name, no session id.** `/Users/`, a release tag, a file extension in a media name, or
   a `YYYYMMDD-HHMMSS` session id in a card stops the cut.
4. **`tools/check-card-privacy.py` runs before every cut.** It locates a private value and never quotes it: one line per
   finding carries the file, the line, the kind and the length of what it found, and never the value itself, because a finding
   printed into a log is the leak the gate exists to refuse. It refuses `HOME_PATH`, `SESSION_ID`, `SESSION_FIELD`,
   `MEDIA_TAG` and `MEDIA_FILE` with one line per finding, and `tools/test-check-card-privacy.py` proves the
   refusal on four fixtures. Cards already on the bridge keep their text; the ones that carried a line were
   withdrawn, not rewritten.

## 101. The bridge carries product material, never personal data

On 2026-12-19 two cards reached the public bridge with the owner's real plan line inside them, and a third with a
session id in its text. The owner's model, given the same evening and corrected the same night: the bridge stays
public and may carry product source (the owner's 123a decision, and `snapshots/` and `native/` hold it today), but
no personal data travels through it.

1. **Product source may stay.** A product tree on this bridge is allowed, and rule 93 still keeps product-source
   *cards* out of the labs' hands; the two rules are about different things.
2. **Personal data may not.** A real home directory, a session id, a media file name or a user name does not
   appear in a card, a doc, a filed return, an inbox line, a product-source file or a commit message.
3. **Two gates before a push, and four surfaces behind them.** `tools/check-card-privacy.py` for the packets
   being placed, and `tools/check-bridge-privacy.py` for the tree. The tree gate reads every tracked file and
   every commit message by default; there is no unscanned surface.

   | surface | real home dir | session id | release tag | resolution word, media file name |
   | --- | --- | --- | --- | --- |
   | authored record (card, doc, return, receipt, inbox line) | FAIL | FAIL | FAIL | WARN |
   | product source (code, test, fixture, imported tree) | FAIL | FAIL | WARN | WARN |
   | commit message | FAIL | FAIL | WARN | WARN |

   A pattern cannot tell a synthetic fixture name (`clip-bbb-10s.mov`) or the product's own word (`1080p`) from
   the owner's media, so only the release tag blocks; making the rest `FAIL` would hand the gate a judgement that
   belongs to a person.

   A `FAIL` stops the push and a `WARN` is printed.
4. **A home directory is judged by its name.** `/Users/builder`, `/Users/x`, `/Users/person`, `/Users/runner` and
   the rest of the placeholder list in the gate are what a script or a fixture writes instead of a name; every
   other name is a `FAIL` on every surface. A bare date-time stamp is not a session id: only the player/session
   form blocks, and the anonymised `20260101-000000-0000` passes.
5. **Masking happens at the source.** A recorded line is tokenised before it leaves the private box; the numbers
   survive, the path, the session and the media name do not.
6. **The model is written down.** `docs/bridge/SECURITY.md` is the model itself, in six short sections, and a card
   that cannot say its input is synthetic does not go out.

## 102. A product card names its pin, or it is not a product card

On 2026-12-19 the cut rule changed: a card that claims a product change has to name the target file, the exact
lines and the caller, and the architect supplies that pin. The desk does not guess an entry point.

1. **A product card carries the pin.** `product_repo`, `ref`, the file with its line range, and the caller with its
   file and line. A card missing any of them is not a product card.
2. **The pin carries the bytes.** The card states the file's line count, byte size and sha256 as landed, so a lab
   can check that it read the bytes the architect read.
3. **No pin, no card.** A card the architect cannot pin is not cut and does not go out in any other shape: it is
   reported back as a missing pin, with the file and the question the pin was needed for. Rule 105 forbids the
   synthetic card this item used to allow.
4. **A waiting card is not a placed card.** "The entry point is not in the packet; the architect pins it" means the
   card waits. The pin arrives in the same cut or the card does not go.
5. **Worked example, 2026-12-19.** in2-receipt-videotoolbox-01 asked for a build change. The pin showed the change
   was already at tip (`archive/gor/tools/build-export-provider-macos.sh`, 54 lines / 6,977 B / sha256 b918c4f5...,
   lines 44-47 with `--enable-videotoolbox --enable-encoder=hevc_videotoolbox` on line 44, caller
   `archive/gor/tools/ensure-export-provider.sh:11` and `:15`, provider key `b918c4f57fda6cb5`), so the card was
   re-cut as a receipt card and claims no product change.

## 103. A Mac command names the runner user and covers every runner

Owner standing instruction, 2026-12-19 22:27. It is applied every time a Mac command is needed and is not asked for again per card.

1. **The service runs as `gorci`.** The runner services belong to the `gorci` user, so from an admin account a command is given as `sudo -u gorci -H bash -lc '<command>'`. A bare command runs as whoever happens to be logged in and proves nothing about the service.
2. **There is more than one runner.** `actions-runner`, `actions-runner-gorav` and `actions-runner-kni` all live on that Mac. A status or maintenance command walks all three and prints which one answered; it is never narrowed to one runner because one of them was the topic of the moment.
3. **One bubble for the command, one for the explanation.** The owner runs what he is handed, so the command is one bubble with nothing else in it; the reason it is needed goes in a separate bubble. A command split across two messages is a command that gets half-run.

The shape of the whole check, as it goes to him:

```
sudo -u gorci -H bash -lc 'for d in ~/actions-runner ~/actions-runner-gorav ~/actions-runner-kni; do echo "== $d"; (cd "$d" && ./svc.sh status); done'
```

A runner that reports `active (running)` and still takes no job is the listener, not the label: the labels are read from the runner's own registration before this command is sent, so the command is the second step and never the first.

## 104. "It landed" carries evidence read from origin

Owner instruction, 2026-12-19 22:31. A sentence that says something landed - "it is in", "it is written", "it is on main" - reaches the owner only with evidence read from origin: the tip from `git ls-remote` for the ref, and the file's blob sha256 and line count read from that same ref on origin (`git show origin/<ref>:<path> | sha256sum`, `| wc -l`). A sentence built from the working tree, from a local commit nobody pushed, or from an agent's own report does not go to him, however certain it sounds. The working tree is what we did; origin is what everyone else has.

## 105. No synthetic card. No exception

Owner's absolute rule, 2026-12-19 22:42: a synthetic card is never to be written. He stated it absolutely and without exception, and his words are in the private record rather than here.

1. **No synthetic card exists.** The exception in rule 102 item 3 is deleted: a card without a pin is not re-cut as a synthetic card, and there is no shape in which one goes out. The wording that allowed it is replaced, not left standing beside this rule.
2. **Every card asks a product question and carries a real pin.** A card that reaches a lab asks a real product behaviour question and is pinned to a real line - file, line range, and the caller, as rule 102 says.
3. **No pin, no card.** If the pin cannot be extracted, the card is not cut. The desk reports a missing pin instead, naming the file and the question, and that report is the round's output for that item.
4. **No tool produces one.** No card producer, name pattern, template or dispatch tag may emit a synthetic card. Where one exists it is removed rather than left unused, because an unused producer is one command away from being used.

## 106. Re-read main before writing a file, or the write deletes another line

A file written from a copy taken before the last fetch can silently drop a line someone else wrote; fetch and read the live file first, then write.

## 107. A placement line carries the card's own check count, never a copied one

The `n=` in an inbox placement line is the number that card's own run prints (`ALL_CHECKS_PASS n=...`), read off that packet's `run.sh` or its measured output; it is never copied from the previous line or held as a constant, and where a card's printed count and its own counter disagree the desk reports the disagreement instead of choosing one.

## 108. An empty status in `docs/DISPATCH.tsv` means placed and not accepted

An empty status cell means the card landed and no acceptance was recorded: a read-only outside review that returns does not fill it, so a blank there is never read as accepted.

## 109. One card-text name per packet: SPEC.md, never both

A packet carries its card text under one name - SPEC.md on cards cut from 2026-12-20 on, TASK.md on the older ones - and a revision that moves a card to SPEC.md keeps the "authoritative card text is SPEC.md" line in that packet rather than shipping both files.

## 110. A card is cut only when every file it names is on the bridge tree

The desk checks before cutting that every file a card names exists in the bridge tree, because a card whose files are missing cannot be verified by the lab by construction; the 2026-12-20 review of 726 dispatch rows found 39 cards with at least one absent file - three were withdrawn that day (745, 746, 747) and the other 36 are old cards already closed or withdrawn (in2-2xx of 12-13 December, the 1ns-2xx series), recorded here and not reopened one by one.

## 111. When the ledger touches a card's text, the packet carries the note

If the ledger changes anything in a card's own text, what the change was and what did not change is written into that packet as a LEDGER-NOTE and added to the card's inbox line, so the hand is visible without anyone having to remember it.
## 112. A red arm starts from green, and its summary line is the claim

Three things every wrapper must do, written after the 2026-12-20 read-only review of cards 762 to 765 found all three missing in all four.

1. **Green base first.** The red arm proves the copy is green before it tampers, then moves one thing and shows the red. Starting from a tree that is already red and getting red again proves nothing: on 762 the arm began on a tree that fails today and asserted a reason line that was already there, so the new line's effect was never shown.
2. **The exact summary line.** The wrapper catches the summary the card names, character for character - `IMPORTS_FAIL 145/146 files, 1 finding`, `TRIPLET_FAIL 2/3`, `COVERAGE_FAIL 149 listed, 150 present, 1 unlisted`, `MODULES_FAIL 4/5 non-empty`. `exit 1` on its own is not the claim.
3. **The count base is stated.** A finding count is never derived from a file count: files without a finding are counted against files scanned, and findings are counted separately beside them. A file with two duplicates is one affected file and two findings.

## 113. A pin takes the line's own content, not the file's header

The pin generator wrote the package comment for `Sources/GorAVCore/Boundary.swift:1` and `// ` for a `.mjs` file whose first line is a `/* ... */` header, and both pins failed the first anchored run. A pin's anchor is text that actually sits on that line, read back from it; a description of the file is not a pin.

## 114. A card pins one state, not two

Main's instruction, 2026-12-20 07:00. A card cut on 2026-12-20 carried a scope as two states - "today 16
directories and 208 files, after the widening all 388" - because a widening was known to be in flight. It was
withdrawn before it landed, and the reason is the rule.

1. **One state, today's.** A card states what is true on the tree it names, once. A card that carries two states
   tells a reader that both are true, and one of them is wrong today.
2. **A known change waits.** When a change is in flight that will move the numbers a card would pin, the card waits
   for the change and is cut once, against the state it will then measure.
3. **A red is a defect.** A card whose green line goes red because an announced change landed is a card that was
   cut too early. The next reader cannot tell that red from a real one, and a gate that goes red for a known reason
   stops being read.

## 115. A privacy allowance names one exact path, and is pinned both ways

Written 2026-12-20 after the shared-directory allowance. The gate may allow one system path, and only as the whole
path: the token is never allowed, because every name under that directory can be a person's. An allowance carries a
two-way test - the exact path passes, any other name under it is refused, a longer name that only starts with it is
refused, and a real home name is refused - and its reason in `SECURITY.md`. A gate change lands only with a green
selftest and a green tree exit code read directly, never through a pipe.

## 116. A placed card without a queue line is not placed

Main's instruction, 2026-12-20 07:39. Twelve cards sat in the labs' INBOX files with every ledger row correct and
no line in `QUEUE-1NS.md` or `QUEUE-IN2TINCT.md`; the labs read the queues, so their queue read zero and no claim
came back, and 249 stalls traced to that one pattern. `placed` alone produces no claim.

1. **The queue line is part of the placement.** The same round that writes the CROUPIER rows, the DISPATCH row and
   the inbox line also writes the card's line to the queue of the lab the card was cut for.
2. **Four facts, one line.** Card name, packet path, the packet commit that carries the card's bytes today, and the
   card's one-line claim. A re-point refreshes the commit on the line; it does not add a second line.
3. **A card in the wrong queue is as absent as a card in none.** The lab named by the card's own id series or by
   the queue file that named it decides which queue.

## 117. Placement is a queue line plus an i2i push

Main's instruction, 2026-12-20 08:24. The queue line was written for 47 cards and the labs' claim count stayed zero:
the labs do not read the queue files. Work reaches them as an i2i message, and today's three returns came that way -
their cards had been messaged to them before. The queue line is necessary and not sufficient.

1. **Both, in one round.** The desk writes the card's queue line and hands that line to the i2i agent in the same
   round. The queue line is the record; the i2i push is the work.
2. **One card per line.** Card name, packet path, packet commit, the one-line claim, the desk's command and the
   expected line, and what the reader does with them - the reader's own action is in the action column (118).
3. **A line nobody sent is a card nobody has.** A card with a queue line and no push is still unplaced, and the
   ledger saying otherwise is the lie the queue exists to prevent.

## 118. A queue row's action column is written for the reader, not for the desk

Main's instruction, 2026-12-20 08:27, from a measured failure. Croupier wrote 47 queue rows at 07:45 and every one of
them said `sh run.sh` in its action column. A lab reading the row sees a command it must not run - the desk runs
`run.sh`, the lab reads and reviews - and in 38 minutes the rows produced zero claims. The row was not wrong about the
card; its addressee was wrong.

1. **The action column names what the reader does.** For a lab: `read-only review: read <file:line> and confirm the
   claim; do not run run.sh`. For the desk, the run command is a separate field or a separate line, never the lab's.
2. **A row that tells the reader to do the other party's job is a desk defect.** The card is not re-cut for it; the row
   is rewritten, and the count of claims in the next window is the evidence that the rewrite worked.
3. **The expected line stays.** It is what the desk's run prints, and the lab checks the claim against it by reading,
   not by running.

## 119. A round names the commit it read, after the fetch

Written 2026-12-20 08:59, from the one contradiction of the night. The croupier reported "round at 30fed9408" while
the labs' returns and the i2i messages named 8175ad045; both were right - 8175ad045 is three commits behind and the
two ledgers were byte-identical at both - but a number that does not name its tree cannot show that.

1. **First line, every round.** The base commit read after `git fetch`, with the fetch time.
2. **Every quoted sha names its ref.** A sha handed to main or to a lab says which ref it was read from.
3. **A measurement is only as good as its base line.** "No change" means no change at a named commit, not a tree
   nobody wrote down.
## 120. Whether a card was pushed is not measured by its name in an outbound message

Main's instruction, 2026-12-20 09:10, after the desk measured 20 of 21 cards as "not pushed" and was wrong. The proxy
was the card name appearing in an outbound peer message. It answers a different question: an earlier push was written
with the packet name, not the card name, so the name search found nothing and reported twenty cards as sitting on the
desk when nineteen of them had already returned.

1. **The returns ledger and the inbound record are the source.** A card counts as returned when `RETURNS-1NS.md` /
   `RETURNS-IN2TINCT.md` carries its row, or when an inbound peer message names the card or its dispatch row. "No
   return" means neither holds it.
2. **An outbound name search proves nothing either way.** A push written with the packet name, a batch message that
   lists rows, or a relay through main all leave the card name out of the outbound text, and the card still went.
3. **A proxy measure that has been wrong once is not used again.** When the question is "did this reach the lab", the
   answer comes from the lab's side of the record, and a desk measurement that cannot read that side says so.

## 121. "Returned" is a transit state, not a verification

Main's instruction, 2026-12-20 09:13. Two cards whose peer verdict is `NOT_RUN` were marked `returned` in the ledger
and the queue, and a reader takes that for closed. The right question is not "did it come back" but "what did it
measure".

1. **Two states.** A return that measures something, with limits named, is `returned <date> <lab>`. A return whose
   verdict is `NOT_RUN` - nothing measured - is `returned-not-verified <date> <lab>`.
2. **The ledger keeps the lab's sentence either way.** The verdict cell is quoted, never summarised, so the state
   word and the sentence cannot drift apart.
3. **One place per card.** A card's queue line and its state cell live in the same table it was cut for; a card that
   sits in the product table gets its return mark there, not in a second table.


## 122. A return is bound to a packet commit, not to a card name

Found by the desk, 2026-12-20 09:21, while writing two cards' limits; extended the same morning on main's instruction at
09:22. `gor-vendor-pack-line` and `gor-vendor-verify-pack-gate` returned at 07:49:06 for packet commit `2b82ce47`, and
were re-cut at 07:55:50 (`5d4ca337`) with a reshaped checker and wrapper. The ledger row named the commit it was given
for, but nothing compared that commit with the card as it stands, so the queue read `returned` on text the lab never
saw. The fault is not that the return came late: it is that a return was bound to a card id, and a packet can change
under a card id that never changes.

1. **Three things per row.** A return row carries the card id, the packet commit the lab's verdict was given for
   (`lab pin`), and the commit that last changed the card's packet today (`card commit today`). A row with only the
   card id does not say which checker was verified.
2. **Different commits, different state.** When the two commits are the same the state is `returned`. When they differ
   the state is `returned-not-verified` and the diff names the files that changed after the lab read the card -
   `(diff: check-...py, run.sh)` for a card whose measurement changed, `(diff: SPEC.md, MANIFEST.tsv)` for card text or
   manifest only. The question "which checker was verified" is answered on the row, not from memory.
3. **Limits survive a re-cut only when re-read.** A return's limits are carried into the new revision, each one re-read
   against the new file and written with that file's line numbers; a limit that no longer holds is dropped and the drop
   is written in the ledger note.
4. **The expected cell is the line the current wrapper prints.** After a re-cut, the row's expected cell is the closing
   line of the card as it now stands; a cell that names an earlier wrapper's line tells the reader to expect something
   the run cannot print.
5. **Quotes stay quotes.** A verdict cell quotes the lab's sentence. Where the lab wrote in Turkish the sentence is
   quoted verbatim and `EN:` carries the translation: the repo-English rule binds what the desk writes, not what the lab
   said.
6. **The desk does not re-cut a card that is out with the lab** without saying so in the round it does it.

7. **A descendant pin with an unchanged packet is `returned`.** The two commit columns answer "did the card change after
   the lab read it", not "are the hashes equal". When the lab's pin is a descendant of the card commit and the diff over
   the packet directory between them is empty, the lab read the card as it stands, the state is `returned`, and the row
   says the diff was measured and empty. `middots-wipe-marker-binding` is the first such row (pin `74313283e`, card commit
   `619b00fd5`, empty packet diff).

Measured at 09:24 on `443f95c1`: 38 1ns rows, 0 with the lab's pin equal to today's card commit - 25 differ by card text
or manifest only and 13 by checker or wrapper; 6 in2 rows, all 6 equal. A docs-only diff is still a diff: the lab read a
card whose SPEC bytes have changed since, so the row says returned-not-verified and names the files.

## 123. A card's claim is only as wide as the lines it names

Main's instruction, 2026-12-20 09:56, after both cards cut at 09:50 came back partial. `middots-wipe-marker-binding`
returned "local keep condition confirmed; wider hash, storage and routing claim unproved" and `middots-grant-shape-gate`
returned the same shape in Turkish: two local format checks confirmed, authorization, reachability, runtime and registry
behaviour unproved. The lab did nothing wrong. A read-only review shows what the named lines do; a sentence about what a
registry does once it is read, what a block does at runtime, or what storage retains and clears cannot be read out of a
file, and a card that puts such a sentence in its claim gets a partial return that reads like a refutation.

1. **Cut the claim to the lines.** The claim cell says what the named `file:line` show and nothing that needs the code to
   run. `:104` establishes a local keep decision for one marker shape; it does not establish when that assignment runs or
   what storage keeps.
2. **Two ways to carry the rest.** Either leave the run-dependent part out of the card, or write it in the card under its
   own heading marked `unproven by design` - never folded into the claim sentence, where a partial return makes it look
   refuted.
3. **The state says partial.** A return that confirms the local condition and leaves the wider claim unproved is written
   `returned <date> <lab> - partial, wider claim unproved`, in the ledger and in the queue row, so the row does not read
   as closed.

## 124. One queue row per card identity; a revision updates that row

Main's rule, 2026-12-20 09:57. Five cards were placed today at 09:46:05 and had no queue row in any of the four queue
files - `1ns-harness-17-r2`, `1ns-harness-17-r3`, `in2-facade-surface-01`, `in2-facade-regen-01`,
`in2-facade-ledger-01` - so under rule 116 none of them was placed.

1. **One row per identity.** A revision - r2, r3, a re-pin at a new commit - updates the pin in that identity's row and
   names the revision in the state cell. It does not open a second row. A genuinely new claim is a new identity and gets
   its own row.
2. **No row at all means write one.** A card with no row is not placed. The row is written when the gap is found, and the
   state cell says the row was written late and why.
3. **The pin is the commit the card stands at.** When an identity has several revisions on the tree, the row pins the
   newest revision, not the one that happened to be re-placed, and the state cell names the earlier attempts with their
   commits. `1ns-harness-17` is the case: r2 and r3 were re-placed at 09:46, r4 (`70734977`) is the newest revision, so
   the single row pins r4 and names the base, r2 and r3 under it.

## 125. Queue rows are sent as data, not as a patch

Main's rule, 2026-12-20 10:00, measured over two rounds. A queue row shipped as a patch is cut against a base main has
already moved past, `git am` fails, and the croupier writes the row by hand. That worked twice only because the rows were
pure additions; the same failure one day writes a row into the wrong place and nothing goes red.

1. **Rows go as data.** A queue row is sent to main as plain text, one row per row, with its fields: card identity, file
   (`QUEUE-1NS.md` or `QUEUE-IN2TINCT.md`), pin, action cell, expected cell, state cell. The croupier writes the row and
   sets the pin, so no patch base can drift under it.
2. **Patches carry what the desk owns.** A card packet and a `RETURNS-*` ledger row are the desk's to write and ship as
   patches. A queue row is the croupier's to write and ships as data.
3. **Rule 116 still holds.** A row sent as data is not a placement until the croupier has written it and the i2i push has
   gone; the desk reads the row back by content on the tree before calling the card placed.

## 126. A return row carries no peer message id on a public surface

Main's instruction, 2026-12-20 10:29. The returns ledger had gained push and reply columns and the identifiers written
there were message ids from a private channel, on a bridge anyone can read.

1. **No raw identity.** A return row on the public bridge carries no peer message id, no transport id and no phone
   number; the cells hold `-`.
2. **Attribution is four facts, all already on the row.** Card identity, packet commit, lab pin and timestamp name the
   return, and a reader can check each of them against the tree without a message id.
3. **A raw identity stays private.** Where a message id is genuinely needed it lives in the private record, never in a
   file published here. This covers current text only: the history was not rewritten, and no claim is made about it.
4. **The field itself is gone from the template, 2026-12-21.** Main's ruling after in2 reported that 0746-r2's public
   row had carried a peer message id until `9b0cef9bd` took it off the current row while the old commits kept it. The
   history is not rewritten for an opaque id with no content, identity, credential or personal data behind it; the
   template stops offering the field instead, so the class cannot come back by habit. `RETURNS-1NS.md` and
   `RETURNS-IN2TINCT.md` no longer have `push`/`reply` cells - the cell in that position is `receipt`, the desk
   receipt or close file name that holds the return, which points a reader at evidence they can open instead of an id
   they cannot. Rows written before the change keep their two `-` cells and are not edited. `docs/DISPATCH.tsv`
   never had the field and does not gain one. The gate keeps its class and widens its pattern: `MESSAGE_ID` now also
   refuses a truncated id (the prefix and a few of its characters, then an ellipsis) and the reaction ids
   (`phonereact-`, `wareact-`).
## 127. No identifier enters the bridge: the cut is scanned before it lands

Main's instruction, 2026-12-20 10:29, after the push/reply columns put peer message ids into the public bridge and the
scan that followed found the same class already spread over 211 files. Asking whether a file is public after it has
landed is too late; the check has to sit in front of the landing.

1. **Scan at cut time.** Before a file goes onto the bridge tree it is scanned for `peermsg-`, `phonemsg-`, `imsgmsg-`,
   `agentmsg-`, `wamid.`, `agent-01...` and raw phone numbers. A hit is a stop, not a warning. The gate is
   `tools/check-bridge-privacy.py`, class `MESSAGE_ID`; it fails a current file and warns on a commit message.
2. **Clean before it lands.** The identifier is replaced by a dated anonymous label (`return 2026-12-20 09:56`,
   `desk run 09:41`) and the raw id stays in the desk's own record, never in a tracked file.
3. **The scan is recorded by the run, not by a round line** (desk decision, 2026-12-21). This item used to ask
   the round that landed a file to print the patterns and the hit count. Measured: 0 such lines in 331 rounds, so
   it was a rule nobody ran, and it would be a fourth copy of a fact three mechanisms now assert - the push
   workflow runs the gate on every push, `precut.sh` on every cut, and `tools/mirror-return.sh` on every return.
   The record is the run's own verdict line (`BRIDGE_PRIVACY ... fail=N`) and the run that carried it; a round
   writes nothing about scanning. What is not retired: 127.1 (the scan sits in front of the landing), 127.2 (a
   hit is cleaned, not explained) and 127.4 (a snapshot is residue).
4. **A snapshot is residue, not a finding.** A `snapshots/` file is a byte copy of the commit it names; its ids are
   counted and left alone, because changing them breaks the provenance the snapshot exists to carry.

## 128. An exemption carries the name of the thing it exempts

Found by in2, 2026-12-20 10:47. The privacy gate carried `SKIP = ('tools/tests/',)` and skipped every path under it, so
the gate's own corpus was exempt as a directory rather than as the files that must hold dirty strings: 40 files that day,
and anything added to that directory tomorrow. No real leak was found; the hole was real.

1. **By file name, never by directory.** An exemption names each file it covers. The fixture that has to hold a home path
   is an exemption; the directory above it is a hole with a reason attached.
2. **Every exemption line carries its reason.** The line says why that file must hold the thing the gate refuses, so the
   next reader can judge whether the reason still holds.
3. **No exemption without its pair.** A test proves the exemption is narrow: the approved file passes and the same
   content in a neighbouring file is refused. An exemption with no such pair is removed, not documented.

## 129. A gate that measured nothing cannot go green

Main's instruction, 2026-12-20 10:56, after both privacy gates were measured on empty input: `check-bridge-privacy.py
--root <empty repo>` printed `files=0 findings=0 fail=0` and exited 0, and `check-card-privacy.py <empty dir>` printed
`CARD_PRIVACY files=0 findings=0` and exited 0. A green line over an empty set is not a pass; it is a broken measurement
wearing a pass's clothes.

1. **Empty input is a failure.** Zero files, zero fixtures or zero rows is a measurement error: exit 1 with one line
   naming the reason and the path (`BRIDGE_PRIVACY_NO_INPUT no tracked files under <root>`).
2. **A list that fell short names what is missing.** When a list passes N names and the source carries M < N, the
   missing ones are written by name; nothing is skipped silently and no count stands in for a name.
3. **Every gate carries a negative run.** Each gate has a run on empty or missing input, and the test asserts the red
   line. Without that run the desk does not say "the gate exists".

## 130. A suite number is written with its command

Main's instruction, 2026-12-20 11:55, after a receipt said "service 215 pass / kok 11 pass" and neither number
reproduced: the same tree measured 216 (transcribe subset), 384 (full service) and 97 (root), with 0 fail everywhere. The
defect was not the suite; it was a bare number, which cannot be checked by anyone who did not run it, and reads as a
contradiction when two seats count different sets.

1. **Every number carries its command.** Not "service 215 pass" but "service 384 pass (`node --test
   service/test/*.test.mjs`)". The same for a root suite, a subset and a single file. A number without its command is
   not a measurement and is not written.
2. **The canonical gate is the whole set, named once.** For middots the gate is `node --test service/test/*.test.mjs`
   plus `node --test test/*.test.mjs`; the repo's own `service/KNOWN-RED.md` is generated from the first of those, so
   that command is the definition and not a choice. A narrower set (the transcribe subset, one file) is a check and is
   written as one: "transcribe subset 216 pass (`node --test service/test/transcribe-*.test.mjs`)".
3. **A subset never stands in for the gate.** When a receipt quotes a subset, it also quotes the gate, or says plainly
   that the gate was NOT_RUN.

## 131. A comparison-claiming packet carries both sides of the comparison

Main's instruction, 2026-12-20 12:03, after the desk reported that it could not measure the 64 "elsewhere" rows of
`in2-facade-disagreements-01`. That was true and it was the packet's fault, not the method's: the packet shipped the
buckets - `moved` 580, `elsewhere` 64, `absent` 0 - and not the regenerated inventory those buckets were computed
against. A card that says "this row is in another file" and does not carry the other file cannot be checked by anyone,
and an unprovable claim still circulates as a card.

1. **Both sides travel.** A packet whose claim compares two artifacts carries an extract of each: the rows it names,
   with their headers, so a reader can see the cells rather than a count of them.
2. **A count is not a side.** "580 moved, 64 elsewhere" is a result, not evidence. The evidence is the pair of rows.
3. **If a side cannot travel, the card says so and stops.** Where the second artifact cannot be put on the bridge, the
   claim is cut down to what one side can show, and the rest is written as `unproven by design` rather than as a bucket.

## 132. A blank cell is not an answer

Main's instruction, 2026-12-20 12:07, after the routed table was found with its `inventory_type` cell filled on 7 rows and
blank on 152. Every comparison over that table read 152 blanks as agreement, and the disagreement list that started the
round counted 38 of them as disagreements. Both readings are wrong for the same reason: a blank cell says nothing, and
"nothing" is neither agreement nor conflict.

1. **A cell is filled or it is `unresolved`.** Where the value is not known, the cell says `unresolved`. Blank is not a
   value; it is the absence of one, and it is indistinguishable from a table nobody finished.
2. **A comparison never reads a blank as compatible.** The gate counts `EMPTY_KIND` as a failure of the run, `UNRESOLVED`
   as an answer, and `CONFLICT` by name. A tool that does read a blank as compatible has to say so in its output, in
   those words, or it is not used for a comparison.
3. **The count travels with the claim.** `KIND_CELL rows=159 EMPTY_KIND=0 UNRESOLVED=24 CONFLICT=1 AGREES=134` is what a
   reader gets instead of a number that hides 152 blanks.

## 133. The header rule runs in --changed-files mode, and that is a decision

Main's decision, 2026-12-20 12:25, after the desk measured `check-structure.sh:261` - `if g12: continue` - and reported
that a whole gor tree hands the per-file gor checks to gate 12. The header rule is not applied there, and that is
deliberate: checking every file's header on every run keeps the gate red for old files forever, the same reasoning that
made a commit-message identifier a warning rather than a block.

1. **Changed files are where the rule runs.** `--changed-files` applies the header rule to the files a round touches; a
   whole-tree gor run does not, and no card may read that silence as a pass.
2. **A snapshot is not edited.** The tool inside `snapshots/` is a byte copy of a product commit; the desk pins it and
   reads it, and a fix to the tool is a card against the product, not an edit here.
3. **The reasoning is recorded as a decision.** 199en A9 predates this desk's record: this rule says what the desk
   decided on 2026-12-20, not what the original author measured.

## 134. An internal identifier is a locator, and a recorded residue is decided here

Main's instruction, 2026-12-20 12:52, after the same privacy question reached the owner twice: once as a report and once as
a choice he was asked to make. The class closes here.

1. **An internal message identifier is not a credential.** It does not grant access to a message. A packet carrying one is a
   hygiene defect, not a security event, and it is handled as a hygiene defect.
2. **A known, recorded residue is decided at the desk and is never escalated.** `docs/bridge/SECURITY.md` section 8 records
   the snapshot residue with its method; that record stands and the snapshots stay as they are. Editing a byte inside a
   snapshot ends the claim that it is a copy of the commit it names.
3. **A new or changed finding is measured first, classified after.** It comes to main only when the measurement shows a
   code path that grants access. Until then it is a finding with a line number, not an escalation.
4. **What stops is a lab posing a choice to the owner about how to implement a cleanup.** That is the thing that reached him
   twice today: a question, not a finding. Implementation choices are made here and answered on the bridge.
5. **The gate's three strengths, named honestly.** A current non-snapshot file carrying an identifier FAILS the run and the
   run exits 1. An identifier in a commit message is a warning and does not fail the run. Snapshot residue is counted
   separately as `RESIDUE_MESSAGE_ID` and is never a refusal.
6. **The claim that closes the class is measured, not assumed.** `packets/dia-20261220-1253/identifier-is-a-locator` lists
   every surface the desk can see that takes a message identifier and what each one requires: the gate matches and refuses
   with no lookup; the two occurrences outside snapshots are approved fixtures; the bridge contains no code that reads
   messages, no fetch-by-id function and no script that calls the tool surface; the tool surface's message actions are send,
   edit and delete behind a connected account, and none of them returns a message by identifier. The i2i transport is not in
   the bridge, which is the boundary of the claim and is written down as the boundary rather than as a gap.

The residue number lives in SECURITY.md section 8 with the pattern set that produced it, because two different pattern sets
give two different numbers and a number without its method is the defect this rule is about.

## 135. A rule or exemption card ships a fixture that would fail if the change had been made the wrong way round (desk, 2026-12-20)

A card that claims a rule, an exemption or a width states it in a fixture that tells it apart from the plausible wrong
one, and carries a control beside each case. Two independent reads in one day - `f2-both-changes` and `s2-rule-a` -
found fixture sets that could not distinguish the chosen change from a wrong one; both were caught by the lab, not by
the card that shipped them.

The requirement, in the form a card can be checked against:

1. **One case per clause the card's sentence claims.** A sentence that says "a component ending in `tests` or `test`"
   gets a fixture for the hyphenated spelling and one for the plain spelling. The width is measured, not asserted.
2. **A control beside each case, on the other side of the boundary.** The control is the near miss that must still
   fire, so a fixture that never fires cannot satisfy a "must be silent" row.
3. **A wrong-way arm for the change itself.** A fix card applies the plausible wrong version of its change and goes
   red; a defect card applies the repair and goes red. A card that stays green after its own change is undone is not
   evidence for the change.
4. **A count read from the tree, never from the sentence.** Where a card states how many things a rule captures, the
   run computes it on the tree the card names, so the number cannot drift away from the code.

## 136. A card that needs the bridge is handed over as a file, and the pin is the served sha (desk, 2026-12-20)

On 2026-12-20 main asked the desk to push a finished packet so the croupier and the lab could see it. The desk cannot
push (rule 95, measured again in the asking), and the request cost a round trip that the rules already answered. This
rule is the answer written where the next seat will read it.

1. **The patch file is the delivery.** A card reaches the bridge as a patch attached to the handover message. A path in
   the desk's filesystem is not a delivery, and neither is a commit in the desk's clone.
2. **Three things travel with it, in the message that carries it:** the base it was cut on, the `git am` result from a
   fresh worktree off that base, and the run's receipt line. A patch without those three is a draft.
3. **The pin is the sha the bridge serves.** The croupier re-commits every patch under its own sha, so the commit
   inside the patch is never the pin, and reporting it as one sends the lab to a ref it cannot fetch (rule 84).
4. **A push request is answered, not rediscovered.** The reply is the rule 95 measurement, quoted once, plus the
   handover material: card name, patch sha256, the patch's own commit, and the base. The desk does not attempt the
   push to see whether the seat changed.

## 137. The desk does not read bridge pages, and does not claim to (main, 2026-12-20)

Authority for what is on the bridge is the croupier's placement report (`docs/CROUPIER.tsv`, `docs/DISPATCH.tsv`) plus
the peer record of what the lab returned. Both are written down and both can be pointed at later. A judgement that
would need a bridge page read directly is dropped rather than approximated from a stamp, a filename, or a fetch that
returned a shell.

1. **No page reads, and no route built to them.** `readpage.sh` and `in2dom.sh` are gone, and both files.instinct.com
   pages are client-rendered: `web_fetch` returned 53 characters of shell for one and a "Loading... / Sign in" frame
   for the other. The desk does not rebuild the route with a cloud browser. If a case genuinely needs a page read, it
   goes to main, and main decides whether it is worth a browser.
2. **No stamp without a subject.** `last-page-read.txt` is retired. A stamp whose subject cannot be read is worse than
   no stamp, because the next reader treats it as evidence that someone looked.

## 138. A missing RETURNS row is a lag, not a fact (main, 2026-12-20)

Measured on 2026-12-20: `f2-discriminators` was verified by the lab at 13:08 and `f2-plain-tests-component` at 13:13,
and both were still rowless in `RETURNS-1NS.md` afterwards. The absence of a row says only that nobody has written it
yet.

1. **The verdict is read from the peer record first.** The row is the record of the verdict, not the verdict.
2. **A count that leans on the returns file names its lag.** On 2026-12-20, 81 cards were placed for 1ns with 40 rows
   and 39 for in2 with 8, so a "returned" count read from those files is a floor.
3. **"Was this card ever sent" is not in the ledger at all.** `DISPATCH.tsv` has no returned status and no send field,
   and `CROUPIER.pulled_at` is the lab's fetch, not a verdict. Until a column exists that says assigned-to-whom-and-when
   and a status that can say returned, that question is answered from the peer record and the answer names its source.

## 139. A line that names a served commit says when another card shares it (main, 2026-12-20)

Two cards can land in one commit: on 2026-12-20 `latest-snapshot-stale` and `livecaption-namesake` both sit at
`cef922f6c`, and the desk listed them without saying so, leaving the assignment to notice it at send time. A commit
alone then identifies the wrong card, and a path alone does not tell a lab which revision to read.

1. **Say it in the line.** When a served commit carries more than one card, the line names the others beside the sha.
2. **Give the lab commit and path together.** The pair is the identity; either half alone is ambiguous for a shared
   commit.

## 140. A staleness card names the table and the column that would show product staleness (main, 2026-12-20)

`latest-snapshot-stale` was cut as product staleness and read as directory age. The lab's verdict: "the pinned table
supports relative directory age, not product staleness", 792/169, manifest 4/4. The card was withdrawn rather than
softened in place, and the disagreement is recorded here because the next staleness card will face the same table.

1. **Name the table and the column.** A card that says a product thing is stale names which table and which column
   would show the product stale. If only a directory table exists, the card is about directories, and it says so in its
   first sentence rather than in its scope section.
2. **A disagreement about scope is recorded, not repaired.** When the desk cuts one claim and the lab measures a
   narrower one, the row carries both readings, and the card is narrowed as a new line with the measurement beside it
   or withdrawn with the reason. The sentence is never softened in place.
3. **The measurement survives the withdrawal.** A withdrawn card keeps what it measured in its row, so the fact is not
   lost with the claim.

## 141. A card that claims a reverse-red ships the exit transcript that shows it (main, 2026-12-20)

`stem-hyphen-defect` claimed a reversal its packet did not contain: the fixture pair changed the file name and the header
lines together, so two variables moved, and the red existed only in the desk's memory of having run it. The lab refused
it, correctly. `stem-hyphen-defect-r2` carries the artifact instead - one input, the tree's gate byte for byte, the same
gate with one character class widened, and two transcripts with their exit codes.

1. **The transcript is the artifact.** A card that says "red before, green after" ships the command line, the output and
   the exit code for both runs. "The desk saw it go red" is a memory with no file behind it.
2. **One input, one variable.** A reversal holds the input still and moves only the rule. A fixture pair that changes two
   things is a comparison, not a reversal, and it cannot show which change did the work.
3. **The run re-derives the transcript.** The checker regenerates both transcripts and fails if either drifts, so a
   transcript that no longer matches its run cannot pass.
4. **A residue is named, not hidden.** If the reversal leaves a finding behind, the card says which rule that finding
   belongs to, and does not fold it into the claim.

## 142. Every clause of a claim names the packet file and line that supports it (main, 2026-12-20)

Three cards were narrowed in one hour - `latest-snapshot-stale`, `stem-hyphen-defect` and `stem-hyphen-defect-r2` - and
all three failed the same way: the claim was wider than the artifact. `stem-hyphen-defect-r2` said gate A was the tree's
gate byte for byte, which the lab could not check because the snapshot's bytes were not in the cleared packet. The
pre-gate had been asking whether the artifact runs, not whether the sentence is supported.

1. **A clause with no file and line is deleted.** Before a card is cut, every clause in its claim names the packet file
   and the line, row or cell that supports it. A clause that cannot name one is removed, not softened.
2. **The packet is the evidence surface.** A claim that can only be checked against something outside the packet says so
   in its own sentence, and does not borrow the authority of the run.
3. **The pre-gate asks about the sentence too.** The desk's checks confirm the artifact runs; this rule adds the other
   half - that what the card says is what the artifact shows.

## 143. A guard card says it is a guard, not a defect claim (main, 2026-12-20)

`middots-ack-reset-on-change` was cut as a guard - the behaviour is already correct on the tree and has been since at
least 2026-12-14 - but nothing in its row said so, and a lab reading a claim-shaped card as a defect claim returns "no
such defect" and the round is spent answering a question nobody asked.

1. **The row says "guard, not a defect claim".** Every guard card's row carries that phrase, and beside it the evidence
   that the behaviour is already correct: the trees and lines where the desk measured it, with the measurement time.
2. **The red arm is named as the desk's mutant.** A guard card's red arm is the desk's own change to the source, not a
   defect found in it, and the row says which line the mutant touches.
3. **The card still ships the transcript.** The guard's evidence is the same as any reverse-red's (rule 141): the green
   run and the mutant's exit transcript, re-derived by the run.

## 144. A queue row says whether the card was sent, and when (main, 2026-12-20)

Measured on 2026-12-20: 1ns held 18 rows that read as queued, and 14 of them had no agent-side i2i message naming them -
the cards were placed on the bridge and never assigned. A queue that cannot say "sent" is not a queue of work; it is a
list of files, and the bottleneck reads as the lab's when it is the send's.

1. **Written means "not sent".** A row carries `not sent` from the moment it is written.
2. **Sent means a time and a lab, in the row.** When the card goes out, the row replaces `not sent` with
   `sent <time> to <lab>`.
3. **The message id stays private.** Rule 126 stands: no peer message id on a public row. Where the id is needed it
   lives in the desk's private record, and the row stays checkable by card, served sha, lab and time.
4. **Returned closes the row.** A row whose card has a RETURNS row is closed by it; a returned card left reading queued
   makes the queue bigger than the work.

## 145. Every packet file is compared with its own MANIFEST row before the card is queued (main, 2026-12-20)

`equal-sum-two-populations` went to the lab with a MANIFEST that declared two files at bytes the packet does not carry:
SPEC.md 2,344 declared against 2,281 live, and files/check-coincidence.py 4,670 declared against 4,825 live, both digests
differing at dispatch and at review. The lab spent the round on packet integrity - a hold at 4/6 - instead of on the
claim, and it was right to. The check that would have caught it before the cut is one command and it did not exist.

1. **The check runs before the card is queued.** `python3 tools/check-packet-manifest.py <packet dir>` hashes every file
   the packet carries and compares it with the row that names it. A missing row, an unlisted file, a byte difference or a
   digest difference is a failure, and a failing packet is not queued and not dispatched.
2. **The queue row carries the line.** A cut card's row names `PACKET_MANIFEST_OK rows=N`, so a reader sees that the
   check ran on that packet and how many files it covered, rather than having to trust that it did.
3. **The manifest is generated from the bytes that ship, never adjusted to them by hand.** A re-cut regenerates
   MANIFEST.tsv from the packet as it stands and is a new packet (rule 10); the old packet stays on the tree as the record
   of what was dispatched and is not servable.

The gate's own two arms, run in this patch:

```
$ python3 tools/check-packet-manifest.py packets/dia-20261220-1255/equal-sum-two-populations
MISMATCH SPEC.md live=2281/891cdebe227a manifest=2344/88b277c80a23
MISMATCH files/check-coincidence.py live=4825/ecf92eb415d3 manifest=4670/f81c94eb2d2d
PACKET_MANIFEST_FAIL packets/dia-20261220-1255/equal-sum-two-populations bad=2 rows=6
rc=1
$ python3 tools/check-packet-manifest.py packets/dia-20261220-1558/equal-sum-two-populations
PACKET_MANIFEST_OK packets/dia-20261220-1558/equal-sum-two-populations rows=6
rc=0
$ python3 tools/check-packet-manifest.py packets/dia-20261220-1426/f1-namesake-hyphen
PACKET_MANIFEST_OK packets/dia-20261220-1426/f1-namesake-hyphen rows=14
rc=0
```

## 146. A card that says "no caller" or "no reader" names the scope it scanned, in its own words (1ns, 2026-12-20)

The lab's return on `prop-sub-scale-unreachable` and `prop-frame-drop-unread` said the same thing twice: the claim holds
inside the shipped slices and not one step further. Both cards shipped a scan the desk ran and neither said in its claim
sentence that the scope was two files or one snapshot, so a reader could take "nothing calls it" as a statement about the
whole tree. It was not, and the desk knew it was not.

1. **The claim sentence carries the scope.** A card that says a name has no caller, no reader, no publisher or no user
   writes the scope in the same sentence: "in the two shipped slices", "in the 143-file snapshot at `1351be55`", "in
   `app.js`". "Whole module", "the product" or a bare "nothing calls it" is not a scope the desk measured.
2. **A desk-run scan says it is desk-run.** When the evidence is a grep the desk ran, the card says so and names the file
   count, so the lab can decide for itself whether to re-run it.
3. **A re-run is not owed, but the limit is.** The card does not have to prove absence everywhere; it has to stop short of
   claiming it. The lab's own words are the test: if its verdict reads "not whole-module unreachability", the card asked
   for more than it had.

## 147. An arm is red on its own diagnosis, not on any failure (1ns, 2026-12-20)

Both cards returned at 16:41 carried the same finding about the wrapper: it required a failing check for each mutant but not
the intended one, so a mutant that crashed the checker, or broke a different check, counted as a red arm. A red arm that
does not name its own failure is a light that turns red when you hit it.

1. **The expected check is named per arm.** A packet's `files/arms.tsv` carries one row per arm: the arm name and the CHECK
   that arm exists to break.
2. **The wrapper reads the arm's output, not its exit code alone.** `tools/arm-gate.py <expected check> <output file>`
   exits 0 only when that CHECK line is present and FAIL. A packet that does not carry `tools/` gets the same three lines
   inline in its `run.sh`:

   ```
   python3 files/check.py "files/fixture/$arm" > "$tmp" 2>&1; arc=$?
   if ! grep -q "^CHECK <expected> FAIL " "$tmp"; then echo "REVERSE $arm did not show its own diagnosis"; rc=1; fi
   ```

3. **A crash is not a red arm.** If the checker raises, the arm's output has no CHECK line at all and the gate refuses it;
   the wrapper reports that as a broken arm, not as evidence.

The eleven packets landed on 2026-12-20 before this rule keep their weaker wrapper. They are landed, so their bytes are not
edited (rule 10); the rule governs cards cut from here.

## 149. A line range is counted the way an editor counts it, not the way `split` does (1ns, 2026-12-20)

The lab's return on the four `prop-*` cards carried a footnote the desk had not written down: "line-range metadata includes
a terminal empty element on some LF-terminated blobs, so physical line counts can be one lower." It is right. The desk
counted lines with `len(text.split('\n'))`, which counts the empty element after a trailing newline as a line, so a 219-line
file could be written down as 220 in a `pins.tsv` row and in the SPEC table that quotes it.

1. **Count with `splitlines()`, or drop one trailing empty element.** `len(text.splitlines())` is the number an editor
   shows. A pins row and a SPEC table both use that number, and a range is `1-N` with N that number.
2. **The byte count is unaffected.** `len(bytes)` is exact and stays as it is; only the line column moves.
3. **A landed packet keeps its number.** The packets landed before this rule carry the wider count and are not edited
   (rule 10). Where a card's text and its shipped file disagree by one, the file is the truth and the lab's footnote is the
   explanation.

This rule was written as 148 and renumbered to 149 on landing, because rule 148 was taken at the same moment by the
"runs: ops runs them" rule (2a641d74). Numbers are given in landing order, not in cut order.

## 150. A number is written with the commit it was counted at and the command that counted it (main, 2026-12-20)

Today the desk reported "68 rows" for `RETURNS-1NS.md` while ops reported 108, and earlier it reported "seven transport
sites have no outcome line" where the truth was five inside and two outside. Both were the same class of error: a bare
number, with no tree and no command attached, so nobody could tell what had been counted. The count was right for what it
counted; the sentence did not say what that was.

1. **Every count carries its base and its command.** "8bdff888, `grep -c '^|'` = 64", "HEAD c59dcf5d, `grep -c '^|'` = 70",
   "numstat +2 +4". A number without both is not written, in a report, a row or a rule.
2. **Say which thing was counted.** Table lines, card rows, `splitlines` and `wc -l` are four different numbers over one
   file. `grep -c '^|'` counts table lines including the header and the separator; `grep -c '^| \`'` counts card rows only.
3. **When two counts disagree, publish both with their commands** and let the reader see the gap, rather than replacing one
   with the other. The gap is the information.

The desk asked for this number before it wrote it: two bare numbers in one day, both from the same habit.

## 151. A queue row's manifest count is read from the packet, never typed (main, 2026-12-20)

The lab's return on `video-source-refusal-reasons` found the row saying seven files where the packet's own MANIFEST.tsv carries
ten. The number was typed from the build log of a moment earlier, when the packet had seven files; three were added after it and
the sentence was not re-read. Ten of ten verified, seven in the row - the lab had to hold the card while the desk counted again.

1. **The number comes from the file.** A row's `PACKET_MANIFEST_OK rows=N` is read out of the packet's `MANIFEST.tsv` (data rows,
   header excluded) in the same command that writes the row, not remembered from an earlier step.
2. **The cut runs the check before the patch.** `python3 tools/check-queue-manifest-counts.py` walks both queue files, finds every
   row that names a packet and a count, and compares the count with the file at that path. A mismatch is a failed cut; a row whose
   packet is not on the tree is reported UNCHECKED rather than passed.
3. **The check is re-runnable by anyone.** Its output is one line, `QUEUE_MANIFEST_COUNTS checked= bad= unchecked=`, so the next
   round can see the whole ledger was checked and not only the row that was touched.

## 152. A packet carries repo-relative paths only (1ns, 2026-12-20)

The lab's notice on the 18:14 cut, verbatim in its own words: the reviewed `pins.tsv` "contains a machine-local path prefix"
and the lab could not establish whether it identifies anyone or is an approved shared path. It was right to ask. The desk's
generator wrote its own checkout paths - `/tmp/bridge3/snapshots/...` for the three gorav packets, `/tmp/mx2/app.js` for the
three middots ones - into `files/pins.tsv`, two lines per packet, six packets. No person is named and the prefix is this
desk's scratch clone, but a published packet should not carry the machine that cut it, and the older packets in this tree
carry `snapshots/...` and `packets/...` with no prefix at all.

1. **Relative, from the bridge root.** Every path in a packet - `pins.tsv`, `SPEC.md`, `scan.tsv`, a check's default - is
   written relative to the bridge tree (`snapshots/...`, `packets/...`), never as a checkout path, a home directory, a scratch
   directory or a drive letter.
2. **The gate runs at the cut.** `python3 tools/check-packet-paths.py` walks every packet that carries a `MANIFEST.tsv`
   (242 today), reports each line with a checkout or home prefix (`/tmp/bridge`, `/tmp/seq`, `/tmp/np`, `/tmp/mx`,
   `/tmp/tool-async`, `/home/`, `/Users/`, `/private/var/`, `/root/`, `C:\Users\`), and fails on any file not named in
   `tools/packet-path-baseline.txt`. A scratch filename a launcher writes (`> /tmp/redarm.out`) is not the cutting machine and
   is not a finding. The baseline names a file and its reason; an exemption never names a directory.
3. **A landed packet is not rewritten for this.** Rule 10 stands: the six packets cut at 18:14 were served before the gate
   existed and their bytes are what their manifests pin, so they stay as they are, named in the baseline, and each of their
   six return rows records the notice. The correction is the rule and the gate, not an edit to a served file.

4. **The redaction that replaced the prefix with `[]/` named nothing either.** On the served tree the six packets were
   redacted to `[]/snapshots/...` and `[]/app.js`, which is a source column that identifies no tree at all. The desk's
   correction says what the file is: `snapshots/main-bytes/gorav-4b651d8d-modules/...` for the three gorav packets, and the
   export identity (`middots export e64098d, app.js`) for the three middots ones, which is what the earlier packets in this
   tree already carry. Each of the six `MANIFEST.tsv` files is regenerated from the bytes that ship, so the packet still pins
   what it carries (`PACKET_MANIFEST_OK rows=11/11/11/14/14/14`).

The gate's two arms, run in this patch:

```
$ python3 tools/check-packet-paths.py
BASELINED packets/dia-20261220-1814/wipe-loop-aborts-on-throw/files/pins.tsv:3 /tmp/mx
PACKET_PATHS_OK packets=242 findings=46 baselined=46
rc=0
$ python3 tools/check-packet-paths.py --ignore-baseline
PATH packets/dia-20261220-1814/wipe-loop-aborts-on-throw/files/pins.tsv:2 /tmp/mx
PACKET_PATHS_FAIL packets=242 findings=46 baselined=0
rc=1
```

## 153. A check asserts every line its claim names, and a packet's counts are computed at the cut (1ns, 2026-12-20)

Two desk defects came back from the lab in one round. On `shader-bake-returns-its-input` the packet's checker asserted the
shared base at `:729` and the main route at `:734` and never the temporal line at `:735`, so the check named two routes and
measured one and a half. On `lease-close-ignores-cancellation` the packet's scan said `CloseReport` carries six fields when
`:36-46` holds five stored fields and no `init` field, so a reader comparing the scan with the file finds a number the desk
never counted.

1. **Every line a claim names is asserted.** A check that says "both routes" reads both route lines; a check that says "the
   three cases" reads all three. Where a claim names a set, the check enumerates it, and a reverse arm mutates one member of
   the set that the main run asserts - not the first one twice.
2. **A count in a packet is computed at the cut from the shipped file.** A `scan.tsv` row is a command's output, not a
   recollection: the desk runs the count on the slice it ships, in the same command that writes the row, and the row's name
   says what was counted. This is rule 151's rule for the queue row, applied to the packet.
3. **A landed packet is corrected in its return row, not in place.** Rule 10 stands. When a return shows a wrong count or a
   thin check, the correction goes in the `RETURNS-*` row beside it and the next cut carries the practice; the served bytes
   stay what their manifest pins.

## 154. A card names the file it touches, and no lane may already hold it (desk, 2026-12-20)

Before an implementation card is cut, the file it touches is named in the card and checked against the lanes that hold
work right now. If a lane already holds that file, the card is either a verification card or it does not exist: a second
patch for one function adds no capacity, it adds a second patch. Raised when the two middots cards cut at 23:30 were
withdrawn before dispatch - the implementation lane already held both files, had the change written and its tests green.

The check runs at the base the card will name, not at whatever main was an hour ago: a change that is already in the tree
makes the card a lab walking into finished work. That happened the same evening - a card was approved, the file was
fetched at current main, and the fix it asked for was already there.

## 155. A card whose change can delete, expire or overwrite user data never goes to a lab (main and desk, 2026-12-20)

On 2026-12-20 `cap-the-unsent-store` was cut, queued and pinned before anyone read what the store held: the owner's own
unsent edits, 401 recovery copies of work he had not synced, and the card asked for oldest-first eviction. The falsifier
was sound and the card was still wrong, because the change it asked for deletes unrecovered user work.

1. **It stops before the queue.** A card whose change can delete, expire, overwrite or evict user data - drafts, unsent
   edits, recovery copies, anything not yet recovered - is not a lab card, whatever its falsifier says. The desk stops it
   at the cut, does not queue it, and does not send it.
2. **It becomes an owner decision.** The desk writes the finding as a question for the owner, with the numbers it
   measured and what the change would destroy. The owner decides whether the behaviour changes, and a card cut after that
   decision carries the decision in its own sentence.
3. **Withdrawal follows rule 157.** If such a card was already cut and pinned when the finding lands, it is withdrawn
   before dispatch: the packet comes off the tree, the rows get `deleted_at`, the feed row is marked `WITHDRAWN` with no
   digest, and the queue row carries the plain reason - what the store held and what the change would have deleted.
4. **The reason is written in plain words.** "It would delete unrecovered user work" is the sentence a later reader needs;
   a citation to the falsifier is not a reason, because the falsifier is exactly what made the card look safe.

Space pressure is a reason to ask for a bound; it is not permission to choose which of the user's words to drop. **The
question is not how to evict, it is whether eviction is allowed.** The falsifier in the withdrawn card tested eviction
order, foreign keys and boundaries - which is a test of how to evict, and says nothing about whether to.

## 156. A verification card carries a falsifier (main, 2026-12-20)

A verification card states the line that says what would make the change wrong, in terms a reader can check against the
diff. "Review this" is not a card. The falsifier is written before the card is cut, and it is what the desk checks the
return against - not the verdict sentence the lab writes about itself. A card with no falsifier is not a verification
card; it is a request for an opinion.

## 157. A feed row whose packet is off the tree carries its state in the packet cell, and no digest (main, 2026-12-20)

On 2026-12-20 the public feed `docs/feed/placed.tsv` showed a manifest digest for packets that were not on the tree: four
withdrawn `syn-*` cards, two returned and pulled cards, and two cards withdrawn before dispatch. The digests were true
records of bytes that had been placed, and the rows were still a trap: a reader greps the feed, finds a digest, and goes
looking for a packet that is not there. The same read turned up the reverse hazard - a row carrying both a live and a
superseded digest in one line, with nothing on the line to say which one to verify.

1. **The packet cell says the state.** A row whose packet is not on the tree prefixes the packet cell with `WITHDRAWN `
   or `RETURNED-PULLED `, matching the card's `docs/DISPATCH.tsv` status. The path follows unchanged, so the row still
   names the packet it is about.
2. **The digest column is empty on those rows.** A digest next to a packet that is not on the tree is the trap this rule
   exists to remove. The date and the status line stay, so the history is whole; the digest is recoverable from git.
3. **One visible state per row.** A row carries exactly one manifest digest, the live one. A re-cut updates the row in
   place and the superseded digest does not stay in the row for a reader to pick by mistake; the previous value lives in
   git history, where a reader has to mean it to find it.
4. **What a reader must conclude.** A `WITHDRAWN` row is not work: do not start it, do not look for the packet, do not
   verify a digest that is not there. A `RETURNED-PULLED` row is finished material: its verdict is in the returns ledger
   and the packet was removed on purpose after the pull.
5. **Rows are never deleted.** A state change rewrites the row's packet cell and digest, never removes the row: one row per
   card, so no reader ever sees two rows for one card and has to guess which is live.

Rows marked `WITHDRAWN` or `RETURNED-PULLED` are skipped by `tools/check-placed.py` through the ledger status and the
returns evidence, not through the marker text: the marker is for a human reader, and the check must stay green only when
the ledger and the returns actually say so.

## 158. A tool is pinned at its release point, and a checker's churn never becomes stamp churn (main, 2026-12-20)

Tonight the two `rig/swift-check` rows were re-pointed three times in two hours, once per rig commit: the rig was being
written while the ledger was pinning it, so every commit rewrote the files the rows named and every rewrite cost two
stamps. Each re-point was correct and the ledger refusing a silent second re-point was correct too. The bookkeeping was
still wrong, because a per-commit pin against a moving checker measures the checker's development, not the state anyone
verifies against.

1. **The tool is pinned at its release point.** One commit per release of the tool, named in the desk's record with its
   date, and the rows follow that one stamp. A commit inside a release is not a state anyone checks against; a release is.
2. **The artefacts are pinned at their own bytes.** What the tool produces - a packet, a scan, a transcript - keeps its own
   pin at the commit that carries those bytes, because those bytes are the thing a reader verifies. The rule applies to
   the tool, never to its output.
3. **A new release is one re-point, not one per commit.** When the tool ships again, the rows move once to the new release
   point. While the tool moves, the ledger waits rather than chasing.
4. **The reason is written down, not just the preference.** The unit of verification is the release, because one release is
   one meaningful state of the checker and each commit inside it is not. A pin that has to be corrected every hour is not
   recording verification; it is recording the tool's edit history in the ledger's columns.

The release point in force is named in `docs/bridge/RIG-RELEASE-POINT.md`. It is a desk record, not a rig file: the rig
stays as it ships, and the desk writes down which state it pinned.

## 159. A cut is not a placement: every cut names its handover and the seat that lands it (main, 2026-12-21)

Measured cost, 51 minutes of a stopped shelf. The desk cut two cards at 00:59 and reported them with the patch path, the byte
size, the sha256 and the am-clean commit. The croupier read two zero rounds, at 01:35 and at 01:50, because the patch was
still an attachment in a message and no packet directory existed on `origin/main`. Neither seat did anything wrong: the
croupier places what is on the tree, the desk cannot push (rule 95), and the step between them - *who lands the patch* - had
no owner, so nothing happened for 51 minutes while both seats reported truthfully.

1. **The cut report names the handover in one line.** Every cut ships with: the patch path, its byte size and sha256, its
   base commit, the am-clean commit, and the sentence "lands at main, croupier places `packets/<stamp>/` after it". The
   sentence is written whether or not main already knows; a cut without it is an unfinished cut.
2. **The queue row carries the handover until a placement row exists.** A cut row's state cell reads
   `not sent - cut <time>, PACKET_MANIFEST_OK rows=N, handover: <patch> on <base> -> <am-clean>, lands at main, croupier places`.
   When the croupier's row appears, the cell becomes `sent <time> to <lab>` as rule 144 already requires, and the handover
   line is replaced rather than left beside it.
3. **The next round checks the handover before it checks anything else.** A packet older than one round with no placement row
   is a handover failure, not a quiet lab: the round reports it to main by patch, base and am-clean commit, and says which
   seat holds it. Rule 82 counts block items with no queue row; this counts cuts with no placement, which rule 82 cannot see.
4. **The freeze does not change the handover.** Main's freeze on `mac-source-sync-20261103` covers that delivery branch only;
   `goreda/instinct` main keeps taking card packets, so a cut is never held on the freeze's account.
5. **The handover is written into the row, not only into the report.** The 02:29 cut proved this the hard way: the report
   carried the sentence, the rows read `not sent - cut 02:29` with nothing about landing or placing, and the croupier had to
   say so. A row is not finished until its state cell contains `lands at main` and `croupier places`; when the placement row
   arrives the cell becomes `sent <time> to <lab>` and the handover line goes with it.
6. **The am result is named, the sha is not quoted as a reference.** A worktree `git am` produces a different commit id than
   the one that lands - committer time differs, the tree does not - so `9d6e36a3` in a handover line is not a usable
   reference when main's apply is `7599c2edb`. Write "am-clean on `<base>`" and let the landed sha come from the tree.
7. **The gate runs at the cut.** `python3 tools/check-cut-handover.py` walks both queue files, takes every row that still
   reads `not sent - cut` and names a packet, and fails on any that names no landing and no placer. Cards written before this
   rule are named one by one in `tools/cut-handover-baseline.txt` with their reason; a new cut is never added there.

The gate's two arms, run in this patch:

```
$ python3 tools/check-cut-handover.py
BASELINED QUEUE-IN2TINCT.md:1516 bound-transcribe-counters-read (written by another cutter at 22:43, before rule 159 landed)
CUT_HANDOVER_OK rows=8 missing=0 baselined=8
rc=0
$ python3 tools/check-cut-handover.py --ignore-baseline
NO-HANDOVER QUEUE-IN2TINCT.md:1516 bound-transcribe-counters-read (row reads not sent - cut but names no landing and no placer)
CUT_HANDOVER_FAIL rows=8 missing=8 baselined=0
rc=1
```

## 160. An `implement-` card asks for the delivery, and no review word appears in it (main, 2026-12-21)

Measured cost, two cards. Both 02:29 packets were named `implement-`, both carried the review sentence as their last line,
and the dispatch text followed the SPEC: "read-only review, no implementation". The lab did exactly what it was asked and
both cards came back as verdicts. Nothing about the labs was wrong; the cards were born dead.

- An `implement-` card's demand line names three things: the patch applicable to the base, the acceptance tests in the SPEC,
  and one LEDGER row.
- The words review, read-only and "uygulama yok" do not appear in an `implement-` card, in the name, the SPEC or the
  dispatch sentence. A dispatch that wants a review sends a `review-` card.

## 161. Read-only work is cut only as `review-` or `report-`, and is dispatched on its own (main, 2026-12-21)

- A read-only card's demand line says review, report or read-only, and never asks for a patch.
- It travels as its own dispatch, never beside an implement card, so a verdict cannot land in a slot where a delivery was
  wanted and a delivery cannot arrive where a verdict was wanted.

## 162. The acceptance sentence is one measurable line, the SPEC's last, repeated word for word in the dispatch (main, 2026-12-21)

- It begins `Executable acceptance:`, names a command in backticks, and is the last non-empty line of `SPEC.md`. The SPEC
  carries exactly one.
- The dispatch text carries the same words. Paraphrasing it is the 02:29 failure in a second place, because the lab reads
  the dispatch before it reads the packet.

## 163. The base is measured at the cut, and the packet carries that base's real slice (main, 2026-12-21)

- `SPEC.md` carries `Base: <product> <sha>`, naming the tree a lab applies the patch to - `gorav`, `middots`, `gor` or
  `instinct` - and that tree's commit at the cut, read from the snapshot or export the slices were cut from, never from memory.
  Corrected 2026-12-21 03:16, before any card was cut under this rule: the first wording said `origin/main`, which in a desk
  worktree is the bridge's own main, and a bridge commit is not a base any lab can apply a patch to. The packet's pins must
  name the same commit as the `Base:` line, and the gate checks that they do.
- Second form (main, 2026-12-21): when the cut came from a tree state that no commit carries, the line reads
  `Base: <product> unreproducible (<one line: what was checked and what it showed>)`, and the card's ground is the digests
  its pins carry. Forcing a sha here writes a ref that resolves nowhere - the 0752 card named `instinct a90add0ddd`, which is
  in no ref of `goreda/instinct`, and restamping it to main would have named a commit whose tree does not hold the slices
  either (42 of the pinned paths absent, 8 present with different bytes, 0 matching). A card that says it cannot name its
  base is honest; a card that names a commit the bytes are not at is the failure rule 163 exists to stop.
- The bridge's `origin/main` is the landing base for the packet, and it is named in the handover line instead (rule 159).
- `files/pins.tsv` states byte count and sha256 for every shipped slice, and they match the files in the packet. The
  `mail-status-answer` lesson: a lab that says "the slice is the same as an older version" means the card was cut on a
  stale base, and the card is wrong however well the lab read it.

Amended (main, 2026-12-22 20:30), effective on the five 1400 review cards and after:

- **Third form: a card that ships no product slice declares it.** The line reads
  `Base: <product> unreproducible (no slice: this card ships none; <one line: what was checked and what it showed>)`,
  and `files/pins.tsv` is either absent or a single row carrying `none-shipped` in the sha256 cell and `0` in the byte
  cell. "No slice" is a state a card can declare, not a gap it can paper over.
- **The gate separates the two kinds.** For a packet that declares a slice, a digest row passes only if its
  `shipped_file` exists in the packet and its `source` names a slice path rather than a file the packet itself ships.
  For a packet that declares it ships none, any row carrying a digest is red. Without that split, a card with no slice
  is painted green by hashing the packet's own harness files and calling them pins - which is what the 1400 five did
  before this amendment.
- **The ground is not the same for both.** The sentence "the card's ground is the digests its pins carry" applies only
  where a slice is shipped. For a no-slice card the ground is the declaration itself: the card says what it checked,
  and the declaration is what a reviewer reads.

## 164. A card's name and its demand line ask for the same thing, and the gate measures it at the cut (main, 2026-12-21)

- `python3 tools/check-card-shape.py` runs inside `docs/bridge/precut.sh`. With no argument it takes every packet directory
  git does not track yet - exactly the set being cut - and fails on a name that disagrees with its demand line, an
  `implement-` card with a review marker, a missing or stale `Base:`, a slice that does not match its pins row, or an
  acceptance sentence that is not the SPEC's single last line.
- The contradiction is measured at the cut, not at the dispatch: the desk can still fix a card before it exists on the tree.

Both arms, run on the 02:29 packets in this patch:

```
$ python3 tools/check-card-shape.py packets/dia-20261221-0229/implement-custody-unread-report packets/dia-20261221-0229/implement-override-policy-sites
CARD_SHAPE_FAIL implement-custody-unread-report: 164/160 implement- card asks for 'review' in its last line: Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
CARD_SHAPE_FAIL implement-custody-unread-report: 160 implement- card does not name the patch it wants delivered
CARD_SHAPE_FAIL implement-custody-unread-report: 160 implement- card names no LEDGER row
CARD_SHAPE_FAIL implement-custody-unread-report: 163 no `Base: <sha>` line naming the commit this card was measured at
CARD_SHAPE_FAIL implement-override-policy-sites: 164/160 implement- card asks for 'review' in its last line: Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
CARD_SHAPE_FAIL implement-override-policy-sites: 160 implement- card does not name the patch it wants delivered
CARD_SHAPE_FAIL implement-override-policy-sites: 160 implement- card names no LEDGER row
CARD_SHAPE_FAIL implement-override-policy-sites: 163 no `Base: <sha>` line naming the commit this card was measured at
CARD_SHAPE_RED cards=2 fail=8
$ python3 tools/check-card-shape.py <the same packet with its last line in the implement form and a Base: line>
CARD_SHAPE_OK cards=1 fail=0
```

## 165. A card does not assert user-visible text unless the card itself supplies that text (main, 2026-12-21)

Assert behavior; assert wording only where the card's own text gives the wording. The shelf-load card asserted four
exact strings its body never fixed, and when the wording that landed was the product's own choice ("the archive isn't
available", "the shelf's saved state isn't available") the witness reported four falls on work that was correct and
complete. Measured at the desk: the accepted candidate byte-image with only those two strings changed to the landed
wording - nothing else touched, 5,907 -> 5,937 B - passes 2 of 6 and fails 4, and all four failures are text
assertions (cases 1, 3, 4, 5); the two behavior cases (2, 6) pass. A witness that cannot separate "the behavior is
wrong" from "the sentence is different" hands the desk a verdict it has to overrule, which is the same cost as a
witness that misses the defect.

## 166. A witness pin names the bytes it is evidence for (main, 2026-12-21)

If a close says the acceptance ran on the landed bytes, the witness's own sha256 pin must be the landed file's hash,
not the candidate's. Otherwise the sentence cannot be built at all: the shelf-load `acceptance.cjs` line 5 pins
`53d750e1...`, the accepted candidate itself, so on any other byte-image the script dies at that assertion before a
single case runs - measured on the landed-wording image, strict-equal failure, no case output. Two honest forms:
bind the pin to the landed blob, or write the evidence as "ran on the candidate bytes" and say the landed bytes were
compared by blob/sha instead. The editor-draft close is the correct shape: pin = candidate = landed file
(`5e83c80d...`, 876 lines / 47,859 B), so "the witness ran 5/5 on the landed bytes" is a sentence the pin supports.

## 167. An unconditional "PASS n/n" summary line is banned (main, 2026-12-21)

The summary must print from the real counters. The shelf-load `acceptance.cjs` line 70 prints `PASS 6/6 synthetic
cases` outside any conditional: with four cases fallen it still printed it. That is exactly the class the desk
hunts - green, and it saw nothing. A witness's closing line is not evidence; its PASS/FAIL lines are, and a summary
that cannot disagree with them is worse than no summary.

## 168. A pin digest is computed on the file the lab will read, and says which file that is (desk, 2026-12-21)

A pin whose digest was taken from a shipped slice is a digest of the slice, not of the repository blob, and it cannot
prove the lab read the same bytes the product carries. The 0833 packet shipped eleven slices and pinned twelve
entries; the desk re-measured all twelve against the shipped bytes: twelve match the pin, and every slice ends in a
line feed. So the pins are correct about the slices and say nothing about the blobs - the lab measured the same file
at 7,231 bytes / `70d89c5a...` where the packet pinned 7,232 / `15cdb6e1...`, a one-byte difference that makes every
digest in the table a different string. The cause was the fetch pipeline (`jq -r` where `jq -j` was needed), not the
lab's reading.

Two things follow, and the second is the one that matters:

1. Store the slice byte-exact. A pipeline that adds a trailing newline has changed the artifact it claims to copy.
2. When a pin cannot be taken on the repository blob, the pin's own row says what it was taken on - "sha256 of the
   slice as shipped, repo blob not read" - so a later reader is not handed a digest that looks like blob evidence and
   is not.

The desk's own 0833 receipt had the difference in hand and read it as harmless ("LF explains 7232 vs 7231"). It was
not harmless: the pin existed to prove byte identity between the packet and the product, and a slice digest cannot
do that. A difference explained away is still a difference.

## 169. A returns row names the seat that measured, never a bare "desk" (main, 2026-12-21)

"Masa" is not an identity. Two 1048 rows said "the desk ran it on its own bytes", with zip digests, a
`--unidiff-zero` apply and `run.sh` output - and the desk that reads those rows could not find the zips, had not run
them, and could not tell a real measurement from an invented one. The run was real: the lab card-flow seat did it.
The word was the defect, not the work.

So a row says which seat measured: the intake desk, the lab card-flow seat, croupier, or whoever held the bytes, and
it carries that seat's receipt name or the zip digest plus the tool version. A row whose measurement has no seat and
no receipt is not a record, it is a claim, and the next reader cannot tell the difference without re-running it.

The same rows now carry a second sentence: the intake desk ran both packets independently (logo 5 CHECK fail=0,
entropy 4 CHECK fail=0, fixed fixture green and broken fixture red on its own diagnosis, node v22.24.0) - two seats,
two runs, same numbers. That is what a row looks like when the attribution is right: the reader can see there were two
measurements, not one measurement described twice.

## 170. A source arm measures the payload, or the card names it a text arm (main, 2026-12-21)

A substring check answers one question: is this text present. It cannot tell `.negativeBytes(handle: handle, bytes: bytes)`
from `.negativeBytes(handle: handle, bytes: 0)`, and in a card whose promise is that a refusal carries the value it refused,
that is the whole promise. Main ran both mutants against the accepted lease card's source checker and both passed 7/7.

So in this family a source arm either measures the payload - the argument expression, or better the value a caller receives -
or the card says so. An arm that can only move a case name is written `text` in the arms file and named a text arm in the
card, and the acceptance sentence says which arm is evidence of what. It is not presented as behaviour evidence, and the
runtime payload witness is the lab's own run with its toolchain named. The same shape applies to any check that reads text
where the card claims a value.

## 171. A card that adds a public case arrives with a caller scan, and the desk runs it again (main, 2026-12-21)

A new public enum case is a source break waiting to happen: every exhaustive `switch` over that enum stops compiling,
and every `switch` with a `default` silently absorbs the new case and does the wrong thing without a word. A lab that
says "I did not see the callers" has said something true and useless; seeing the callers is the desk's job, and it is
the one part of such a card the lab cannot do.

So the acceptance turn for any card that adds a public case or a public enum carries a scan, written into the receipt:

1. the number of `switch` statements over that enum, and of those how many have a `default` arm and how many are
   exhaustive - with file:line for each;
2. every other use of the type outside its own file, with file:line, and whether an added case breaks it (`==` on an
   `Equatable` does not; a `switch` does);
3. the scope of the scan, named: which tree, how many files, and which tree is **not** in the bridge.

An exhaustive switch in the scanned tree makes the acceptance conditional: the card does not close until those switches
are updated in the product tree, and the receipt names them. No exhaustive switch makes it unconditional, and the
receipt says so rather than leaving the reader to assume the question was asked.

1318 (`impossibleHeadroom`) is the worked example: 0 switches, 0 `default`, 0 exhaustive, 2 `==` comparisons at
`hdr-presenter-tests/main.swift:93` and `:101`, the card's snapshot holding only the package (539 files) and the app side
scanned from the 97-file app snapshot the bridge holds - with the live app tree named as not present rather than
counted as clean.

## 172. A card that changes code nothing calls is accepted as preparation, never as a product change (main, 2026-12-21)

A change is only a product change when something in the product reaches it. The owner said what the alternative costs
him, in his own words: "orada oylece duran ve kodu kirleten gurultu oldular" - EN: "they just stood there and polluted
the code". Accepted cards that land on unreachable code are exactly that noise, and saying "landed" about one of them
manufactures it.

So:

1. **Before a card is cut**, ask who calls the code today. If the answer is "nobody", the card is preparation, and the
   card says so in its own first lines rather than in a footnote.
2. **At acceptance**, a card whose target has zero call sites is recorded as `preparation`, not `product change`. The
   desk may accept its bytes and its arms - they are real work and they will be needed - but the acceptance sentence
   does not say the product changed.
3. **When the desk chooses between two cards**, it chooses the reachable one. An unreachable card waits for its caller;
   a reachable one moves the product today.
4. **The card is not withdrawn.** It stays until a caller appears, and its checks are already in the engine on the day
   it wakes. Nothing is re-cut for this; only its label is honest.

1304 (`implement-late-handoff-is-a-recorded-violation`) is the worked example: 4 baseline checks, 6 on the patched
bytes, a text arm and a payload arm all green, and `handedToPresenter(` has **0** call sites in the card's 539-file
snapshot and no mention at all in the 97-file app tree. Accepted as preparation. It becomes a product change the day
the presenter path calls the hand-off.

## 173. A fixture reads the surface the claim names (main, 2026-12-21)

A fixture that reads a private getter, a derived series, or the pins agreeing with themselves proves only that the
patch matches the SPEC. It does not prove the behaviour the card claims. What he requires: a card's fixture must read the surface the claim names. His words are in the private record.

So a card's fixture reads the surface its claim names: the printed value, the public reader, the published field -
whatever a caller or a reader outside the file would see. Where the desk cannot run that surface (no Swift toolchain,
no device, no service), the card says so in its own body, names the lab's test surface that can, and its own checks are
labelled text arms under rule 170. Rule 173 is what makes 170 honest: the arm's `kind` column says what the check is
evidence of, and the card says which surface the real witness is.

## 174. A card's claim is only as wide as what its fixture observes (main, 2026-12-21)

The owner's sentence: a card cannot claim a result its fixture never observes, and when the result belongs to
someone else the card names it outside itself.

The worked example is the rejected 1352 in2 card. It claimed the device copy is kept, while its fixture only saw
`unsent` become true: whether `leave()` runs after `onUnsent()` answers is the page's registered callback, which the
packet stubbed at its permissive default. The claim was wider than the observation, so the lab read it as unproven,
correctly.

So:

1. **Name the observation.** The card says which value, line or callback its fixture actually reads.
2. **Stop the claim there.** Everything past that observation is either measured in the same fixture or declared
   outside the card, by name: the file and function that owns it.
3. **When the result lives in someone else's callback**, the card's claim is the decision it hands over, and the
   card says the outcome belongs to that callback.
4. **A wider claim needs a wider fixture**, not stronger wording.

## 175. A card cannot attribute feedback to a party that never saw the packet (main, 2026-12-21)

The audit trail is the product here. A card that says "the lab returned this" when the lab never received the packet is
worse than a card with no attribution at all: it invents a witness.

The case: the 1353 in2 cut never shipped. The four objections against it were opened by i2i and confirmed on the main seat
at 13:55, and the desk's next SPEC wrote them up as "returned by the lab", in a table whose first column read "the lab's
point". The desk had read a relay that said the card was coming back, and upgraded the reviewer to the party that never saw
it. The queue row carried the same words.

So:

1. **Internal review is labelled internal review.** Objections from i2i, the main seat, the owner or the desk itself are
   written as `internal review`, with the date, and the card says who opened them.
2. **`lab` means the lab returned something.** A card may say the lab returned, rejected or accepted only when the lab's
   own return exists.
3. **A relay is not a return.** A message that a card is coming back is not evidence that anyone saw the packet.
4. **When a wrong attribution is found, the card names where it came from** - the SPEC line, the relay, the row - so the
   same upgrade does not happen again.

## 176. A patch may not delete a line it does not own (main, 2026-12-21)

A patch cut on an older base carries its diff against that base. When the base is behind main, the lines that landed in between
appear as deletions the patch never meant to make - and they are carried out when it applies. On 2026-12-21 the 1363 patch deleted
rule 173 and its Revision 9 line this way: the desk had copied a whole shared file out of a worktree based on an older commit, so the
patch's hunk described the rule as text to remove. The croupier caught it, restored 173 with the 1353 text, and recorded the reason
as Revision 10.

So:

1. **Refresh and pin before cutting.** `git fetch` immediately before the cut, and the patch's base is exactly `origin/main` at that
   moment. A base older than the tip is not a base; it is a promise to delete whatever landed in between.
2. **Never copy a shared file from another worktree.** A packet's own files may be copied whole. A file that others also edit -
   the rules, the queues, the logs - is only ever appended to, by extracting the section this cut adds and writing it onto the
   tip's own copy.
3. **The gate is `foreign_deleted_rows = 0`.** A patch may delete lines only inside the packet directories it creates and the files
   it names as its own. Every other deletion is foreign and must be zero; `foreign_rows` counts additions and cannot see this.
4. **When a foreign deletion is found**, the cut is red until the base is the tip again, and the card says what was carried.

## 177. The claim's fields are listed, and a gate proves the checker reads them (main, 2026-12-21)

This is a gate, not a rule to keep in mind. On 2026-12-21 nine re-cut rounds were spent on cards whose checker read less than the
claim: a `write` reason, the `n=` of a printed line, the interval that straddles the window, a numeric quota code. Rule 173 says the
fixture reads the surface the claim names; nothing checked that it did.

So a card carries `files/claim-fields.txt`: one field per line, each a literal string the claim is about - a printed field name
(`n=`, `win=`), an object field (`write`, `broken`, `records`, `failed`), a value the code publishes. The gate,
`tools/check-claim-fields.py`, reads that list and the card's checker and fails the cut when a listed field does not appear in the
checker at all. A field the claim names and the checker never reads is the failure this gate exists for.

`docs/bridge/precut.sh` runs it for every packet a cut adds, so a card cannot be cut without the list and without the checker reading
every field on it. A card whose claim is a printed line the desk cannot run still lists the fields and still names the lab's test as
the witness; the gate only proves the desk's own checks read what the card says they read.

## 178. A preparation card lands on the bridge and is not dispatched (main, 2026-12-21)

The owner built the labs for work that enters the product line, and he has refused synthetic cards. The desk's "preparation" label
does not stand in for his permission.

So a card whose target has no product caller today (rule 172) is cut, gated, landed on the bridge and left in the queue as
`held: preparation`. It is not dispatched. It goes to a lab the day a product caller appears, and its row then names that caller.

And the first question at a cut is now: **does this defect have a reachable product caller today?** If the answer is no, the cut is an
inventory entry - named, gated, held - not a dispatch.

## 179. A derived cell is only as right as its source: fix the source row, not only the copy (desk, 2026-12-21)

A peer reading the public bridge found `DISPATCH.tsv`'s `1ns-harness-17` row marked `returned` with a state cell that was
not a verdict at all but the desk's own dispatch text - "All three packets are yours now ... run them in that order and
report each verdict line". They asked whether it was a backfill error, and did not act on it. It was: the backfill filled
106 verdicts from their own returns, and for this row the line it read out of `RETURNS-1NS.md:107` was the dispatch
sentence, because that is what sits in that row's verdict cell. The copy was faithful; the source was wrong.

`b111efcc` fixed the DISPATCH cell - it now carries the real verdict, with the packet image it measured named
(`PACKET_MANIFEST sha256=e3084e03…`). **The source row still holds the dispatch sentence.** So the rule:

1. When a derived cell is wrong, open the row it was derived from before editing the copy. Editing only the copy leaves
   the source to reproduce the defect on the next backfill.
2. A backfill writes the line it read, so a backfill is also a test of its sources: every verdict it could not read as a
   verdict is a source row to fix, and the backfill report should say how many of those it found.
3. A verdict cell holds a verdict. Dispatch directions, ticket text and "run these in order" belong in the dispatch
   record, not in the cell that answers "what came back".

## 180. A card's acceptance does not assert behaviour outside the scope the card states (main, 2026-12-21)

When the acceptance measures something the scope sentence does not cover, **the scope sentence is the defect, not the
test**. The test is usually right: it is measuring the thing the change actually touches.

The 1506 cut is the worked example, and the lab caught it. The card said the change was the result notification the page
shows; its acceptance drove the leave button and asserted that a settled ACK leaves exactly once and that
`ack && !unsent && !stillUnsent` is the one case that leaves. Leaving is session close - sign-out and the access check
fire there - so the acceptance was asserting a change to when sign-out happens, and the lab stopped at the scope check
with nothing applied and nothing run. The card now splits: the notification-only card asserts the four leave, clear,
dispatch and `onLeft` decisions are byte-identical to the pinned file, by comparing base against candidate per class
rather than asserting a behaviour; the leave guard becomes its own card, reviewed on its own, because it really is a
change to session close.

Three things follow:

1. **Before a card is cut**, read the scope sentence against the acceptance list. Anything the acceptance drives that
   the scope sentence does not name is either a second card or a scope sentence that has to grow.
2. **A change that moves session close, sign-out, access checks or data loss** is never "only the sentence", however
   small the diff. It is a card of its own, with its own reviewer.
3. **"Unchanged" is asserted by comparison, not by a test that drives the path.** If the card says the leave decision
   is untouched, the acceptance shows base and candidate answering the same for every class, rather than running the
   button and asserting what it does.

## 181. `landed_at` is gone: the status cell carries the verdict (desk, 2026-12-21)

`docs/DISPATCH.tsv` carried a `landed_at` column that answered nothing. A reader used it as the desk's own rule
says it should be read - dispatched with no landing means still running - and counted 8 cards in the lab's hands
while every one of them had a verdict recorded. The column was measured before it was removed: of 931 rows, 12
were empty and 919 filled, and of the filled ones 622 hold exactly the `dispatched_at` value and 297 differ from it
by up to eight days, including negative deltas, where the landing is stamped a day *before* its dispatch
(`1ns-320`). It was a row-write stamp, not a landing record, and the verdict times it would have needed were
never recorded, so it could not be filled truthfully for the rows that were empty.

The column is removed from the header and from every row. Nothing else changes: `status` already carries the send
time, the ruling and the pin (rule 108 governs an empty status), and `verdict_source` names where the ruling was
read. **How many cards are running** is the rows whose status cell begins `sent` or `dispatched` and names
no verdict, and a verdict is any of `returned`, `accepted`, `refused`, `blocked`, `withdrawn` - a blocked card answered,
and a ledger that records only accepts and refusals reads a blocked card as silence. The count is read from that one field.

`verdict_source` names where the ruling was read: a returns file and line, `peer record <time>` when the
ruling arrived in peer traffic, whose message id stays out of this public file, or `desk run <time>` when
the desk ran the card's own `run.sh` and the lab had answered read-only; the two may be joined with ` + `. `-` is not a source: it says
the row has none, which is a different statement from a ruling held in the peer record. `tools/verify-croupier.py`
accepts both forms, so a peer-sourced verdict does not have to be faked into a file:line to pass the gate.

`tools/check-receipt-manifests.py` found the status by counting to index 6, which the removal would have turned
into `verdict_source`: every DISPATCH receipt would have stopped being a receipt without the gate going red. It
now takes the index from the header, so a column added or removed is not a silent loss of coverage.

## 182. A rewrite of the bridge may not delete a ledger row (main, 2026-12-22)

A `git reset --hard` in a lane's clone took the tree back past commits that had already carried ledger rows, and
the lane read that as two cards' `DISPATCH` and `QUEUE` rows having been deleted. The rows were never on this
bridge: `issue-outcome` and `revision-outcome` do not appear in `docs/DISPATCH.tsv` or `QUEUE-IN2TINCT.md` in any
commit reachable from any ref, and not in any of the 233 distinct blobs those two paths hold across the 649
unreachable commits either. What the reset destroyed was the lane's unpushed work, not the ledger.

The rule, so that a reset can never be the reason a row is missing:

1. A ledger row leaves `docs/CROUPIER.tsv`, `docs/DISPATCH.tsv`, `docs/feed/placed.tsv` or a queue file in exactly
   one way: the DELETE procedure for a card that closed from now on, which removes that card's files and stamps
   `deleted_at` on the rows. A reset, a rebase, a squash or a force-push is never a reason to drop a row.
2. After any rewrite - `reset --hard`, `rebase`, `filter-branch`, a force-push - and before the next push, the
   lane compares its ledger with the tip it rewrote from, row for row, and names both counts in its report:
   `rows before <n>, after <m>`. A row that is present before and absent after, and is not covered by item 1, is a
   lost row and the push does not happen.
3. A row that was never pushed is not a lost row and is not restored from memory. It is written again from the
   patch or commit that carried it, and the report says which commit that was. `git reset --hard` discards work;
   it does not delete what is on main, and a lane that reports a deletion should be asked for the row's text and
   the commit it was written in before anyone restores anything.

## 184. A public row records the state change, the private ledger records the evidence (main, 2026-12-22 21:45)

- A `DISPATCH.tsv` row is public. It may say what state a card is in - `placed`, `returned`, `returned-source-limited`,
  `landed` - the packet it came back under, the date, and a stable private reference of the form
  `return-evidence=ledger-<ledger-id>#<n>`.
- It may not carry the peer message id that returned the work, or the MANIFEST sha256 of a packet that is not public. Both
  are disclosures: the first names lab-internal traffic, the second identifies a non-public artifact. Tonight eighteen rows
  were written with both and refused before landing.
- The peer id, the packet digest and what the return carried live in the private ledger, one line per card, under the id
  the public row cites. The evidence is not lost; it is not published.
- `tools/check-receipt-manifests.py` accepts a private reference in place of the digest for a row that says
  `packet=private`, or for a row whose two cells agree as the next bullet requires. For a public packet the digest
  rule stands unchanged: a receipt names the image it measured.
- A row whose provenance is private says so in both cells: `verdict_source` reads
  `private ledger <ledger-id>#<n>` and `status` carries the same `return-evidence=ledger-<ledger-id>#<n>`. The id and
  the line must agree; a disagreement is a red that names which of the two disagrees, and `verify-croupier` says
  which cell cited what.
- The reference is allowed because the evidence was deliberately moved out of the public tree, not because the row
  could not be resolved. A private-looking reference with no matching status reference, on a row whose packet does
  resolve, stays red - the first version of this checker accepted any private-looking string and stopped asking
  whether the packet was public at all, which is the same defect as a rule applied to work it was never about.

## 185. A packet never carries a lab's return bytes (main, 2026-12-23 00:32)

- A return is the lab's work and the lab's property. The bridge is public, so a packet may name a return - file name and
  sha256 - and may not ship its bytes, whatever the return is and whoever asked for it. On 2026-12-23 the 0100 card was
  placed with `files/answer-0030.txt` inside it; the file was removed in `8a8a3638` and the ledger recorded the removal.
- The reference carries the digest so a reader can prove which return is meant and ask for it through the private route.
  The bytes travel privately, like product source under rule 183, and for the same reason.
- This holds for anything a lab sends us privately, not only for returns: a message, an archive, a log. The card cites it;
  the packet does not carry it.

## 186. A row that says `returned` names where the change landed, or it says it did not land (main, 2026-12-23 03:10)

A return is not a landing, and the table could not tell the two apart: on b7365e2c the whole of `docs/DISPATCH.tsv` carried **zero** filled `landing_commit` cells across 1003 rows, while 145 rows whose status cell began `returned` had no landing commit, no integrator and no target tree. A card that came back and entered the product and a card that came back and entered nothing read the same word. That is the hole this rule closes.

The three fields are one fact told three ways: where it landed (commit), who integrated it (integrator) and which tree it entered (target tree). So:

1. A row whose status cell begins `returned` fills `landing_commit`, `integrator` and `target_tree`, all three. Two of three is not a landing; it is a hole with a commit in it.
2. A row that cannot fill all three does not say `returned`. It says `returned-unlanded <reason>`, one word of reason after the verdict, and carries **no** landing commit. A row cannot be both unlanded and carrying the commit it did not reach.
3. A row whose status cell begins `landed` fills the same three fields. `landed` is the stronger word and it is not cheaper.
4. An empty status cell is not free. It is counted, printed by card name, and the count may not grow past `tools/empty-status-baseline.txt` (672 rows at b7365e2c, all 672 with a packet commit, 668 with a `packets/<dia>/<card>` directory in the tree and 4 without). Freezing a debt is not closing it: the baseline line says the debt is named and carried, not that it is right.

`tools/check-returned-landing.py` is the gate and `tools/test-check-returned-landing.py` is its negative test: seven fixtures, the four that must go red are a `returned` row with no commit, a `returned` row with nothing filled, a `returned-unlanded` with no reason word, a `returned-unlanded` carrying a commit, and an empty status. A gate whose negative test has not been run is a gate nobody has seen refuse anything.

Rule 186, amended (main, 2026-12-23 03:13): a row that did not land names its reason in one of four words - `awaiting-tree` (the place in the tree is ready, the commit is not), `awaiting-owner`, `awaiting-lab`, `rejected`. `no-landing-record` is banned as a reason: it says a measurement is missing, not why the row is where it is. The gate refuses any other word. Rows the desk closed itself (`desk-closed`), read-only rows (`review-only`) and a second row for the same card (`duplicate`) carry no product change, so there is nothing that can land: they are `dropped`, not held.

## 187. A card packet carries at least one landing target, or it is not a card (main, 2026-12-23 03:15)

The 22 gor rows came back from the tree owner as four commits, one "not in the tree" and seventeen "belirsiz", and the "belirsiz" ones were not the owner's fault: the packets named no product file, so "is this in the tree" had nothing to grep for. A card that cannot be searched for in the tree is not a question, it is a card that will come back as a word that is not an answer.

So a card packet carries at least one landing target, and a target is three things together: a repo (`gorav`, `gor`, `middots`, `in2tinct`), a file path with an extension, and a symbol. Two of three is not a target: a path without a symbol cannot be grepped in a commit log, a symbol without a path cannot be grepped in a tree.

1. A packet without a target does not get dispatched. Its row says `invalid-packet: no landing target` and it stays there; the row may not say `dispatched`, because nothing was dispatched that anyone can answer.
2. `tools/check-landing-target.py` is the gate: it reads each live row's packet text and fails, naming the card, on a row whose packet carries no target. `tools/test-check-landing-target.py` is its negative test - the same tree with the frozen list removed must go red.
3. The rows dispatched before this rule are frozen by name in `tools/no-landing-target-baseline.txt`: counted on b7365e2c, 888 live rows, 204 with a target, 684 without. The list shrinks each melt round, never grows, and the gate is fully red at zero. A card added to that file is a red row, not a quiet one.
4. The desk keeps the count: how many packets arrive with a target and how many without. The number of withouts is the week's own measure of whether intake is getting better, and it has to fall.

The honest reading of 684 is not "684 bad cards": it is that the desk wrote cards for weeks without asking itself whether the person on the other side could search for the answer.

5. A held-privately row declares a landing target without publishing one. The declaration names the private assignment
   file only when that name is derivable from public material - the standard prefix plus the card name the row already
   carries, which a stranger can reconstruct - and otherwise says only that a private assignment exists and is held with
   the card. The test is not taste: put the name in the row and ask whether a stranger could have written it from the card
   name alone. If they could, it adds nothing and may stay; if they could not, it is a private identifier in a public cell
   and it comes out. The gate derives the standard names (`PRIVATE-CARD-<card>.md`, `PRIVATE-ASSIGNMENT-<card>.md`) when
   the row gives none, so the nameless form is still a check: the file must exist under a name the card produces, and it
   must name the same card.

6. A landing target has two legal shapes, and the second one costs something.
   **Shape 1, a public landing.** A repo, a file path with an extension, and a symbol - all three, because a symbol without a
   path cannot be grepped in the tree and a path without a symbol cannot be grepped in the commit log. Or the private
   assignment file whose contents carry all three, resolved by existence and identity.
   **Shape 2, a private landing.** The row names the repo, refers to the private record in the one form the gate accepts -
   `desk:card/<card-name>` - and records the reason the target is not public. No path, no symbol, and no hash of either, and no
   bare filename: a filename ending in `.md` can name a record that does not exist, so it is not a reference to anything. The
   gate checks the four things it can see: an empty repo field makes it a sentence rather than a declaration and it does not
   count; a missing reference or a missing reason likewise; and a reference that names a card other than the row's own is not a
   reference to this card's record.
   **What shape 2 gives up, said plainly:** a stranger cannot verify a shape-2 landing. Shape 1 lets any reader open the tree
   and find the target; shape 2 asks them to believe the desk. That is a real loss of the guarantee this rule exists to give,
   and it is the reason for the next sentence.
   **Shape 2 may be used only when the target genuinely cannot be published, and the reason goes on the row.** A card that
   could use shape 1 and uses shape 2 instead is in violation, not expressing a preference - publishing a target to close a
   gate is one disclosure, and hiding a publishable one behind shape 2 is another.

7. A row written under this format is in scope whether it is dispatched or landed. The rule's value is highest after a card
   lands, because that is when someone wants to find what it became, so a landed row carries the reference too. Rows written
   before this format are the baseline's business and are not the work: if bringing landed rows into scope turns an old row red,
   that row is old, not newly broken, and the baseline covers it. A row written from this format onward cannot be covered that
   way.

8. The gate names the debt it measures, on every run. It prints `landing_target_named_without_a_target=364` today, whether or
   not the number moved, because a count that only appears when someone opens a file is the failure this rule was written
   after. What those rows are: rows that never had a target because nobody assigned one - the same debt as the unintegrated
   cards, measured at row level rather than at card level. They are not exceptions and they are not the baseline: the baseline
   file is untouched and still does not grow, while a named count outside it is a debt with a size and a baseline is a debt
   with a lid. If this number and the unintegrated-card count move apart in opposite directions, one of them is lying and the
   desk should say which.

   Which rows the rule holds to is not a list anyone maintains. The gate asks git which lines of the dispatch were last touched
   at or after the commit that introduced this format (`LANDING_FORMAT_COMMIT`, else the commit whose message carries the rule),
   so the scope moves with the history instead of with a file someone has to remember to edit. A row written under this format
   is held to it; a row written before it is named in the count and not failed.

   The proportion is the finding, and it belongs here rather than only in a run log: **three of 809 live rows carry a landing
   target at all**, and all three of those are shape-2 declarations, which the gate can check only for a repo, a reference and a
   reason. The dispatch table has no landing targets, so nothing in it can be integrated by a machine. That is the arithmetic
   behind 112 returned-but-unintegrated rows and zero bytes of code: it is not a lab problem, it is this number.

   The one exception the symbol filter makes is a single backticked word, and the words it accepts are listed by name in
   `tools/landing-symbol-exceptions.txt`, each with the reason it is the row's vocabulary rather than a name in a tree. The gate
   prints that list on every run beside the count, and a line without a reason is refused. Adding a word is a decision with a
   name on it - which row does the word keep honest - because a list that grows to keep rows green is the baseline problem
   wearing a different hat.

   A shape-2 reference is resolved, not read. `desk:card/<name>` is `private/card-records/<name>.md`, the record names its card on
   its first line and the repo its artefact is in, and the row fails when the record is missing, names another card, or names a
   different repo from the row's own `target_tree`. The reason in one clause: a private card is a target because a record of it
   exists, and a reference to a record that is not there is the same as no target. A run that cannot see the record directory
   prints the directory as NOT_VISIBLE and the rows it could not check, rather than a plausible word.
   A scope that cannot be resolved is not an empty scope: the gate prints the scope commit, its state and the number of rows in
   scope on every run, and a clone too shallow to say which rows were written under the format fails with LANDING_TARGET_NO_HISTORY
   rather than passing with a zero.

   What that verifies, said exactly: the record exists, it names the card, and its repo matches the row's `target_tree`. It does not
   verify that the record is about the card - the card line inside the record is a declaration, one step past reading the filename
   and no further. A reader who thinks the gate proves more than that is the reader this rule exists to protect.

   The pattern behind the three gate faults found on the night of 2026-12-23, written here once: **a gate that can only answer "does
   the thing exist somewhere" will pass everything that exists anywhere, and the row it passes is read by someone who then looks in
   the wrong place.** A field that is answerable and answered wrongly is worse than a field that says it could not be determined.

## 188. The receipt-manifest gate audits image claims, and an image claim is a row with a landing_commit (main, 2026-12-23 03:24)

The melt rounds filled 50 old rows with `dispatched ... no landing record` and the receipt gate read each of them as a fresh claim: it demanded the sha256 of the MANIFEST of the image the row measured, and those 50 packet directories never had a `MANIFEST.tsv` at any commit. So the rows could not go green by writing anything true, and the gate's red said nothing about a card.

The gate's subject is narrower than "a row with a status cell". It is the row that claims an image: the row whose `landing_commit` is filled. A row that never landed has no image to name, and its proof is rules 186 and 187 - the landing fields and the intake target - not this one. Reading a row that says "no landing record" as a claim about an image is the gate inventing a claim to refuse.

`tools/test-check-receipt-manifests-rule188.py` holds both directions: a row pointing at a packet with no `MANIFEST.tsv` and an empty `landing_commit` is green, and the same row with a `landing_commit` is red.

## 189. A cut is not complete until its card is a row in the target lab's queue file (main, 2026-12-23 03:31)

The 03:20 cut was placed - 15 CROUPIER rows, a DISPATCH row, a patch - and the card was in no queue file at all: not QUEUE-1NS.md, not QUEUE-1NSTINCT.md, not QUEUE.md, not QUEUE-IN2TINCT.md. The desk had done the part it could see and stopped, and the lab it was cut for never learned the card existed. A card that exists only under `packets/` is a card nobody works on.

So a cut is finished when the card is a row in the queue file of the lab the DISPATCH row names: `QUEUE-1NS.md` for `1ns`, `QUEUE-IN2TINCT.md` for `in2`. The row carries the card name, the packet path and one sentence naming the claim with its file and line, so the lab can start from the row alone.

`tools/check-cut-is-queued.py` is the gate and `tools/test-check-cut-is-queued.py` its negative test: the same cut with an empty queue is red, with the row it is green. A cut whose card has no DISPATCH lab is red too, because then there is no queue that could have received it.

## 190. A card packet does not carry a product source file (main, 2026-12-23 03:33)

The 03:20 cut shipped `files/Sources/GorAVMetalPresenter/core/FrameCadence.swift` - the product's own bytes, in the public tree. The owner's rule is that product source stays off the bridge in any form, and the card did not need it: "FrameCadence.swift:74 trims `intervalSamples`, :33/:55 append `ptsDeltas` and :89 reads them whole, so the ratios are divided by a cadence measured over the session" is a complete card. The file was the desk being helpful in the one way it is not allowed to be.

So a card names the file, the line and the base blob sha256, and the reader opens the base commit in its own clone. The digest is how the reader checks the bytes are the ones the card was cut from; the bytes do not travel.

`tools/check-no-product-source.py` refuses anything under a packet's `files/Sources/`, any `.mjs .js .ts .tsx .lua .c .h .rs` file under `packets/`, and any `.swift` or `.py` that is not the desk's own harness (`check.py`, `mutate.py`, `arm-gate.py`, `check_*.py`, `witness-*.swift`). `tools/test-check-no-product-source.py` holds both directions. In `precut` it runs over the cut directories this tree adds, not the whole tree: the historical sweep of `packets/` is the croupier's, and on 2026-12-23 that sweep's size was **3951 files** (`no_product_source files=9226 violations=3951` over `packets/`).

Rule 190, withdrawn (main, 2026-12-23 03:33): the bridge's own rule 101 allows product source on the bridge, and the packets have carried it since 2026-12-19 - 3508 source files across 25+ packets, a format rather than an accident. The owner's 2026-12-06 architect record says the opposite. The conflict is the owner's to settle and it went to the 10:00 agenda, so the desk changes no format in either direction: the gate `tools/check-no-product-source.py` stays in the tree as the measure it is (9226 files under `packets/`, 3951 carrying product source) and is out of `precut` until the owner rules.

## 191. A cut directory is named for the clock at the cut, and the gate sees a cut after it is committed (main, 2026-12-23 03:39)

Two faults in one gate. The 03:20 cut reached main with no queue row - `cards=0, no cut directory this tree adds or changes` - because `check-cut-is-queued.py` read only the uncommitted tree: it was green in the sandbox and blind on main, the same shape as the landing-target gate an hour earlier. And `packets/dia-20261223-0345` was named for 03:45 while it was cut at 03:33: the stamp was the time the desk meant to cut, not the time it did.

So the gate takes `--ref` and reads `origin/main...HEAD`, which is what `precut` runs, and it refuses a directory whose stamp is later than the clock. `tools/cut-dir-ahead-baseline.txt` keeps the one directory that landed before the rule, by name; it does not grow. The negative tests cover both: a committed cut with no queue row is red, and the same commit with the row is green.

## 192. The queue file is generated from the ledger (main, 2026-12-23 03:40) - the generator is in, the switch is not

A queue file that is edited by hand stops closing: QUEUE-1NS.md held 148 rows and QUEUE-IN2TINCT.md 112, and most of them began `read-only ...` while DISPATCH held the same cards as `returned`. Dead cards stood in front of the labs, and "how many cards are open" had two different answers depending on which file was read.

So the queue is a view of the ledger: `tools/gen-queue.py` writes each lab's file from the cards whose status cell does not begin with a closed word, one row per card with its packet path and the first sentence of its status, and `--check` names every line where the file and the ledger disagree. A card that comes back drops out on the next run; a card that is cut enters on the next run.

The first run generated 415 rows for 1ns and 300 for in2, and it turned three existing gates red: `check-receipt-manifests.py` reads the queue files as a receipt surface and refused the generated rows for naming no MANIFEST digest, `taken-check.sh` read 0 recorded, and `check-cut-handover.py` reads the same rows for their handover sentence. Those three read the queue as a hand-written ledger, and switching the queue to a view means updating them in the same change. That change is not made yet: the generator is in the tree, the files are still the hand-written ones, and precut is green. Until the switch, the honest answer to "how many cards are open" is the ledger's, not the queue file's.

## 193. A packet carries the base bytes, not the change applied (main, 2026-12-23 03:43)

The 03:20 packet shipped `FrameCadence.swift` at 6.943 B, sha 5c62b0d3 - the file with this card's change already in it. A card that carries its own answer cannot be measured: whatever the lab does, the packet already showed the fixed file. The croupier put the base bytes back (6.267 B, sha c23a71f6, gorav 7a3532387's own blob), and only then does the packet agree with its own SPEC and pins.

So a packet ships the file as the base commit has it. The card names the base commit and the base blob sha256; the shipped bytes are those bytes. `tools/check-packet-carries-base.py` compares each shipped source file's own sha256 with the base digest the packet names, and says the difference by name and digest when they disagree; a packet that ships a source file and names no base digest is red too, because then there is nothing to check against. `tools/test-check-packet-carries-base.py` holds both directions: base bytes green, the same file with a change applied red.

## 195. A verdict names a target the workflow executes, and the run printed its own line for it (main, 2026-12-23 03:47)

The T9 card named `hdr-presenter-tests`, and that target was not in `gor-full-tests`' exec-target list at all: the block never ran on that runner, and the card stood as measured anyway. Ops found it and added the target (`bd8a8c3a`). The gap between a workflow's list and a verdict's targets is `NOT_RUN`, never `pass`.

So every target a verdict names is in the workflow's exec-target list, and the run's own output carries a line for it (`TARGET <name>`). `tools/check-verdict-targets.py` refuses both gaps by name and says the word `NOT_RUN`; `tools/test-check-verdict-targets.py` adds a target to the list and removes its output line, and the verdict goes red.

A verdict also separates the states a single red word used to fold together: a build that failed, a suite that failed, and a run that
produced no verdict at all. `compiled=` is derived from the build evidence and never from the overall verdict, so `compiled=red` on a
green build cannot be printed; a suite that ran is proof the tree built, a missing provider is its own word (`red-environment`), and
only a build with neither a suite nor a crash is `red-compile`. The compile step does run the suite, so it prints the suite's own
totals rather than zeros: a `tests=0` beside a suite that ran is the same fault as `compiled=red` on a green build, one field
reporting a fact it did not measure. (The shape of that line, with invented coordinates: `COMPILE_GATE compiled=... suite=ran|none|crashed tests=... verdict=green|red-compile|red-suite|suite-crashed|red-environment`, read on `example-branch-that-does-not-exist` at `0123456789abcdef0123456789abcdef01234567`. The branch and the sha are synthetic on purpose: this document is public, a real branch and revision are a coordinate a stranger can follow, and the shape is what the rule needs - not the run.)

## 196. A packet carries the card's text, never the base file (main, 2026-12-23 03:48)

The base file goes to the lab over its own private channel. On the public bridge it raises the disclosure argument and the question of whether the lab builds its own clone, and neither is settled by putting the bytes there. So a packet carries the card's text, the wanted behaviour and the acceptance, and names the base commit and the base blob sha256 so the lab can check the bytes it already has.

Rule 193's requirement that a packet ship the base bytes is superseded by this: the digest is named, the bytes travel privately. `tools/check-packet-no-base-bytes.py` is the gate and `tools/test-check-packet-no-base-bytes.py` its negative test: a packet carrying a base source file is red, a text-only packet is green.

## 197. A gate was narrowed once, on the record, and the narrowing cannot be switched off by the thing it checks (main, 2026-12-23 06:12)

Rule 196's gate read the cut directory as the cut in hand, so marking a historical packet superseded (the marker has to live inside the packet directory) put that packet's own pre-196 bytes back in scope and turned the gate red on the honest fix. The response to that red would have been to delete the marker, which is how a record gets lost.

So `tools/check-packet-no-base-bytes.py` now works at packet level rather than cut-directory level, and skips a packet whose only change is `SUPERSEDED.md` and its `MANIFEST.tsv` row. Main's condition is part of the rule: the skip applies only when no `QUEUE-*.md` row and no `docs/DISPATCH.tsv` row still names that packet without saying `superseded` or `closed`. When one does, the gate prints `MARKER_ONLY_REFUSED <packet>` and scans the packet anyway - a packet cannot be both marked done and still the card. Every skip and every refusal prints the packet path, not just the word.

`tools/test-check-packet-no-base-bytes.py` holds four arms: a packet with a base file red, a text-only packet green, a marked packet a queue row still calls the card red with `MARKER_ONLY_REFUSED`, and a marked packet whose row says superseded green with `MARKER_ONLY_EXCLUDED`.

Rule 197, amended (main, 2026-12-23 06:56): the parenthetical above - that the marker has to live inside the packet directory - was true of the gate this rule was written for, and it is no longer true of where a marker belongs. Rule 200 puts a packet's status outside the packet directory, so that a packet's manifest keeps naming only the bytes it was cut with and a superseded packet keeps the identity it was sent as. The gate's marker exclusion stays as the transition rule 200 describes, and the sentence above stays as the record of what the gate needed when it was written; a reader who takes it as the rule for where markers go is reading a superseded sentence.

## 198. A restricted return's public row says something is withheld, and a correction never restates what was withdrawn (desk, 2026-12-23 06:35)

A lab returned work for one card under a condition: the material was for that card and no publication was approved. The public row for that card carried the base the work applied to, the counts its checks passed, a sentence about the mechanism the change touches, and the route the change would take into a tree - all of it under a sentence saying the attachments were held privately. Two labs flagged it, and they were right. Publishing the base, the counts and the mechanism is publication of the return's subject, whatever the row calls it, and a sentence saying the files are held privately does not undo the paragraph above it. The desk wrote the row, held the condition in the same record it filed from, and published anyway. That is why this is a rule about the public row's text and not about where a note lives.

What a public row may say about a return a lab restricted to its card, and nothing else: that a return was received, when, how many files, that the files and their digests are held privately, and that the landing decision is not made here.

1. The row says a private record of the return exists and that the desk holds it in the desk's private ledger. It names no ledger id and no path: a locator in a public file is a map even when the destination is locked. A reader has to know something is withheld - a row that reads complete when it is not is the same defect as a field that looks like an answer, because the reader stops asking.
2. The base commit, the base file's size and digest, every count and per-check result, the composition result, any description of the mechanism the change touches, and the route the change takes to a tree stay in the private ledger. The public row names none of them.
3. A correction to such a row states the class of what was withdrawn and nothing more: the base, the measurements, the mechanism, the route - the classes, no value. Naming the withdrawn values in the correction re-publishes them, which is how a withdrawal becomes a second publication.
4. "Restricted" is a condition the lab stated, recorded verbatim on the private ledger line when the return is filed. A limitation on what the lab could supply is a different thing and keeps its own state word (`returned-source-limited`, rule 184). Measured when this rule was written: 19 public dispatch rows used the private or limited vocabulary and one of them carried a publication condition; which one is the private ledger's to say, not this rule's. A reader who cannot tell a limitation from a condition will over-publish or over-withhold, and both are silent.

Rule 184 said where the evidence lives; it did not say what may be said about a restricted return at all, and its examples were the peer id and a non-public packet digest. Two labs found that gap before this desk did.

Rule 198, amended (main, 2026-12-23 06:33): the row names who holds the substance, not where it is. Part 1 first required rule 184's locator form, and a locator in a public file is a map even when the destination is locked, so part 1 above now asks for the holder and no address. Rule 184's form still governs the private-evidence rows that were written to it before this amendment, and `tools/check-receipt-manifests.py` still holds those to it.

Rule 198, amended again (main, 2026-12-23 06:37): the rule carries no value from the return that produced it. The first version used that return as its worked example and named its counts, which re-published inside the rule what the rows had just withdrawn - the third document in the same night, and the worst of the three because a rule file is public, indexed, and the first thing a later reader quotes. A rule teaches a shape; where it needs a case, the case is synthetic, with invented names and no numbers that belong to anyone's real return.

## 199. No public bridge file carries a pointer into the owner's private channels (desk, 2026-12-23 06:42)

A correction on this bridge cited the owner's own WhatsApp message identifier as the proof that he had said yes to something. The identifier is not a digest of a public artifact: it names one message in his private conversation, and anyone holding it can point at that message. The i2i seat had refused to forward the same identifier to a lab an hour earlier; the desk published it to a public repository instead. That is the fourth pass at one paragraph in one night, and the reason is not care: there was no check for the class.

No public bridge file carries an owner message identifier, a quotation of his words, or any other pointer into his private channels - not in a status cell, a correction, a rule, a packet README, a queue row or a receipt. A permission the owner gave is cited as existing, with the date it was given, and the evidence is held privately. A timestamp precise enough to single out one message counts as a pointer.

1. What a public record may say: that the owner gave a decision, what the decision was, and the date. Nothing that identifies the message.
2. The evidence lives in the desk's private record, and the private record is marked with which fields may leave it. A private note that mixes what may be published with what may not is how an identifier reaches a public file.
3. This is a class check, not a name check: a sweep looks for the shape of a message identifier on every platform and for quoted owner text, not for the one identifier that was caught.

Rule 199, exception recorded (main, 2026-12-23 06:43): a snapshot may keep his words. The sweep found the owner's verbatim sentence inside snapshot copies of the product tree - a test fixture whose whole purpose is to carry the design requirement in his own words, and a source comment quoting him about a menu. Those files are snapshots: the sentence is the requirement the file exists to carry, and editing text inside a snapshot changes the snapshot's identity, which is the one thing a snapshot cannot survive. So rule 199 governs what we write from now on and does not reach back into a historical snapshot. If a future snapshot would carry his words somewhere that is not a requirement record, that is the case the rule is for.

Rule 199, made mechanical (main, 2026-12-23 06:43): `tools/bridge-prepush.sh` runs `tools/check-bridge-privacy.py` before any push that touches `RETURNS-*`, `QUEUE-*`, `docs/DISPATCH.tsv` or this file. The check existed, had a negative test, and carried a rule saying a hit is a stop; it was wired only into `tools/mirror-return.sh`, which guards incoming returns, so nothing looked at the tree when a ledger was edited. A rule in a file is not a check that runs.

## 200. A packet's status marker does not live inside the packet directory (main, 2026-12-23 06:44)

A superseded marker placed inside a packet directory changes that packet's manifest, because the manifest lists the files the packet carries - the marker file and its row. The packet then has two identities: the bytes that were sent, and the bytes on main. Every row that names a digest has to name both and say which is which, and the difference is a status change rewriting the identity of the thing whose status changed. The instance that earned the rule was 1157, whose lease packet gained a marker row earlier today. Two more were produced in the hour this rule was written, 0557 and 0602, and applying the rule to them restored both directories to the bytes they were sent with - c0dc01d0 and 3217a433 - so their supersession now lives in the queue row and the dispatch row and their manifests are again what a lab was given. 1157 stays moved, with its old manifest named in the dispatch row that names it.

So a packet's status is recorded in the queue row that names it, or in a sibling file outside the packet directory (for example `<cut>/<card>.SUPERSEDED.md`, not `<cut>/<card>/SUPERSEDED.md`). The manifest then names only the bytes the packet was cut with, and "superseded" stays a fact about the queue rather than about the packet's own file list.

Rule 197's marker exclusion in `tools/check-packet-no-base-bytes.py` stays for the packets that already carry an in-directory marker. It is a transition, not a template. The three packets that moved stay moved, and their old manifests are named in the dispatch rows that already name them.

Three counts of status markers exist in this tree and they do not conflict, so a reader who meets two of them in different files should not assume one is wrong. This tree carried 9 `SUPERSEDED.md` files when the rule was written: six under `packets/199h/`, where no MANIFEST exists and identity cannot move, plus 1157, 0557 and 0602. The croupier's count of 18 status markers is a different set - 17 `WITHDRAWN.md` plus 1 `SUPERSEDED.md` that has a manifest - and it excludes the 199h six for the same reason. After this rule was applied to 0557 and 0602, the tree carries 7 `SUPERSEDED.md` files, six of them in directories with no manifest.

## 201. A written record that names a packet beats the later-cut default (main, 2026-12-23 07:01)

Twenty-two cards have two packet directories on the bridge, and the queue was silent about most of them: 13 pairs where it named neither, 7 where it named one and not the other, one where it named both, one where it named one as superseded. A pair with no rule is not twenty-two questions for a cut owner; it is a queue with no default.

The order of reading, and it is the order that matters:

1. A written record that names a packet beats the default. A queue row that points the card at one packet, a return attached to one manifest, a landing that names one commit - any of those settles the pair, and the default does not get a vote.
2. Where nothing was written, the later cut is current and the earlier is superseded. That is what a re-cut is for; the alternative reading would make a re-cut mean nothing.
3. A pair where the records contradict each other - the queue naming one packet and the ledger recording the other as its replacement - stays open until the person who cut the card answers. Two records disagreeing is not a tie to be broken by seniority of date.

Settled on 2026-12-23 under this rule: 21 pairs, listed in `QUEUE-1NS.md` under "Packet pairs, settled 2026-12-23". Left open: one, `implement-interval-walk-starts-at-the-window-edge`, where the queue names the earlier packet twice and `docs/DISPATCH.tsv:916` records the later as its replacement.

## 202. A re-cut names the new packet path in the correction to the lab, and the dispatch row says which path is current (main, 2026-12-23 07:16)

When a card is re-cut, the assignment the lab already holds points at the packet the re-cut replaced, and nothing in the tree tells the lab that. On 2026-12-23 1ns held the 0602 and 0557 paths while the re-cuts were 0643 and 0642; the return happened to match the new shape only because the decision was also in the message body. That worked by luck, not by record.

So the desk owes two things on every re-cut, and both are obligations on the desk, not cautions to the reader:

1. the correction that goes to the lab names the new packet path in its first line, so the lab never has to work out which of two paths is live;
2. the dispatch row says which path is current, in the row itself. A row that still shows the superseded path, with the correction living somewhere else, is a row a reader will trust and be wrong.

A superseded packet directory also carries its own `SUPERSEDED.md` naming the re-cut (rule 197's marker), so a reader who lands there by path learns why it is there. `tools/check-packet-no-base-bytes.py` refuses to treat that marker as an exclusion while a queue or dispatch row still calls the packet the card.

## 203. A checker that carries the values it looks for is the next disclosure (main, 2026-12-23 07:30)

The bridge is public, so the list of values a restricted return must not publish cannot live here. A gate whose
source carries them would be a worse leak than the row it was written for: deliberate, permanent, and indexed in
the same history that keeps everything else. The knowledge lives in goreda/instinct, which is private, at
`returns/RESTRICTED-VALUES.tsv`, one value per line with its card and its class; `tools/check-bridge-privacy.py`
asks for it by path (`--values`, or `BRIDGE_PRIVACY_VALUES`) and `tools/bridge-prepush.sh` points at it. A hit
names the class and the file and never prints the value.

The half that needs no list is the one that would have caught the 0419 row, and it runs tree-wide on every push:
a line that says a return is restricted or held privately and also describes the files it held, or carries a
count pair, is the class; so is a locator into a private ledger, a filing-state statement, and a route into a
tree. Structure does not leak, so this half is not scoped to the ledger files - the same row in a packet README
or in this file is the same leak.

One distinction in that half is deliberate and must not be widened later: "NOT YET FILED in <record>" stands
alone, because no public row needs to say a return is still held, while "FILED in <record>" only counts on a row
that already says the return was restricted. Four unrestricted rows say a return was filed - ordinary
bookkeeping - and they are green. A pattern widened to catch one more case would turn those four red and teach
the next seat to read past the gate, which is the failure this rule exists to end.

A ledger push with no readable list is refused, and the refusal names the path it wanted and who holds it. The
cost is named rather than hidden: a courier without the private checkout cannot push ledger work until it has
one. The alternative is the state this rule was written in - a gate that printed `fail=0` over a tree carrying
four live values, because the class it did not know about was in a bucket it accepted.

## 204. A column has one owner, a push names the columns it changed, and two pushes re-cut rather than merge (main, 2026-12-23 07:41)

`docs/DISPATCH.tsv` and `RETURNS-1NS.md` are edited by four seats - the desk, the courier, the push seat and the
acceptance architect - and until this rule nobody owned a column. Three collisions in one hour came from two
seats editing one row for different reasons: a desk commit that rewrote status text also carried an older copy of
the whole file, a restore rewrote rows an architect had filled, and a bundle landed on top of both. Each cost a
stop-and-ask, and one of them put a restricted return's values back on a public branch.

One, column ownership. In `docs/DISPATCH.tsv` and `RETURNS-1NS.md` the desk owns the narrative columns - status,
verdict, notes, reasons. The acceptance architect owns the reference columns - `packet_commit`, the lab pin, the
landing commit. Nobody writes a column they do not own. A value that looks wrong in someone else's column is
reported to them, never corrected in passing: the correction is the edit that loses the other seat's work.

Two, a push that touches either file says in its own push line which columns it changed. Not which rows - which
columns. A push that cannot name its columns has not looked at what it is changing, and a push that changed a
column it does not own has already broken the first part of this rule.

Three, when two pushes are in flight against the same file, the later one re-cuts against the earlier one's result
rather than merging. Merging is what produced tonight's 55-line rewrite of `docs/DISPATCH.tsv` in a commit whose
message was about where a rule sits, and the rewrite carried a pre-correction row back into a public file.

Not retroactive: rows written before this rule stay as they are, and nothing is renumbered to make room for it.

## 205. A finding is cleared by changing the thing it found, never by narrowing the instrument that found it (main, 2026-12-23 07:51)

`verify-croupier` reported `VERDICT_NO_SOURCE` on a row whose status is `returned-unlanded` and whose
`verdict_source` is empty. The tempting fix is to teach the checker that an unlanded return needs no source,
because that makes the red go away in one line. It is refused: an unlanded return still has a verdict somewhere,
and the row that says it has not landed is exactly the row that owes the place it was read.

The test for a reader: if the fix to a red check is a change to the check, the fix is wrong until someone with
authority says the check itself was wrong - and that authority is not the person holding the red. This is the
same class as a gate that is red forever being switched off, and as a baseline of known defects: each one buys a
green by moving the instrument, and each one leaves the defect in place with a signature saying it was seen.

The instance behind the rule is small; the class is not. The 0419 row went public three times in one night, and
twice the reason was that a check either did not exist or did not run on the path where the work happened. A
check narrowed to clear its own finding would have made the third time quiet instead of loud.

## 206. A refusal from the gate that guards a push ends the push, and no chain can reach the push without it (main, 2026-12-23 08:05)

On 2026-12-23 at 07:58 a push to bridge main ran on the line after `tools/bridge-prepush.sh` exited non-zero. The
gate had printed its refusal - `Set BRIDGE_PRIVACY_VALUES to a readable copy, or check out goreda/instinct, and run
again` - and the next line of the same shell chain pushed anyway. What went public was two restricted locations in
`RETURNS-1NS.md` and `docs/bridge/RETURN-TRANSFER-GAP.md`; they were live for four minutes and were removed in
commit f1b2423d8, and the removal is not the point of this rule.

The point is the mechanism. A gate that declines to certify has not passed, and a shell chain that reads its
non-zero exit as a line in the scrollback is a mechanism in which the failure is invisible to the thing that
depends on it. That is the same class as the artifact named for the ref tip, the count filtered by a date that was
not there, and the gate that printed PASS while a class was NOT_RUN: each one reported something other than the
thing it was guarding, and each one let a person proceed.

So the shape is mechanical, not disciplinary. The push is not a bare `git push` any more: `tools/bridge-push.sh`
is the path, and it cannot reach the push unless prepush exited zero. It refuses, before any push runs, when the
restricted-values file is unset (prepush could not certify), when the worktree is not at the revision being pushed
(prepush would measure a different tree), and when prepush exits non-zero for any reason. A reader who finds
themselves typing `git push` in a chain after a checker has found the defect this rule is about; the answer is the
tool, not more care.

The timing that explains it without excusing it: the restricted-values requirement entered main with the
croupier's privacy commit in 1469f5225c, every push before that ran without it, and this was the first push under
the new rule and the first that needed it. A new requirement failing its first test is ordinary. What is not
ordinary is that the failure did not stop the line, and that is what the tool fixes.

## 207. A rebase that touched rows is counted before it is pushed (main, 2026-12-23 08:19)

On 2026-12-23 at 08:17 the croupier rebased three commits onto `911afd5c5` while the desk was writing `deleted_at`
into the thirteen 0750 rows of `docs/CROUPIER.tsv`. The conflict was real and the resolution was wrong: it kept the
desk's thirteen rows and appended the rebase's copy of the same thirteen, so the file carried 15,863 rows where
15,850 were expected - 15,842 on the tip plus the 8 this round placed - and each of those thirteen paths appeared
twice. Git printed `Successfully rebased and updated refs/heads/desk-turn31` and nothing failed. The duplication was
caught by counting what the file should hold against what it held, and the two commits were reset and rebuilt before
the push.

The mechanism is the shape of the thing, not the care of the person. A row file is a set of paths, and a three-way
merge sees an append on both sides of the same region as a conflict it must settle by taking one side or both. Both
sides is a valid patch and a wrong ledger: the patch applies and the ledger doubles. Git's success reports that the
text landed, which says nothing about whether the file still means what it says. That is the same class as the
artifact named for the ref tip and the count filtered by a date that was not there: the instrument answered a
question next to the one being asked.

So the count is part of the rebase, not a second opinion about it. After any rebase or merge that touched a row
file, count before the push: the tip's rows plus what this round adds, against what the file holds, and per path
where the change was additive. A count that agrees is the evidence the rebase is sound. A count that was never
taken is not evidence of anything, and a rebase that reports success is not a count.

## 208. A return that carries bytes carries the tree and the integrator at the moment it returns, and words alone are not a return (main, 2026-12-23 09:23)

Measured on 2026-12-23 at 09:14 from `docs/DISPATCH.tsv`: 112 rows said `returned-unlanded awaiting-tree`, 111 of
them older than 24 hours, the oldest 105 hours, and every one of them named neither a target tree nor an integrator.
The same measurement says what they are. Not one of the 112 held a patch, a diff or a file: the peer record carries
43,752 messages and none has an attachment, the private returns ledger records `no returned file held` or `no file
returned` on all 44 of its implement returns, and no packet under `packets/` carries a diff. Of the 65 that name a
commit at all, one names a commit that exists in a product tree; 47 name no commit; 64 name a commit that is not in
the tree that could be checked. So the backlog was not 112 cards waiting for four lanes. It was 47 returns that
carried words, 64 that carried a claim about a commit, and one that carried work an integrator could pick up.

Two rules come out of that, and the first one is why nothing failed.

A row that comes back carrying bytes carries `target_tree` and `integrator` at the moment it returns. Not later: a
row that arrives without them cannot be routed by anything downstream, and an empty cell fails nothing. The tree is
where the bytes belong; the integrator is who will put them there. If the landing is private, rule 187 governs the
naming and the row is counted separately rather than routed, because a private landing has no public tree to write.

A row that comes back carrying words and no artifact is not a return in the sense an integrator can act on. It says
`words-only <reason>` - `words-only awaiting-artifact` - and it leaves the `returned` family, so that no queue, no
count of returns and no integrator reads it as work waiting for a slot. A words-only row without a reason is red.
The word is main's (2026-12-23 09:23): "the lab answered" is already carried by the status column, so a word that
repeats it would make two fields say one thing and neither say the new thing; what the record holds is the fact.

The enforcement is `tools/check-return-route.py`, run by `docs/bridge/precut.sh`. The rows already in the ledger
when the rule landed are listed by name in `docs/bridge/RETURN-ROUTE-GRANDFATHERED.tsv`, and that file is not a
baseline. A baseline hides: the count goes into a file, the check goes green and nobody reads the number again. This
one prints `RETURN_ROUTE returned_rows= missing= grandfathered= new= stale= words_only= private_landing=` on every
run, and the list may only shrink - a grandfathered row that has since been routed, or that has left the ledger, is
a stale entry and the check is red until somebody removes it. The printed number is therefore the number of cards
still unrouted, and it cannot drift from the truth in either direction.

## 209. A row records where a card went, and the product content already on the rows is counted until the owner answers (main, 2026-12-23 11:06)

A DISPATCH row records where a card went and what happened to it. It does not record what the product contains, where in the
product it lives, which product commit carried it, or why anyone decided anything. The supersession column is the one that keeps
breaking this, because a supersession always has a reason and the reason is always somebody's thinking.

**The permission question is not settled, in either direction.** Whether product source belongs on this public bridge is a
question he raised on 2026-12-22 and corrected our own reading of in the same minute, and the placement question that followed
it is unanswered. Nothing in this file is permission to place product content here, and the rows and packets that already carry
it stay where they are until he answers. A rule that read as approval would not describe a permission, it would manufacture one.

Four rows were changed on 2026-12-23 - file lines 1012, 1013, 1016 and 1017 of `docs/DISPATCH.tsv`. The lab that read this file
at `9ff3c1baa` named four different lines, 1011, 1012, 1015 and 1016, and its read is right about what it found: line 1011 and
line 1015, both `implement-lease-acquire-refusal-names-its-reason`, still carry a product source path with a symbol name and a
product sha in the status cell and the same sha in `landing_commit`, and line 1016 still carries the design sentence "four
refusal reasons in the order the SPEC writes them". Those three were never among the four changed. **They are corrected now, and the correction is ours: it does not wait on him.**
A routing cell is not product content, so cleaning one needs nobody's permission; only the packets carrying product content wait on
his answer. Rows 1011 and 1015 lose the product path, the symbol name and both shas - the one in the status cell and the one in
`landing_commit` - and row 1016 loses the design sentence. In each case the state change stays public and the sha moves to the
private record the row now cites, `desk:card/<card>`, so the landing is still evidenced and the public tree no longer carries it.
The earlier reading of this paragraph - that removing them needed his word - was this file asserting a block that does not exist,
the same fault as the consent sentence above, in the other direction.

The count in the commit message of `d0e2caa24` - 22 rows with a product path, 18 with a landing sha, 40 in total - is
withdrawn here: it came from a filter that was not written down and it does not reproduce. The table below is the count,
and the filter that produces it is the sentence after this one.

**The rest of the rows were measured and are left in place, by main's decision at 11:06.** Measured on `d0e2caa2456f2c5be858a0e6b923f97959e548d9`, and the filter is written here because a count without its filter is a number nobody can
check: a path in the status cell means a token shaped like a path ending in `swift`, `py`, `lua`, `ts`, `m`, `h`, `json`,
`sh`, `md` or `tsv`; a landing sha means a non-empty `landing_commit`; a path is called product when it contains
`Sources/` or begins `core/` or `gorav/`, and harness otherwise.

| shape | rows | cards |
| --- | --- | --- |
| a path in the status cell | 31 | 29 |
| - of those, a product source path | 16 | 16 |
| - of those, a harness path (`files/check.py`, `answers/test.py`, `tools/*.sh`) | 15 | 13 |
| a non-empty `landing_commit` | 16 | 15 |
| either shape, distinct cards | - | 42 |

They stay because the question underneath them is the owner's and it is open: whether product content belongs on this
public bridge. Removing 42 cards' worth of it is a deletion on his repository that only he can authorise, and doing it while
his answer is outstanding would answer his question for him. So the rows are counted, listed by card in
`docs/bridge/DISPATCH-PRODUCT-RESIDUE-20261223.tsv`, and tied to the question. When he answers, that list is the work: 42
rows in one commit if he says remove, one line saying the state is known and deliberate if he says leave.

The list names cards and shapes only. It does not repeat the product paths it counts, because a list of what is wrong with
the rows would otherwise be one more place the same content sits.

The four fixed rows are not the whole of their cards. `implement-a-backend-refusal-keeps-its-code` has an older row
(dispatched 2026-12-22T16:00) that still carries a product path and two product shas in its status cell; it is counted in the
42 and it is not fixed, because the fix was scoped to the four rows and this one was not among them.

**The table is a filter's count, not authority.** It says what this filter found on that tree. It does not say that any of it
may be placed again, and it does not say that the rows are correct: they are counted, and they stay.

## 210. A push that bypassed the required check is recorded as a near miss, in the platform's own words (desk, 2026-12-23 11:11)

On 2026-12-23 the desk pushed `9ff3c1baa` to bridge main and the push succeeded with the required check not run. GitHub's own
line on that push, verbatim: `remote: - Required status check "privacy" is expected.` The gate was then run by hand on the tree
that was already public and returned `BRIDGE_PRIVACY files=35167 findings=7908 fail=0 untracked=0`. That is not a clean pass and
it is not recorded as one: the check ran after delivery, so it is a report about a tree anyone could already read.

**Why it did not run.** Two reasons, and the second is the one that matters. `bridge-privacy.yml` triggers on `push`, so its
verdict lands after the bytes do - the workflow file says so itself. And branch protection on main has `enforce_admins` off while
the delivery path pushes with an agent token that is an admin, so the required check is not enforced against that token at all.
Every push the desk makes through that path has the same hole, and the hand-run gate is not a substitute for the check: the next
push will not be checked by hand either.

**Said plainly, because "enforce_admins is off" reads like a switch somebody could flip:** a check that runs on `push` cannot gate
a direct push in this repository at all. It is structurally a report on bytes that already exist, not a door in front of them. Turning
`enforce_admins` on would not turn that workflow into a gate; it would only refuse every direct push, because the check it requires can
never exist before the push that produces it. A real gate here means a pre-receive hook, a check on a pull request, or a push path that
does not land bytes before the verdict - not a repository setting, and not a file in this tree. The fix is a repository setting, which is the owner's, not a file in this tree; until
it changes, a desk push carries the bypass in the same report that carries the sha.

**What the 7,908 findings are, and why none of them fails.** They are the gate's class counters, printed on every run: media
file names 5,453, resolution words 1,061, eight-digit stamps 488, residue message ids 884, residue restricted values 14, release
tags 3, restricted values unavailable 1, plus the commit-message surface, which the gate counts on its own counters at the end of
the line. `fail` counts only the FAIL classes of the severity table in `docs/bridge/SECURITY.md` section 3 - a real home
directory, a session id, a media name or a resolution word in an authored record or in product source - and every class above is
WARN or residue in the surface where it was found. So `findings=7908 fail=0` says the tree holds 7,908 warn-class hits and no
fail-class hit. A counter printed next to a pass is only evidence when it says which classes it counted, which is what this
paragraph is for.
