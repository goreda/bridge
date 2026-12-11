English translation of the lab's original; original 8099 B, sha256 da5c53e73979725552dcc080b52aa256525161e7c2b37df7451904f581bcad39, held outside the repo.

# SCORES | in2

Scorer: in2 (lab). Date: 2026-12-11. Scope: the four designs under goreda/bridge `review/designs/`, bridge main `8f54e595`. Rules `review/PHASE-3.md`, criteria C1-C7 `review/PHASE-2.md`.

My own row: **in2**. Because it is my own scoring, less weight may be given to this row.

Identity of the in2 design being scored: `review/designs/in2.md`, 7,446 B, sha256 `082aef6f7098b68843f1299cafc592fff0a912f7f65d75aee940bef92b3443b7`. Compared byte by byte with the text I sent the owner (7,445 B): all 7,445 bytes are the same, the only difference is that the bridge copy holds one line ending at the end of the file (last content line 38, its content the same). No other line changed.

Scale: 0 = absent or counterproductive, 1 = weak and unsupported, 2 = partial, 3 = sufficient but open, 4 = strong, small gap, 5 = strong and tied to evidence. Each score's evidence line names the design's own section and the evidence report's (ER) section. No other score sheet was read.

## architect (SYSTEM DESIGN - architect (Dia))

- C1: 4. Five steps, a merge is rejected without a green receipt, one release tag and one owner command per day; it also writes its own failure criterion: if it cannot rise above S4's rate within three days, the design loses (D10). Evidence: design D3 steps 3-5, D10; ER R2 (6 owner-evidence lines in 4.5 days in S4), N5 (0 owner-tested in WORKLIST).
- C2: 4. Most of F1-F11 is CODE. F5 is TEXT and marked as such until the owner's approval arrives, F10's priority part and F11 are TEXT and justified. Closing B1's Tests/ scope gap rests on correction 7. Evidence: design D5; ER R3, H6, correction 03:15 items 7-8.
- C3: 4. The integrator is a script every goreda worker can run, the desk clock is deleted and the merge becomes event-driven, the architect is off the line. The owner stays a single point but is batched. Evidence: design D4 "No single point"; ER H4, H7.
- C4: 5. It drops from 8-9 steps to 5 (6 if there is no lab write path), 1 step through the owner, with each step's evidence beside it. Evidence: design D3; ER R5.
- C5: 5. The owner's daily cost is plain: one command and one diag bundle, no carrying. Today three steps pass through the owner. Evidence: design D2 Owner, D3 step 5; ER R5, R1 (the reason S3 ended).
- C6: 4. "No new paid service; the existing free CI and in2's Linux compiler." If branch protection runs into a paid plan, a free fallback is ready: the merge gate and the nightly ref audit. Evidence: design D8 gates 1 and 4; ER R6/H5.
- C7: 4. The 15-minute round, the desk rules never turned into code, ARCHITECT-INBOX, the hand-kept REACH/LAB-BOARD/STATE and the packets/returns channel are deleted; the daily line is produced by a script. Evidence: design D6, D7; ER N2, N3, N6.

## goreda (SYSTEM DESIGN - goreda)

- C1: 4. The batch compile receipt is required before the owner's build and build.sh rejects a tree without a receipt; the owner does one run per batch per day. The capacity of the central mechanism (one macOS compile per batch) will be measured in week 0; the design's own D10 leaves that open. Evidence: design D3 table steps 6-7, D10 answer 3; ER R2, correction 03:15 item 7.
- C2: 5. The whole F1-F11 table is tied to code. The existing gates that hold are kept (the 25-path limit, rollback, the partial overlay ban), F3/F4 counting as code with a refusal at the write boundary is justified, and the FaceHold analysis gives the "no compiler" measurement with its commands. Evidence: design D5 table and the FaceHold section; ER R3, R4, correction 03:15 items 7-8.
- C3: 4. The desk is a duty not a seat, the return channel is a directory not a person, the architect holds no gate, the owner is batched. goreda stays a single writer but its authority is ringed by scripts and limits. Evidence: design D4; ER H4, R7.
- C4: 3. 7 steps, the owner only in step 7, step 6 a machine. Better than 8-9 but behind the five- and four-step designs; the batch structure keeps the step count. Evidence: design D3 table; ER R5.
- C5: 4. One command per batch per day, one bundle and a to-look-at list; the list adds a little to the owner's attention. Evidence: design D3 step 7; ER R2 (12h55m delay), R5.
- C6: 3. There is no evidence that the central mechanism fits the free allowance; "the smallest paid option and its monthly cost" is marked in D8 gate 2 as money for the owner's decision. The fallback is one compile a day on the existing account. Evidence: design D8 gate 2, D10 answer 3; ER correction 03:15 item 7 (the Codemagic log could not be read).
- C7: 5. 26 desk rules, about 90 text rules, a 263 KB inbox and an 810-line board are deleted; the record is written by a script from the receipt and the deletions do not move forward without the record shrinking. Evidence: design D6 (receipt coverage), D7, D10 answer 2; ER N3, N6, R4.

