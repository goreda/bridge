# gorav path map, from the desk's cards

Written 2026-12-11 04:15 for architect block dia-20261211-0205 B, corrected 04:55 against ops's verification of the delivery tree. Ops owns the inbox entry; this is the desk's evidence, and it says plainly which cards prove nothing about a gor call site.

## The governing finding, corrected

**The `[gorav]` log channel exists. No gorav module uses it.** `GorAVCore` carries `GorAVLogLines` and `GorAVLogSink` and prints `[gorav] open/decode/present` to stdout, gor links `GorAVCore`, and gor's own shell prints `[gorav] open file=` at `Playback/Gorav.swift:489` and `[gorav] first-frame ms=` at `:497`. The snapshot the desk worked from (`snapshots/main-bytes/gorav-0c01c0c7/`, 136 files) **does not contain `GorAVCore`**, which is why the desk could see 17 subtitle files with no `print`, no `os_log` and no `Logger`, and no `[gorav]` string anywhere, and concluded there was no channel. That conclusion was wrong in its scope and the correction is ops's, not the desk's.

The true statement, and the one the inbox entry carries: **no module emits its own line, so the product definition's third condition is unmet today, but not because there is no channel.** What is missing is a line from the module's own code path, and a sink decision each module has to make against `GorAVLogLines` rather than inventing a second mechanism.

Capture is established: `gor_direct.log` is a `dup2` of `STDOUT_FILENO` and `STDERR_FILENO` set up at `Controller/Session.swift:143-181`, and the shell runs in-process. One condition follows for every card: a line must sit on the playback path, **never in a static initializer**, because anything printed before `startDirectCapture` is not captured.

## Rows

