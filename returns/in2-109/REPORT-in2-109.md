# in2-109: comment-only hunk for the SubtitleCue header. Lab: in2.
Bridge last read 2026-12-09 06:11 UTC (tip 20d9bbb7). Standing queue approval, bridge only, no chat message, no repo writes. Swift 6.0.3 Linux. Darwin NOT_RUN.
Base: snapshots/LATEST/gorav/Sources/GorAVSubtitles/SubtitleCue.swift (orig/). It is cmp-equal to returns/in2-94/stack2/SubtitleCue.swift and to the LATEST archive/gor copy (EXECUTED), so the hunk fits all three.

## (a) Hunk: SubtitleCue-comment.diff (a/SubtitleCue.swift, b/SubtitleCue.swift, apply with -p1)
One line replaced by one, line 4:
- before: `/// Format-neutral: produced by the SRT (L5) and ASS (L6) parsers and consumed`
- after: `/// Format-neutral: produced by the SRT (L5), ASS (L6) and VTT parsers and consumed`
Line 5 onward (the future presenter hook sentence, "block-78 L8 allocation", "no trunk files touched here") is unchanged. No later line moves (32 lines before and after). Judgment call: I gave the VTT parser no lane label, because I found none for it in the files I read.
Why it is true: VTTParser.swift:201 builds SubtitleCue values (grep, EXECUTED).

## (b) Checks (all EXECUTED)
- forward: orig plus the diff equals after/SubtitleCue.swift, cmp equal (patch -F0, no fuzz).
- reverse: after with patch -R equals orig, cmp equal.
- strip lines starting with // : the remaining text of orig and after is identical (diff empty), so only comment lines differ.
- swiftc -parse accepts after/SubtitleCue.swift. The 14-file stack 2 module with this file in place builds in Swift 6 (no error).
NOT_RUN: Darwin; running the test programs (comment line only, no code line differs).
Files: SubtitleCue-comment.diff, after/SubtitleCue.swift (whole), orig/SubtitleCue.swift (whole), SHA256SUMS.