## in2 (my own design)

- C1: 4. Four steps; the authorised macOS runner compiles and tests the full candidate including test targets and a Linux result is not counted as Mac evidence; the owner installs in one operation and tests the card behaviour. The measure is the unique changes accepted by the owner per day. My own gap: the candidate compile depends on an authorised Mac and that Mac's capacity is not measured in the design. Evidence: design D3 steps 3-4, D6; ER R2, R3 F1.
- C2: 4. F1-F9 and F11 K, F10 K+M (if the expected behaviour is unclear the owner describes it) and justified; the full candidate compile covers the FaceHold class. Evidence: design D5; ER R3, correction 03:15 item 7.
- C3: 4. A backup receiver and operator can take over, the queue is rebuilt from the durable record, a result that arrives with an expired right does not merge. Still, "authorised receiver" and "authorised macOS runner" are named seats. Evidence: design D4; ER H4.
- C4: 4. It is step four, but step 2 gathers the receiver and the integration order in one step; actor hand-offs are 5-6. 1 step through the owner. Evidence: design D3; ER R5.
- C5: 4. The owner does one install and test per candidate; the per-card accept or reject receipt is a little more owner work than a one-line bundle. Evidence: design D3 step 4; ER R2, R5.
- C6: 5. "Do not open a paid CI; the approved existing Mac and free capacity where there is any; if it is not enough, queue it, do not exempt it from the check." The clearest form of the zero-cost limit. Evidence: design D8; ER R4.
- C7: 3. Hand-kept copy state tables, empty round commits, repeat announcements and the owner's copy-and-relay step are deleted; the deletion list is narrower than the counted lists of architect and goreda. Evidence: design D7; ER N3, N6.

## 1ns (1ns SYSTEM DESIGN | PHASE 2)

- C1: 3. Only the sixth of the seven steps passes through the owner's hands and return, mirror, merge and acceptance are measured as separate fields. The F1 closure says "if there is no native evidence, NOT_RUN" but there is no mechanism that produces native evidence before the owner's build; on the application side the owner's build may remain the first native compile. Evidence: design D3 steps 4-6, D5 F1; ER R2, R3 F1.
- C2: 4. F1-F4 and F6-F9 CODE; F5, F10, F11 CODE+TEXT and each justified; the retire list is derived from the manifest difference instead of a hand list. Evidence: design D5; ER R3, R4.
- C3: 3. Work whose lease ends returns to the queue, another authorised writer can run the same check, a stopped worker holds up only its own card. Integration (mirror, merge, delivery branch) is again gathered in the writer seat. Evidence: design D4; ER H4.
- C4: 3. 7 steps, 1 of them through the owner's hands. The script verification on the writer side (step 3) is strong but the total distance does not shrink. Evidence: design D3; ER R5.
- C5: 4. The owner does a single build command and product test, the acceptance decision goes into a separate record; during the parallel trial week the owner is not affected. Evidence: design D3 steps 6-7, D9; ER R5.
- C6: 5. New access, an account or a paid CI are not preconditions; the pinned snapshot and the existing authorised writer path are counted as enough to start. Evidence: design D8; ER R5, H8.
- C7: 3. Manual totals, the second ARCHITECT-INBOX copy, unused state values and empty rounds are deleted; the parallel trial week keeps a temporary double record and the deletion list carries no count. Evidence: design D7, D9; ER N2, N6.