| module (return) | LEDGER row | gor call site | line of its own | what proves it |
| --- | --- | --- | --- | --- |
| GorAVSubtitles, whole module | all seventeen subtitle rows | **reachable.** The module is a dependency of `GorAVEmbeddedShell`, gor links `GorAVEmbeddedShell`, and the session is built in the gor process | **none of its own**: 17 files, no `print`, no `os_log`, no `Logger`, and no use of `GorAVLogLines` | the four LEDGER rows' source column; a grep over `Sources/GorAVSubtitles/`; ops's verification of the delivery tree |
| in2-174 | LAUNCH-sub-visibility | **reachable through the shell**, but the card itself proves no call site: its scope note puts the wiring into the embedded session's cue output outside its two-file limit and leaves it with the gor/shell lane | none | `returns/in2-174/REPORT.md`, SCOPE NOTE and NOT_RUN lines; the returned `PlaybackCore.swift` has zero logging |
| in2-170 v3 | PROP-sub-start | **reachable through the shell**; the card's NOT_RUN line says "gor call-site wiring (gor-lane, outside the card's two-file limit)" | none | `returns/in2-170/v3/REPORT.md` |
| 1ns-228 | CONF-global-sub-color | **no product caller for this row**: "the module has no product caller for this row yet, NOT_RUN on macOS, no call-site diff" | none | `returns/1ns-228/LEDGER-ROW-1ns-228.tsv`, Call site sentence |
| 1ns-229 | CONF-global-sub-border-color | **no product caller for this row**, same sentence | none | `returns/1ns-229/LEDGER-ROW-1ns-229.tsv` |
| 1ns-224 v2 | CONF-global-sub-font-size | **does not exist yet.** No `sub-font-size` launch argument in gor today; the card proposes an additive one-line diff beside the existing `--sub-scale` line at `Sources/gor/App/AppDelegate.swift:1493` (**corrected from 1486: seven lines moved**, per ops's verification of the delivery tree) | none | `returns/1ns-224/LEDGER-ROW-1ns-224.tsv` and `gor-callsite-224.diff.txt` |
| 1ns-225 | CONF-global-sub-ass-override | **the card is defective against the tree, not merely unverified.** Its app-side diff target `Sources/gor/Engine/GorAVPlayerHost.swift` **does not exist** in the delivery tree and there is no `Sources/gor/Engine/` directory at all; that path appears only under `Tests/PlayerBackend` baselines. Re-cut before it goes back in the queue | none | ops's verification of the delivery tree; `returns/1ns-225/ret225/appdiff/APP-SIDE-DIFF.txt` |
| GorAVMetalPresenter, whole module | the video rows | **reachable** (the shell builds the presenter), and `presentHeartbeatLine(now:)` at `MetalPresenter.swift:1447` builds a line nothing calls | none of its own | `MetalPresenter.swift:1447`; a grep over `Sources/GorAVMetalPresenter/` |

## What these rows do not prove, and the desk will not dress up

- Every gor `file:line` above is either card-stated or ops-verified, and the column says which. The desk holds no gor tree and no `GorAVCore` source, so it verifies neither.
- A card whose call-site diff is NOT_RUN on macOS cannot prove a playback-path reach. The two that come closest are 1ns-224 v2 and 1ns-225, and both propose a diff rather than report an existing caller; 1ns-225's target does not even exist.
- "Reachable" is about the module being loaded in the gor process, not about a row being exercised. Every one of the six rows has a green counted run; that says the code does what the card says, not that the owner's playback runs it.

## What follows for the desk's card flow

Per block 0205 B a module with no reach gets its gor caller card before any further card on it, and per the correction above the subtler rule applies to the rest: **a module may not add a second log mechanism beside `GorAVLogLines`.** So the caller cards are 1ns-252 (`GorAVSubtitles`, cut, with the static-initializer condition added) and 1ns-253 (`GorAVMetalPresenter`, cut, with its sink stated as a decision the return must make rather than a print invented beside the existing channel). New product rows on `SubtitleTypography.swift`, `SubtitlePlan.swift`, `PlaybackCore.swift` and `SubtitleCueOutput.swift` wait for 1ns-252 to return; new video rows wait for 1ns-253. `1ns-225` is marked defective and comes back only as a re-cut against the delivery branch.

## Every "none" in this map, with the command that produced it

Rule 23: a claim of absence carries its command and its output. Run from the repository root; `S=snapshots/main-bytes/gorav-0c01c0c7`.

| claim | command | output |
| --- | --- | --- |
| no `[gorav]` string anywhere in the snapshot | `grep -rl '\[gorav\]' $S/ \| wc -l` | `0` |
| no `print`, `os_log` or `Logger` in the subtitle module | `grep -rlE 'print\(\|os_log\|Logger\(' $S/Sources/GorAVSubtitles/ \| wc -l` | `0` |
| the subtitle module is 17 files | `ls $S/Sources/GorAVSubtitles/*.swift \| wc -l` | `17` |
| the snapshot carries no `GorAVCore` | `ls -d $S/Sources/GorAVCore 2>/dev/null \| wc -l` | `0` |
| the snapshot names neither `GorAVLogSink` nor `GorAVLogLines` | `grep -rn 'GorAVLogSink\|GorAVLogLines' $S/ \| wc -l` | `0` |
| the presenter module does not import `GorAVCore` | `grep -rl 'import GorAVCore' $S/Sources/GorAVMetalPresenter/ \| wc -l` | `4` (it does import it, so the card needs no dependency addition) |
| the subtitle module does not import `GorAVCore` | `grep -rl 'import GorAVCore' $S/Sources/GorAVSubtitles/ \| wc -l` | `0` (so 1ns-252 carries the dependency as part of the card) |
| `presentHeartbeatLine` has one occurrence and no caller | `grep -rn 'presentHeartbeatLine' $S/Sources/ \| wc -l` | `1` (the declaration at `MetalPresenter.swift:1447`) |
| 1ns-228's returned parser emits nothing | `grep -cE 'print\(\|os_log\|Logger\(' returns/1ns-228/1ns-228/ASSParser.swift` | `0` |
| 1ns-229's returned parser emits nothing | `grep -cE 'print\(\|os_log\|Logger\(' returns/1ns-229/1ns-229/ASSParser.swift` | `0` |
| `sub-font-size` appears only in the module's own comments, not as a gor argument | `grep -rn 'sub-font-size' $S/Sources/ \| wc -l` | `4`, all four in `SubtitleTypography.swift` comment lines `:34`, `:35`, `:37`, `:52`; the gor argument claim stays card-stated with ops's line `AppDelegate.swift:1493` |

One claim in this map has **no** desk command behind it and is labelled that way: that `Sources/gor/Engine/GorAVPlayerHost.swift` does not exist in the delivery tree. The desk holds no gor tree, so that statement is ops's verification quoted, not a desk observation, and it is the only such row.
