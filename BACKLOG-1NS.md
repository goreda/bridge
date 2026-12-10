# BACKLOG-1NS: ranked cut-ready cards beyond the open nine

Written 2026-12-11 00:05 under architect block dia-20261210-2355 C and D. A lab that finishes a card takes the next row here without asking the desk (D). The desk records the pull in `QUEUE-1NS.md` on the next round and cuts the packet with the file named here.

Row source: `snapshots/LATEST/gorav/docs/LEDGER.tsv`, rows whose state is `none`. The row id, its configured value and its state are read from that file. The `file:line` inside the module is pinned at cut from the base export named in each row, and the card is not cut until that line is read: the desk does not put a line number on a card it has not seen.

Card shape (C): pure module change and its tests, the gor call-site diff marked NOT_RUN on macOS, the LEDGER evidence line. Target 2 to 4 lab hours.

| Rank | Card | M1 row | What | Base export (files) |
| --- | --- | --- | --- | --- |
| 1 | 1ns-B01 CUT as 1ns-224 on 2026-12-11 00:16 | `CONF-global-sub-font-size` (30) | the configured font size reaches the style as a scaled size, with the mpv 30 treated as a fraction of the default, and a typed refusal for a value that is zero or negative instead of a silent clamp | `packets/dia-20261210-1405/1ns-222/files/base-SubtitleTypography.swift` |
| 2 | 1ns-B02 HELD: no border-size seam in the exported typography file; needs the ASS style or renderer export before a cut | `CONF-global-sub-border-size` (0.5) | border size as one pure mapping on the typography module, with the 0 case (no border) reported as a case and not as a zero width | same export |
| 3 | 1ns-B03 HELD: no spacing field in the exported typography file; same prerequisite | `CONF-global-sub-line-spacing` (-15) | line spacing applied to the style with the negative sign preserved and the unit stated; a refusal when the value would make lines overlap | same export |
| 4 | 1ns-B04 | `CONF-global-sub-spacing` (-0.25) | letter spacing as a separate seam from line spacing, with the sign preserved | same export |
| 5 | 1ns-B05 | `CONF-global-sub-margin-x` (100) and `CONF-global-sub-margin-y` (5) | one card for both margins, per the C merge rule: two rows that land in the same margin function are one card, with the x and y defaults carried and the boundary case reported | same export |
| 6 | 1ns-B06 | `PROP-sub-pos` | the sub-pos property read path returns the position with its own type, and an unset property is a named case, not a zero | `packets/dia-20261210-1405/1ns-223/files/base-SubtitleCue.swift` |
| 7 | 1ns-B07 | `PROP-sub-scale` | the sub-scale property read path, same shape as B06, with the launch sub-scale value as the fallback and the source of the value reported | same export |
| 8 | 1ns-B08 | `LAUNCH-sub-visibility` | the launch `--sub-visibility=no` decision becomes a typed launch value instead of a literal in the argument list, with the HUD reason carried | `packets/dia-20261210-1150/1ns-204/files/Sources/GorAVSubtitles/SubtitleController.swift` |
| 9 | 1ns-B09 | `PROP-sub-start` and `PROP-sub-end` | one card for the cue-time property pair: both read paths report the same cue and refuse the same way when no cue is active, which is the family rule applied to two rows on one read path | `packets/dia-20261210-1405/1ns-223/files/base-SubtitleCue.swift` |
| 10 | 1ns-B10 | `CONF-global-sub-ass-override` follow-through | the override policy already returned in in2-180 gets its gor call site pinned: the card is the call-site diff plus the test that the policy reaches the plan, and it is product work because today the policy has no caller in the product tree | `packets/dia-20261210-1405/1ns-220/files/base-SubtitlePlan.swift` |

## Cut notes

- Rank 5 and rank 9 are already merged pairs. Cutting them as separate single-function cards is what C forbids.
- Every row above is state `none` in the LEDGER at `snapshots/LATEST`. A row that has moved to `source` or `linux-run` before the cut is dropped from this list and the reason is written here in the next round.
- B10 is the only row here that depends on a return already decided (in2-180, INTEGRATE). Its base export is the plan file, and the call site is on the gor side, so it is the one card on this list that needs a gor read before it is cut.
- Nothing on this list is record work, verification work or a check of a check. There are no plan, options or comment-only cards here.

## Owed beyond the ten

The subtitle module has more `none` rows than these ten (the full `CONF-global-sub-*` and `PROP-sub-*` sets). When the ten are consumed the desk re-reads `LEDGER.tsv` and refills this file in the same round, so the list never drops below ten while `none` rows remain.
