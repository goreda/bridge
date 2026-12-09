# in2-105: stale comments in the stacked subtitle module (stack 2, 14 files). Lab: in2.
Bridge last read 2026-12-09 05:38 UTC (tip 3721d2bb). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux. Darwin NOT_RUN. No code line changed anywhere. D1 to D7 not pre-judged.
Base: returns/in2-94/stack2 (orig/, 14 files) plus returns/in2-104 COMMENT-FIX.diff (hunks/104-COMMENT-FIX.diff; its after file is after/VTTParser.104.swift, cmp-equal to the chain below).

## (a) What I read, and what is stale
Only 2 of the 14 files differ from the in2-90 stack (cmp EXECUTED): VTTParser.swift (9 changed lines) and SubtitleSchedule.swift (39 lines). I read every comment of both, and grepped the comments of the other 12 for VTT, empty, lines, refuse, limit, Int.max, overflow.
| # | file:line (stack 2) | the comment says | the code does (probe, EXECUTED) | status |
| 1 | VTTParser.swift:20-22 | settings: unknown names refuse | cue settings skip unknown names (:328), REGION settings refuse | already fixed by in2-104 |
| 2 | VTTParser.swift:13 | STYLE and REGION: keyword ALONE on the line | "STYLE " and "STYLE<tab>" (keyword plus only space/tab) are STYLE blocks (:172, :177); "STYLE foo" is still a cue identifier | STALE, hunk H1 (in2-104 named it) |
| 3 | VTTParser.swift:17 | one or more text lines | a timing line with no text loads, lines == [] (:196, the missingText guard was removed by in2-92) | STALE, hunk H2 (new) |
Probe: probe/main.swift, rows P1-P8, outputs logs/probe.*.txt. P1/P2/P4 STYLE blocks skipped as style, P3 identifier "STYLE foo", P5 REGION with trailing space accepted, P6 identifier "REGION foo", P7/P8 cues with lines 0. Output is identical for stack 2 and the final file (comments only).
Not stale: SubtitleSchedule.swift:24-25 (clamp, Int.max) and :109-114 (issueCount) match the code; :17-18 (cap) still holds.

## Noted, no hunk
- Dead case: VTTError.missingText (VTTParser.swift:43) is no longer thrown by the parser after in2-92 (grep: only the declaration). Code, not a comment: left alone. A caller that switches on it still compiles.
- Pre-existing, not caused by the stack: SubtitleCue.swift:3-5 says the cue is produced by the SRT and ASS parsers; VTTParser also builds it. Comment only; no hunk made, because the sentence also talks about a "future presenter hook" and I can't tell which parts goreda still wants. Say if you want one.
- REGION `lines:0` now loads (:395, in2-92). The header has no sentence about REGION values, so nothing is stale; whether to add one belongs with D2 (open).

## (b) Hunks (hunks/, each forward and reverse EXECUTED, base = after/VTTParser.104.swift)
| hunk | what | lines changed | fwd cmp | rev cmp |
| H1.diff | 13-14: "keyword alone, or followed only by space/tab; "STYLE foo" is a cue identifier" | 2 replaced by 2 | equal | equal |
| H2.diff | 17: "zero or more text lines (...; none gives lines == [])" | 1 replaced by 1 | equal | equal |
| H1+H2.diff | both | 3 replaced by 3 | equal | equal |
No later line moves in any of them. Chain EXECUTED: stack2 VTTParser + 104-COMMENT-FIX.diff + H1+H2.diff == after/VTTParser.104+H1+H2.swift (cmp equal). Paths in the diffs are a/VTTParser.swift b/VTTParser.swift (apply with -p1).
Comment-only: lines starting with /// removed, the remaining text of orig/VTTParser.swift equals each after file (diff empty, all 3). swiftc -parse accepts orig, 104, 104+H1, 104+H2, 104+H1+H2 (logs/parse.*.txt, 5 of 5).
NOT_RUN: a full module build of the after files (not asked; comment lines only), Darwin.

## (c) Limits
No code line touched. No decision pre-judged: the wording of H2 states what the code does today (lines [] loads) and does not say it should; if D1 later refuses empty cues, H2 changes with it.
Wording is mine (judgment call). Files: REPORT, SHA256SUMS, hunks/, after/, orig/ (14 stack 2 files, whole), probe/main.swift, logs/.
