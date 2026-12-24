# Desk rules: revision log

Moved out of the rules file on 2026-12-23, when `docs/bridge/DESK-RULES.md` became doctrine and the sections it carried moved to `docs/bridge/RULES-ARCHIVE.md`. History is not rules: this is the record of what was added when, kept so a reader can date a rule without reading the archive.

The entries are reproduced as they stood at 8f537f20b. The file began recording revisions at 4; the desk's earlier revision numbers were kept in its own notes.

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

Revision 13, 2026-12-23 15:28: rule 26 added, the corrected-row rule the wireframe card's withdrawal earned. A record corrected because something leaked states the earlier state plainly, and no row may claim that something was never public without a check that could have found otherwise. The withdrawal row and the packet's own notice already carry the same text; the number is added so the next card author reads it in the list they read.

Revision 14, 2026-12-23 15:33: rule 27 added, next to 26 and out of the same card: a card's public half must be answerable without being answered, so its examples show both sides symmetrically and never one side of the answer. The incident is in the private card record, not in the rule: a public rule that names the side a card did not take is the answer key it forbids.

Revision 15, 2026-12-23 15:56: rule 28 added, out of the card that was marked dispatched with no assignment sent: a card is dispatched when the private assignment has been sent and acknowledged, not when a row says so.

Revision 16, 2026-12-23 15:57: rule 29 added, out of four intake catches in one day: no card is dispatched until the intake seat has cleared its public half, the row carries cleared_by and cleared_at, and clearing includes re-checking that the pinned commit still carries the acceptance the row describes.

Revision 17, 2026-12-23 16:25: rule 30 added, the sentence the day's five fixes hang from: an instrument must state what it could see, and a partial view is never a verdict.

Revision 18, 2026-12-23 16:44: rule 31 added, out of the two stamps written ahead of the clock in one afternoon: a stamp names the minute the thing happened, a gate may refuse a stamp ahead of the clock, and the repair is to wait or re-stamp forward - never to edit rows so a gate passes.

Revision 19, 2026-12-23 18:30: the file is back to what the consolidation gave it plus only what earned its place. Rule 26 (a corrected row states what was there before) is folded into 25, the rule about this file and its revisions; rule 28 (a card is dispatched when the assignment was sent and acknowledged) is folded into 29, which already governs when a dispatch row may be written. 27, 30 and 31 stay, each with a line saying why it is not folded. 31 sections become 29, and 26 and 28 stay absent rather than being reused.

