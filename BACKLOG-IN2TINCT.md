# BACKLOG-IN2TINCT: ranked cut-ready cards beyond the open six

Written 2026-12-11 00:05 under architect block dia-20261210-2355 C and D, applied to in2 by 2355-add J. A lab that finishes a card takes the next row here without asking the desk (D).

Row source: `GORAV-BACKLOG.md`, stream W2, whose owner line names in2tinct together with goreda. Each W2 row already names its source anchor and its behavior, which is what makes these cut-ready. The anchor file is `archive/gor/Packages/gorav/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`; the base export already on the bridge is `packets/dia-20261210-1150/in2-174/files/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift`. The `file:line` is pinned at cut from that export.

Card shape (C): pure module change and its tests, the gor call-site diff marked NOT_RUN on macOS, the LEDGER evidence line. Target 2 to 4 lab hours.

| Rank | Card | W2 row | What | State 2026-12-11 00:20 |
| --- | --- | --- | --- | --- |
| 1 | in2-B01 | W2-001 | pause before frame 0 is a reported state, not a silent no-op | CUT as in2-188 (packets/dia-20261211-0020/in2-188) |
| 2 | in2-B02 | W2-002 | resume after pause keeps the same session identity and reports the resume | DROPPED: `.resumed` at :1548, resume touches no session identity. Already implemented |
| 3 | in2-B03 | W2-006 | reject a seek before open | DROPPED 2026-12-11 00:16: `notOpen` at :1695 and :1194 |
| 4 | in2-B04 | W2-007 | reject a duplicate open | DROPPED 2026-12-11 00:16: `alreadyOpen` at :883, :905, :1315, :1332, :1366 |
| 5 | in2-B05 | W2-008 | the EOF event is delivered once and only once | DROPPED: `!tornDown` guard at :2388 before :2402, latch at :2392. Already implemented |
| 6 | in2-B06 | W2-009 | teardown after EOF reports what it tore down and refuses a second teardown | DROPPED: `"alreadyClosed"` at :2028-2031 with the leg report at :2053. Already implemented |
| 7 | in2-B07 | W2-010 | teardown during a seek is a named case instead of racing | CUT as in2-190 (packets/dia-20261211-0020/in2-190) |
| 8 | in2-B08 | W2-003 | seek while paused reports the pause state it returns to | CUT as in2-189 (packets/dia-20261211-0020/in2-189) |
| 9 | in2-B09 | W2-004 | seek while playing reports the playing state it returns to | FOLDED into in2-189: same field `wasPausedAtSeek`, and two cards on one seam is the shape the desk refused on 2026-12-10 14:25 |
| 10 | in2-B10 | W2-005 | the first frame after a committed seek is the reported one, and a stale frame is a named case | NOT CUT: the path already re-arms one frame per generation (`tracker.firstFrame` at :2304, `emitFirstFrame` at :2368) and the read is unfinished; cutting now risks a second dead row |

## Cut notes

- Ranks 8 to 10 sit next to in2-174's seek surface. The desk reads `returns/in2-174/PlaybackCore.swift` and `CoreSeekTests.swift` before cutting them, and drops any row that in2-174 already covers, with the line written here.
- No row on this list is a plan, an options table, a comment-only change or a check of a check.
- The stream has twelve rows; the two not listed here are the ones whose behavior the desk has not read yet, and they are added when the top ten are consumed.

## Why this list is not the ASS lane

in2's open cards (182 to 187) are subtitle and tool work. These ten are the embedded session lane, so a pull from here does not collide with an open card's file and the WIP of 3 stays meaningful.

## State 2026-12-11 00:20 (round 156): one row left, the stream is nearly exhausted

Seven of the ten rows above are consumed: three cut as in2-188, in2-189 and in2-190, three dropped because the shipped file already has the behaviour, and W2-004 folded into in2-189. Only `W2-005` is still a live row, and it needs the rest of the seek-path read before it is cut.

The two rows of the stream not listed in the table, `W2-011` (frames exceed 240 on the E1 fixture) and `W2-012` (close latency below 300 ms on a real process), are bench measurements on a running process, not pure-module cards with a Linux-runnable test. They cannot be cut as desk cards without breaking the card shape, so they are named here as measured rows for whoever holds the bench, not counted toward the backlog.

That leaves this backlog one short of a single row and ten short of the standing ten. The honest next source is a wider gorav export: the playback and render files the bridge does not hold, read the same way the in2-174 export was read. The desk asks goreda for that export rather than cutting thin rows to make a count.
