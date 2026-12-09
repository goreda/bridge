# 1ns-127 second reader: in2-90 (stacking check)
EXECUTED: hash checks, STACK.diff forward and reverse, full 9-step apply replay, the in2-69-R8 vs in2-83 conflict reproduction, log reads. NOT_RUN: Swift, builds, tests.

## (a) STACK.diff forward and reverse
sha256sum -c: 0 non-OK. Forward: the 13 base files + patch -p1 STACK.diff gives a 14-file tree, diff -r == stack/ (EXECUTED). The in2-65 EmbeddedCuePacket copy (sha 11a30b20bb43e425, prefix verified against the report) is NOT what the diff creates: the diff's new-file hunk carries the FINAL stacked content, cmp == returns/in2-86/after/EmbeddedCuePacket.swift, not the in2-65 original (see e1). Reverse: stack/ + patch -R -p1 gives exactly the 13 base files, each cmp-equal, EmbeddedCuePacket.swift removed (EXECUTED).

## (b) Apply-log fuzz and offset
Re-ran the whole 9-step sequence from scratch on base + in2-65 file (steps: in2-67, 68, 69-SRT-only via sed -n 1,33p of in2-69/FIXES.diff, 70, 72, 74, 80, 83, 86). Every step: exit 0, no fuzz, no offset, no rejects (patch prints offsets and fuzz when present; none appeared). Final tree diff -r == stack/. Two steps singled out per the card: step 3 (in2-69 SRT hunks, one file SRTParser.swift, exit 0, 0 fuzz 0 offset) and step 9 (in2-86, EmbeddedCuePacket.swift, exit 0, 0 fuzz 0 offset). Claim holds.

## (c) in2-69 R8 vs in2-83 conflict
Reproduced. Applied the R8 hunks (lines 34-end of in2-69/FIXES.diff) to base SubtitleSchedule.swift: exit 0. Then patch --dry-run of in2-83/FIXES.diff: "Hunk #1 FAILED at 12. 1 out of 1 hunk FAILED", exit 1. Byte-identical wording to logs/in2-69-vs-in2-83-conflict.txt. The two rewrite the same function and cannot both apply; in2-83 was applied per the card order. Claim holds.

## (d) Report table vs logs, three programs
- tests86 (out/t866.txt, t865.txt): TOTAL PASS 54 FAIL 0, both modes. Report says 54/0 both. MATCH.
- in2-69 SubtitleScheduleTests (out/t69sched6.txt, t69sched5.txt): TOTAL PASS 17 FAIL 7 both modes; the 7 FAILs are g3, g4, g5, g6, g8, g9, g10 (lists over the 10000-issue cap), and out/t69sched_nocap6.txt (edited test copy, issueLimit 1_000_000_000) is TOTAL PASS 24 FAIL 0. Report says 17/7 both modes, 24/0 with the cap lifted, issuer file unedited. MATCH.
- SRTR7Tests original (out/t69srt6.txt): TOTAL PASS 22 FAIL 2; the 2 FAILs are a4b and a4c (old R7 behaviour in2-74 changed). Report says 22/2 both modes with a4b/a4c named. MATCH. Also spot-read t67dec6: 158/0, matching the table.

## (e) What the report does not say
1. The STACK.diff new-file hunk for EmbeddedCuePacket.swift contains the POST-in2-86 content, not the in2-65 file the S0 pre-step copies. Consequence: applying STACK.diff onto a tree that already has the in2-65 file fails on that file ("would create the file ... which already exists"), so the diff is only clean against the bare 13-file base; and the S0 copy step is not reconstructible from the diff alone. Nothing wrong with the result (forward cmp == stack/), but the report's "shows it as a new file" understates this.
2. cmp/SUMMARY.txt lists two rows the report text does not quote: t80-vs-in2-80 (WITHOUT -D SETDELAY_BOOL) differs by 7 lines, and the diff shows the c1-c4 checks compile as PASS in the old API and SKIP in the stacked tree; expected and consistent with the report's flag note. p76-vs-in2-80after is exactly the 4 added T01..T04 rows (verified in the .diff: 89a90,93), matching the report's "4 extra rows, no other".
3. p86-vs-in2-86after shows 35 diff lines but p86AFTER (with -D AFTER) is 0; the report's (d) quotes only the -D AFTER comparison, which is the right one; the unflagged 35-line diff is the before-API probe output, not an interaction.
4. Counting caveat repeated: grep -c '^FAIL' on these logs counts the "FAILURES" trailer (8 lines for 7 fails); the TOTAL lines are the authoritative counts.
5. Nothing contradicts the issuer. The full replay landing cmp-equal on stack/ is an independent check of the whole chain, not just the two named steps.

Swift NOT_RUN throughout; all verification by patch, cmp/diff and log reads. Second reader: 1ns-127. Max 90 lines.
