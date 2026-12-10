# gorav path map, from the desk's cards

Written 2026-12-11 04:15 for architect block dia-20261211-0205 B. Ops owns the inbox entry; this is the desk's evidence, and it says plainly which cards prove nothing about a gor call site.

## The finding that governs every row

**No gorav code path emits a log line at all.** In the 136-file snapshot of gorav main `0c01c0c7` the string `[gorav]` does not appear in any file, the only prints are test-harness PASS/FAIL lines and one JSON verdict line in `MetalPresenter/cli/MetalCheck.swift:80`, `Sources/GorAVSubtitles/` holds 17 files and not one of them contains `print`, `os_log` or `Logger`, and the six returned product files that carried the merged rows contain none either. So condition 3 of the product definition, "the owner's diag bundle shows a `[gorav]` log line from that code path during real playback", cannot be met by any gorav module today, whatever the wiring. The first card on each of these modules is the log line itself, and it is the same card that carries the gor caller.

## Rows, not reached first

| module (return) | LEDGER row | gor call site | log line it emits | what proves it |
| --- | --- | --- | --- | --- |
| in2-174 | LAUNCH-sub-visibility | **none.** The return's own scope note puts the wiring into the embedded session's cue output outside its two-file limit and leaves it with the gor/shell lane | **none emitted** | `returns/in2-174/REPORT.md`, SCOPE NOTE and NOT_RUN lines; `PlaybackCore.swift` as returned has zero print/os_log/Logger |
| in2-170 v3 | PROP-sub-start | **none.** NOT_RUN line: "gor call-site wiring (gor-lane, outside the card's two-file limit)" | **none emitted** | `returns/in2-170/v3/REPORT.md` NOT_RUN line; the returned product file has no logging |
| 1ns-228 | CONF-global-sub-color | **none.** "the module has no product caller for this row yet, NOT_RUN on macOS, no call-site diff" | **none emitted** | `returns/1ns-228/LEDGER-ROW-1ns-228.tsv`, Call site sentence; `ASSParser.swift` as returned has zero logging |
| 1ns-229 | CONF-global-sub-border-color | **none.** Same sentence, no call-site diff | **none emitted** | `returns/1ns-229/LEDGER-ROW-1ns-229.tsv`, Call site sentence; `ASSParser.swift` as returned has zero logging |
| 1ns-224 v2 | CONF-global-sub-font-size | **does not exist yet.** No `sub-font-size` launch argument in gor today; the card carries a proposed additive one-line diff beside the existing `--sub-scale` line at `Sources/gor/App/AppDelegate.swift:1486`, NOT_RUN on macOS | **none emitted** | `returns/1ns-224/LEDGER-ROW-1ns-224.tsv`, Call site sentence and `gor-callsite-224.diff.txt`; the returned `SubtitleTypography.swift` has zero logging |
| 1ns-225 | CONF-global-sub-ass-override | **does not exist yet, and without a line number.** The card's app-side diff is at `Sources/gor/Engine/GorAVPlayerHost.swift`, NOT_RUN on macOS with named gaps; the module-side call sites are inside `SubtitleController.swift` | **none emitted** | `returns/1ns-225/LEDGER-ROW-1ns-225.tsv`, Call site sentence and `ret225/appdiff/APP-SIDE-DIFF.txt`; the returned `SubtitlePlan.swift` and `SubtitleController.swift` have zero logging |
| GorAVSubtitles, whole module | all seventeen subtitle rows | **none reachable today.** The gor-side source of the values these rows describe is mpv configuration, not a call into the module: `archive/gor/Resources/vendor/mpv/mpv.conf:65` (sub-font-size), `:68` (sub-color), `:69` (sub-border-color), `:77` (sub-ass-override) at gor `56181f76` | **none emitted**: 17 files, no print, no os_log, no Logger | the four LEDGER rows' source column, and a grep over `Sources/GorAVSubtitles/` |

## What these rows do not prove, and the desk will not dress up

- Every gor `file:line` above is quoted from a card written against gor `56181f76`. The desk holds no gor tree, so none of those lines is re-verified here; they are card-stated, not desk-verified, and the three that matter (`AppDelegate.swift:1486`, `GorAVPlayerHost.swift`, `mpv.conf:65/68/69/77`) should be confirmed against the delivery branch before the table is published.
- None of the six cards proves a playback-path reach, because a card whose call-site diff is NOT_RUN on macOS cannot prove one. The two that come closest are 1ns-224 v2 and 1ns-225, and both propose a diff rather than report an existing caller.
- "Not reached" here is about the module's product reach, not about whether the code is correct. Every one of the six rows has a green counted run; that says the code does what the card says, not that the owner's playback runs it.

## What follows for the desk's card flow

Per block 0205 B, each module above gets its gor caller card before any further card on it. So the desk's next cuts on these modules are caller cards that carry the `[gorav]` log line as their second half: `GorAVSubtitles` first, because it is the module every other subtitle row lands in, then the `ASSParser` colour pair (1ns-228, 1ns-229) which has no caller at all. No further product row will be cut on `SubtitleTypography.swift`, `SubtitlePlan.swift`, `PlaybackCore.swift` or `SubtitleCueOutput.swift` until the caller card exists.
