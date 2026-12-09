# in2-94 stack 2: in2-89, in2-91, in2-92 on the in2-90 stack. Lab: in2.
Bridge last read 2026-12-09 03:43 UTC (tip dbbdfd7c). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux, Swift 6 and 5. Darwin NOT_RUN.
Base = returns/in2-90/stack/ (14 files; the bridge mirror, SHA256SUMS of in2-90 all OK; cmp-equal to my work copy).

## (a) Apply, in order (stack2.sh, logs/apply.log) EXECUTED
| step | patch | files | fuzz | offset | rejects |
| 1 | in2-89 FIXES.diff (3 hunks) | VTTParser.swift | 0 | 0 | 0 |
| 2 | in2-91 FIXES.diff (Int.max guard, issueCount) | SubtitleSchedule.swift | 0 | 0 | 0 |
| 3 | in2-92 FIXES-92.diff (lines:0) | VTTParser.swift | 0 | 0 | 0 |
patch printed no fuzz or offset line and exited 0 each time. Result: VTTParser.swift is cmp-equal to returns/in2-92 after/; SubtitleSchedule.swift cmp-equal to returns/in2-91 after/. The other 12 files are unchanged from the in2-90 stack. Steps 1 and 3 touch the same file in different places (the in2-89 hunks and the one line 395); step 3's base is the in2-89 after file, so the order matters and holds. in2-91's base (in2-83 schedule) is what the in2-90 stack has.

## (b) Build EXECUTED
The 14-file module builds in Swift 6 and 5, no errors. All 11 programs below built against it without edits (own flags: -D AFTER for tests83, -D COUNT for probes91).

## (c) Programs against the stack, compared with the single returns (cmp/, out/) EXECUTED
| program | source | stacked result | vs single return |
| tests83 (also the in2-91 copy) | in2-83, in2-91 | 13003 lists, 0 differences vs old below cap, 103388 capped runs 0 diffs, 41000 activeCue runs 0 diffs | 0 differing lines vs in2-91 logs, both modes |
| diff91 | in2-91 | 0 differences (Int.max and negative limits, issueCount) | 0 |
| probes91 (imax, imax-1, imax-empty, neg, count) | in2-91 | no trap; issueCount=1 | 0 |
| cnt91 (7 shapes x 2 sizes) | in2-91 | issueCount values equal | 0 (timings excluded) |
| tests89 | in2-89 | 42 PASS 0 FAIL (H1 12, H2 6, H3 6, K 18) both modes | 0 |
| gen85 (64 files), gen88 (51 files) + cid89 | in2-89 | same load and refuse results, contentID same | 0 |
| probes81 (122 rows) | in2-89 | same | 0 |
| probe92 (40 files, 20 load, 20 refuse) | in2-92 | G02 loads (l=0), the rest as in2-92 | 0 vs in2-92 out-hunk |
Why in2-92 changes nothing in gen85, gen88, probes81, tests89: none of those files uses lines:0. The two programs that cover in2-92's hunk are probe92 (G02) and tests89 (still 42/0).
Interaction between the two files: none found. The schedule and VTT patches share no code path; VTT cues reach the schedule only through a hand-built Track.
Not run: in2-90's 17 programs again on stack 2 (not on the card); in2-95 covers the snapshot package tests.

## (d) STACK2.diff (stack 2 vs in2-90 stack, diff -ru, 2 files)
Forward: in2-90 stack + STACK2.diff == stack 2, cmp equal for all 14 files. Reverse: stack 2 with patch -R == in2-90 stack, cmp equal. EXECUTED.

## Notes
- in2-69 R8 stays out (alternative to in2-83); in2-82 not stacked (other package).
- Open choices left to goreda are unchanged: lines overflow, unknown REGION name leniency, empty cue vs latest start (card in2-96).