Revision 20, 2026-12-23 19:29: the file is 25 sections again, and the rule that keeps it there is now written in 25 itself: a new rule enters only by absorbing an older one. Four sections are folded into the rules that already governed their subject - 27 into 20 (a card's claim is only as wide as its evidence observes), 29 into 9 (placement is a queue row plus an i2i push), 30 into 11 (a check that does not stand in front of the thing it guards), 31 into 18 (re-read before you write). Each absorbing section says which number it took in, so a citation of 27, 29, 30 or 31 still lands where the obligation is explained. The numbers are not reused and nothing a reader needs was deleted.

Revision 21, 2026-12-23 20:07: no section added. Rule 23 gained the private-card sentence, because it already governs what a public row may carry and a card marked private is the case where the row carries the outcome instead of the evidence: the verdict, the reasoning, the relay timing and the return's shape stay in custody, and the row says the state change, the integrator and the tree. Rule 9 gained the mirror of the claim it already refused - a row may not say a card was cut and not sent until the peer record shows no send - after the 16:37 queue row said "NOT dispatched" for a card the peer record shows was sent at 17:19 and acknowledged at 17:19:55. Incident for both: the wireframe card's `DISPATCH.tsv` row at `55e5bc3b` printed the private outcome and its reasoning, which the lab reported at 20:06.

Revision 22, 2026-12-24 11:15: no section added. Rule 12 gained the box, because the command alone was not enough. Main
restated the command half the same hour ("any suite result either of you reports carries the exact command it came from"),
and that half was already rule 12 plus rule 130's canonical gate; what the day added is that the command does not travel
either. Incident: the marker card cut against the middots tree, at the revision its private assignment names. The architect
measured 413 tests / 395 pass / 18 red before and after the patch; the desk measured 508 / 491 / 17 before and 509 / 492 /
17 after, with the product's whole service suite run with `node --test` on node v22.24.0, both counts taken on one box
against two trees. The failing sets
were identical line for line - thirteen environment files plus the prune entries - and the only disagreement was that one
prune entry fails on the architect's box and passes on the desk's, which is why the totals differ by 95 tests and one red.
The patch was held for one round trip while two seats quoted two counts at each other, and the delta they both already had
was the whole claim. Main's ruling: the absolute counts were never comparable, the delta measured twice on one box is the
strongest form, and a suite whose totals move by box is a check whose signal cannot distinguish anything - 17 against 18
reds means a new red is invisible. Measured again the same morning on a second card, same command and the same node version,
from two boxes: 556 tests / 522 pass / 34 fail on the desk's box and 415 / 397 / 18 on the architect's - one command, 141
tests apart, and the same red set line for line on each box. The same comparison then found a third form: the second card's new test file runs, but it asserts at the top level, so the suite counts it as a single test and its five legs are invisible in the totals - a test whose failures are anonymous is the same defect as a receipt that prints and continues, and nobody reading the suite would have seen it. Recorded here rather than in the rule's archive list because rule 12 already carried the
number-with-its-command obligation and this is the sentence that obligation was missing.

Revision 23, 2026-12-24 11:41: no section added. Rule 23 gained the sentence, because it already governs what a public row may carry and this is the same question asked from the other end: not what a row may publish, but what happens when the proof someone asks a row for cannot be stated without mechanism. The sentence says a row states the requirement and the observable defect, and a sentence that needs a symbol, a path, a revision, a caller count or a branch name to be true belongs in the private return. It is not a new number because rule 25 keeps this file from growing by appending and rule 23 could carry the obligation without becoming two rules. Incident: the 0547 row, corrected twice in one afternoon - first for naming the check's own symbols to prove the refusal was reachable, then for reading as broader testing than there was - and the sentence that had to come out both times was the sentence that had been asked for.

Revision 24, 2026-12-24 12:08: rule 15 gained the answered question, and rule 23 gained the review scope that today's three flags showed was missing. Rule 15 said the owner's question about product source on the bridge was open; the owner's standing rule that nothing private is made public answers it, so the bridge is never a source carrier and a lab that needs source gets it by a route that is not this repository. Rule 23 now says a new or edited note under `docs/bridge` is cleared like a status row before it is pushed, because all three of the day's leaks were new prose - a test-count paragraph, a 0547 row, and a note naming a tool, two flags, three revisions and three source paths - and the review covered rows and not prose. No section was added: rule 15 already governs what may travel and rule 23 already governs what a public record may carry.

Revision 25, 2026-12-24 12:44: no section added, and rule 23 gained the sentence this afternoon's retention check paid for. Two returns delivered on 24 December - the subtitle-size return from 1ns and the unparseable-link return from in2 - each carried a desk record saying the change was delivered privately and held in private custody. For the first, the bytes were in an agent's downloads and nowhere else; for the second, the bytes had been delivered and the desk's search had keyed on the packet's pin rather than the card, so it read as missing. Neither sentence was a lie anyone told: both were written as a description of what the desk intended to do next, in the grammar of what was already true. Rule 23 now says a status sentence is written after the thing it describes and cites the record that holds it, and that "held" may not appear in a desk record until the bytes are readable at the custody origin. Both returns are in custody as of this revision; the second one's cause is recorded in its inventory row as a search key rather than a loss, because the next person to look for a return will search the same way.

Revision 26, 2026-12-24 12:47: rule 23 gained the general form of the fourth leak of the day. The undispatched register I wrote this morning carried a column naming the product path inside each of its 18 packets, which is a coordinate in a public file - put there by main's instruction, not by anyone's judgement, which makes it the second leak today caused by an order rather than by a mistake. The column is deleted rather than reworded: the register now identifies each packet and counts the source-bearing files in it, and the gate recomputes that count from the tree so a wrong number is red. Rule 23 now says a register that exists to prove accountability does not need to name the thing it is accounting for, only to identify it; identity is the packet and the count, and location is the private return. The check does not weaken: the path was never what made it work.

Revision 27, 2026-12-24 12:53: rule 9 gained one line and one sentence was withdrawn. The line: a populated `dispatched` field is not evidence that a card is running; running means dispatched with no return and no close recorded, and the count reads the returns. Incident: nine cards were counted as running or queued at two labs this afternoon and all nine had either returned or never been sent, because the rows that said dispatched were never moved when the returns arrived. A count that can be produced without reading the returns will lie, and it will lie in the direction that looks like coverage. Withdrawn in the same commit: a paragraph giving the queue a floor - a lab with zero running takes the top cleared card the same round - written forty minutes earlier on the strength of my own count and pushed before the peer reconciliation arrived. The floor is not wrong as a rule; it was written on a register that was not true, and a floor on a false register generates work that is already done. It goes back in when the rows it reads are reconciled.

Revision 28, 2026-12-24 13:08: rule 9 gained the sentence that closes the family, and the product-source gate stopped reading prose. The sentence: no gate may decide anything from free prose in a row; if a fact matters to a gate it gets a field, and the field is read from its own record. Four defects today were one shape - a populated dispatched field taken as running, a clearance sentence that could not tell not-asked from refused, a row whose authority was "carried forward by an order", and a basis a gate recognised by the words "2026-12-22" in a DISPATCH row. Each went green because a sentence was there and red when the sentence changed, and the sentence was never the fact. The basis is now a value in docs/bridge/SOURCE-BASIS.tsv - one row per source-bearing packet, class and date - and the gate reads that file and nothing else. Correcting a DISPATCH row can no longer change the gate's verdict, and a new source-bearing packet cannot borrow a basis by wording.

Revision 29, 2026-12-24 13:13: the dispatch register was corrected for nine cards in one pass - 0512, 0607, 1020, 0547, 1412, 0853, 1109, 0113, 0759 - and the peer records behind the corrections are held privately, not in this file. Each corrected row carries a returned-unlanded state with a reason word where the card came back and did not land, a silent state where nothing was ever sent, and the date. The peer message ids are in the desk's private evidence file and are named in no public row: an opaque id in a public file is still a disclosure, and the test is not whether a reader can resolve it. This revision is the public provenance for those nine rows, which is why their verdict_source points here.

Revision 30, 2026-12-24 13:26: the ledger gained `blocked`, because two gates were both right and could not both be satisfied by one word. check-returned-landing says a returned card may say it has not landed; check-return-route says an unrouted return is red. Both are true, and the row that exposed it - a card returned on 21 December and never landed because the owner's freeze stands in front of any landing target - was being written with a state word doing work it was not meant for. `blocked <reason> <date>` with a reason from a closed set (awaiting-owner-freeze, awaiting-integrator, awaiting-landing-check, premise-disproved) is now a state the route check treats as not-a-failure. Two conditions keep it honest: every blocked row is printed by name on every run, and a block older than seven days turns red, because a block that lasts a week has stopped being a block and become an omission. The deeper reason for the state: a red for a condition outside the desk's hands blocks every other push and hides the difference between our defect and the owner's decision.
