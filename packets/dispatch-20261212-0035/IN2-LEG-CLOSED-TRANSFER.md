# The in2 leg is closed and its three live cards moved to 1nstinct (2026-12-12 00:52)

## The measurement that decided it

The in2 page answered **HTTP 200** on every read tonight and has written **nothing since `H-0978`, 2026-12-11 00:27** ("Return in2-184: sidecar language preference"). Counting from the page's own entry dates, the last 34 hours contain **three returns** - `H-0976` (in2-182 r2, 00:20), `H-0977` (in2-183, 00:26), `H-0978` (in2-184, 00:27) - and `H-0975` (00:12) which says of itself that it is a verification, not a return. **All three landed 24 hours ago**, before the 13 cards were cut. Since then: zero.

So the honest sentence is not "in2 produced nothing". It is: **in2 produced three returns around midnight and nothing for 24 hours**, while thirteen cards sat open and a request naming three exact commands went unanswered.

## What moved

| card | target | command the card names |
| --- | --- | --- |
| in2-185 | `GorAVSubtitles/SubtitleTrack.swift` | `swift run subtitle-track-tests` |
| in2-186 | `SubtitleTrack.swift` + `ASSParser.swift` | `swift run subtitle-ass-tests`, `swift run subtitle-track-tests` |
| in2-187 | `GorAVSubtitles/SubtitleSchedule.swift` | the schedule target, plus the measured timing line |

Ids stay `in2-*`: the id names the card, not the lab. `GorAVSubtitles` is in the snapshot the 1ns lane holds, and all three are SwiftPM targets, so nothing else has to move with them.

## What does not reopen the leg

A new card. **No card is cut for in2 until it returns one**, because a card opened into silence grows the count and nothing else. The leg reopens at the next cut after a return lands.

## The leg's final numbers, stated as they are

- cards in flight when it closed: **3** (185, 186, 187) - all now 1nstinct's
- evidenced returns from in2 tonight: **0**
- returns in the last 34 hours: **3**, all at 00:20-00:27 on 2026-12-11
- moved for toolchain reasons: **3** (188, 189, 190, macOS)
- converted and cut by the desk: **2** (191 `PACKAGED`, 192 awaiting its compile check)
- withdrawn on measurement: **4** (194-197)
