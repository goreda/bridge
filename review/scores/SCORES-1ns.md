English translation of the lab's original; original 8403 B, sha256 1a145178cbf292f7508e60732957d1a293c863efd4e2ab57413d64168e997b30, held outside the repo.

# SCORES-1ns.md

Scorer: 1ns. Date: 2026-12-11.
Basis: review/PHASE-2.md, review/PHASE-3.md, review/EVIDENCE-REPORT.md (correction 03:15 included) and the four designs under review/designs/. No other score sheet was read. My own row is marked "1ns"; the reader may discount it.

## 0. Byte comparison (asked for first)

- The design text I sent in this conversation: 8,009 bytes UTF-8, sha256 49e1f99f99de93a3202b8b25a2e400beb3c27e68973478b4b64dea96ab27bd79.
- review/designs/1ns.md: 8,010 bytes, sha256 236022df6caa2f084cbbd2e338912d0fbb029cd5d889b2b890f71096cf223d9d.
- Difference: the first 8,009 bytes are identical (verified with cmp). The only difference is one extra line-ending byte (0x0A) at the end of the repository copy. There is no difference in the text's content.
- The 1,952 byte question: 17,408 - (8,010 + 7,446) = 1,952 bytes, the arithmetic difference between the given sizes. Since I do not hold the original attachment I cannot verify the source or the content of that difference.

## Scale

Each criterion 0-5. 0: does not meet the criterion at all, or makes it worse. 1: weak, partial contact. 2: limited, significant gaps. 3: meets it, measurable improvement but an open risk. 4: strong, evidence-based improvement. 5: very strong, a mechanism that answers the criterion directly and is justified by evidence. The scores rest on the design's own text and on the evidence report; no design's implemented result is counted, because none was implemented.

## goreda

- C1: 4/5. The batch compile receipt (D3 step 6) takes the owner out of being the first compiler; the single daily packet run targets C1 directly. Evidence: goreda D3 steps 6-7, D6; ER R2 (6 owner-evidence lines in 4.5 days in S4). Limit: the compile capacity per batch is not measured (D8 gate 2).
- C2: 5/5. All of F1-F11 is marked as code; F10's single text sentence and F3/F4's form-text/enforcement-code split are justified. Evidence: goreda D5 table and the two justifications; ER R3, R4.
- C3: 5/5. The desk is a duty not a seat, the architect holds no gate (A12), the return channel is a directory not a person, the owner's step is batched. Evidence: goreda D4 "No single point"; ER H4.
- C4: 4/5. 7 steps, 2 of them through the owner; today 8-9 steps, 3 through the owner (ER R5). The D3 table loads evidence onto every step. Evidence: goreda D3; ER R5. Not 5 because the step count is still above in2's 4 steps.
- C5: 4/5. The owner sends a single "./build.sh --update --no-watch" and a diag bundle per day; the design says plainly "one run at the start of the day, not one per commit". Evidence: goreda D3 step 7, D4. Not 5 because the list of what to look at inside the packet adds reading load for the owner.
- C6: 2/5. "If the free allowance is not enough, the smallest paid option" is considered (D8 gate 2); it does not stand on the zero-cost limit, the decision is left to the owner with a measurement but the fallback for meeting the budget limit is paid. Evidence: goreda D8 gate 2; ER R6/C6 context (Codemagic queue, STATE.md:1).
- C7: 5/5. The record shrinks at the root: 26 desk rules, ~90 text rules, the 263 KB ARCHITECT-INBOX, the 810-line LAB-BOARD and the 475-line REACH are deleted; the record is written by a script from the receipts. Evidence: goreda D7, D2 last paragraph; ER N2, N3, N6.

## architect

- C1: 4/5. At the merge, the merge sha's own compile receipt is required (D3 step 3); the owner tests the whole packet with one command and the bundle marks every line "owner-tested"/"failed". The design sets its own measurable failure threshold: if S4's rate is not passed within 3 days the design should lose the scoring. Evidence: architect D3 steps 2-5, D6, D10; ER R2.
- C2: 5/5. F1-F9 entirely code; F10's state computation is code and the prioritisation is deliberately text; F11 is text because it is a measurement, and that is justified. Evidence: architect D5; ER R3, R4.
- C3: 5/5. The desk's 15-minute clock is deleted (H7), the integrator script runs on any goreda worker, the architect is off the line. Evidence: architect D4; ER H4, H7, H9.
- C4: 4/5. With a lab write path, 5 steps, 1 through the owner; without it, 6 steps and one owner hand-off. Both are better than today's 8-9. Evidence: architect D3; ER R5. Not 5 because the good path is conditional on the owner's D8 gate 2 decision.
- C5: 4/5. The owner's daily cost is defined plainly as "one command and one diag bundle". Evidence: architect D2 owner role, D3 step 5. Not 5 because on the path without labs the owner still carries files (D5 F5, temporarily TEXT).
- C6: 5/5. "No new paid service; CI on the existing free tier plus in2's Linux compiler." If branch protection needs a paid plan, a merge gate plus a nightly ref audit without spending money. Evidence: architect D8 gates 1 and 4.
- C7: 4/5. The desk round, the desk rules turned into scripts, the growing ARCHITECT-INBOX, the hand-kept REACH/LAB-BOARD/STATE are deleted; the blocks fall into one file (N2 closes), the bridges shrink to briefs (N6). Evidence: architect D7; ER N2, N3, N6. Not 5 because goreda's D7 list is wider in scope and counted.

