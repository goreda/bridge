# report-close-cancellation

Project: gor. Kind: change.

The ask, from the `lease-close-ignores-cancellation` return (18:34): make `close()` able to end early and say so.
`DecodedFrameLeaseBridge.swift:258` declares `close(drainBudgetNanoseconds:) async -> CloseReport`; the drain at `:264-268`
leaves only when the in-flight count is zero or the deadline passes, and its single suspension point at `:267` is
`try? await Task.sleep(nanoseconds: 1_000_000)`, which discards `CancellationError`. `CloseReport` at `:36-46` holds five
stored fields and none of them names a cancellation or a termination reason.

| what | value |
| --- | --- |
| the entry point | `:258` `public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {` |
| the loop's exits | `:266` zero in-flight, or the deadline |
| the only suspension point | `:267` `try? await Task.sleep(nanoseconds: 1_000_000)` |
| stored fields on `CloseReport` | 5 (`:37-:44`), no cancellation field |
| the latched report | `:88` `latchedReport = report` |

## What the change must do

1. The drain checks cancellation and leaves the loop when the task is cancelled, instead of sleeping on until the deadline.
2. `CloseReport` gains one field that says how the drain ended - drained, deadline, cancelled - set at `:80-89` where the
   report is assembled, and preserved by the latch so a second call answers the same way.
3. The report stays `Equatable, Sendable`, and the existing five fields keep their meanings: `undrainedDecoderReleases` is
   still the count at the moment the drain ended, whatever the reason.

## What it must not break

The latch at `:259`/`:88` (one report per bridge, replayed), the budget default of 2 s, and the pinned-lease naming at `:86`.
A caller that never cancels must see exactly today's behaviour and the same five values.

The scope is desk-read: the file ships whole (284 lines) at `4b651d8d` with its whole-file sha256 in `files/pins.tsv`. The
desk check proves the gap at the pin; the build and the tests are the lab's. Reverse arms in `files/arms.tsv`: `arm1` adds a
cancellation field, `arm2` checks cancellation inside the loop.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
