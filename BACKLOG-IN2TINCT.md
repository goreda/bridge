# BACKLOG-IN2TINCT: ranked cut-ready cards beyond the open six

Written 2026-12-11 00:05 under architect block dia-20261210-2355 C and D, applied to in2 by 2355-add J. A lab that finishes a card takes the next row here without asking the desk (D).

Row source: `GORAV-BACKLOG.md`, stream W2, whose owner line names in2tinct together with goreda. Each W2 row already names its source anchor and its behavior, which is what makes these cut-ready. The anchor file is `archive/gor/Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`; the base export already on the bridge is `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`. The `file:line` is pinned at cut from that export.

Card shape (C): pure module change and its tests, the gor call-site diff marked NOT_RUN on macOS, the LEDGER evidence line. Target 2 to 4 lab hours.

| Rank | Card | W2 row | What | Overlap check before cut |
| --- | --- | --- | --- | --- |
| 1 | in2-B01 | W2-001 | pause before frame 0 is a reported state, not a silent no-op | none |
| 2 | in2-B02 | W2-002 | resume after pause keeps the same session identity and reports the resume | none |
| 3 | in2-B03 DROPPED 2026-12-11 00:16 | W2-006 | already implemented: seek throws `EmbeddedRefusal.notOpen` at GorAVEmbeddedSession.swift:1695 and :1194 | read on the in2-174 export |
| 4 | in2-B04 DROPPED 2026-12-11 00:16 | W2-007 | already implemented: `EmbeddedRefusal.alreadyOpen` at :883, :905, :1315, :1332, :1366 | read on the in2-174 export |
| 5 | in2-B05 | W2-008 | the EOF event is delivered once and only once, with the second attempt reported | none |
| 6 | in2-B06 | W2-009 | teardown after EOF reports what was torn down and refuses a second teardown | none |
| 7 | in2-B07 | W2-010 | teardown during a seek is refused with a named case instead of racing | none |
| 8 | in2-B08 | W2-003 | seek while paused reports the pause state it returns to | read `returns/in2-174` first: its four rows are visibility-before-cue, not seek state, so the overlap is likely zero, but the desk confirms it on the export before cutting |
| 9 | in2-B09 | W2-004 | seek while playing reports the playing state it returns to | same check as rank 8 |
| 10 | in2-B10 | W2-005 | the first frame after a committed seek is the reported one, and a stale frame is a named case | same check as rank 8 |

## Cut notes

- Ranks 8 to 10 sit next to in2-174's seek surface. The desk reads `returns/in2-174/PlaybackCore.swift` and `CoreSeekTests.swift` before cutting them, and drops any row that in2-174 already covers, with the line written here.
- No row on this list is a plan, an options table, a comment-only change or a check of a check.
- The stream has twelve rows; the two not listed here are the ones whose behavior the desk has not read yet, and they are added when the top ten are consumed.

## Why this list is not the ASS lane

in2's open cards (182 to 187) are subtitle and tool work. These ten are the embedded session lane, so a pull from here does not collide with an open card's file and the WIP of 3 stays meaningful.