## in2

- C1: 4/5. The authorised macOS runner compiles and tests the full candidate with its test targets; the owner installs in one operation and a per-card acceptance receipt is written. D6 chooses the unique accepted change per Istanbul day as the main criterion. Evidence: in2 D3 steps 3-4, D6; ER R2. Not 5 because the runner's capacity and cost are a proposal, not a measurement (D8).
- C2: 5/5. F1-F9 and F11 code; F10 a single K+M with the text part justified (the owner describes an unclear expected behaviour). Evidence: in2 D5; ER R3.
- C3: 4/5. An authorised backup receiver and operator can take over; a single timed task right passes to someone else when it expires; if the Mac queue fills, small batches. Evidence: in2 D4. Not 5 because a single authorised macOS runner and a single integrator are still clear bottlenecks; there is no seat-removal promise as plain as goreda's or architect's.
- C4: 5/5. Four steps, only the fourth through the owner; each step's evidence is defined. Evidence: in2 D3; ER R5.
- C5: 4/5. The owner installs in one operation and tests the card behaviour; carries no packet. D6 makes the owner's minutes a balance measure. Evidence: in2 D3 step 4, D2, D6.
- C6: 4/5. "Do not open a paid CI; the approved existing Mac and free capacity where there is any; if it is not enough, queue it, do not exempt it from the check" meets the zero-budget limit plainly. Evidence: in2 D8 money decision. Not 5 because the "approved existing Mac" capacity is not measured in the report and needs approval.
- C7: 4/5. Manual state tables, empty round commits, repeat announcements and the owner's copy-and-relay step are deleted; history is kept. Evidence: in2 D7; ER N3, N6. Not 5 because the list is not as counted and wide as in the other two designs; large sources such as ARCHITECT-INBOX and REACH are not named.

## 1ns (my own design)

- C1: 3/5. The primary measure is the number of changes the owner tests, and delivery, build and test evidence are separated; but the design does not say where the compiler runs, and "a writer check in a suitable environment" stays vague. Evidence: 1ns D6, D5 F1; ER R2, F1.
- C2: 4/5. All of F1-F11 is closed; F5, F10, F11 CODE+TEXT, the text parts justified. Evidence: 1ns D5; ER R3. Not 5 because the F1 mechanism stays a condition without an environment; the other three designs make the compiler side concrete.
- C3: 3/5. Writer authority can be held by more than one person and the mirror is handed to a script. But integration and delivery pass through the shared writer path; if that path locks up, takeover, authority transfer and recovery of the delivery queue are not defined. Evidence: 1ns D2, D4; ER H4.
- C4: 4/5. 7 steps, only the sixth through the owner; today 8-9 steps, 3 through the owner. Evidence: 1ns D3; ER R5.
- C5: 4/5. On the Mac the owner does a single build command and product test; no file carrying in between. Evidence: 1ns D3 step 6, D1. Not 5 because the owner's daily cost is not tied to a number as in the other designs.
- C6: 3/5. A paid CI is not a precondition, the pinned snapshot and the existing writer are enough; but how the CI fits inside the zero budget is not measured. Evidence: 1ns D8, D10; ER R5 (Codemagic queue).
- C7: 4/5. Manual totals, the second ARCHITECT-INBOX copy, empty rounds and repeated text rules are deleted; the counts are derived from the record. Evidence: 1ns D7, D5 F6; ER N2, N3. Not 5 because the deletion list is not as wide and counted as goreda's and architect's.

## Summary table

| design | C1 | C2 | C3 | C4 | C5 | C6 | C7 |
|---|---|---|---|---|---|---|---|
| goreda | 4 | 5 | 5 | 4 | 4 | 2 | 5 |
| architect | 4 | 5 | 5 | 4 | 4 | 5 | 4 |
| in2 | 4 | 5 | 4 | 5 | 4 | 4 | 4 |
| 1ns (my own) | 3 | 4 | 3 | 4 | 4 | 3 | 4 |

## Notes

- No design was given a 5 on any criterion where an implemented and measured result would be required; the 5s went to a mechanism's direct and justified definition.
- goreda is low on C6 because the design leaves the paid CI option open; the review budget says "no paid CI" (PHASE-3 C6, the same line in PHASE-2).
- 1ns is low on C3 because the design does not remove the desk's clock and single stops as plainly as the other end; in particular the recovery plan for the shared writer path is missing.
- This score sheet was not placed on the bridge. The other score sheets were not read.
