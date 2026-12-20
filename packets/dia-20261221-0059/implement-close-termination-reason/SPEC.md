# implement-close-termination-reason

Project: gor. Kind: change.

The ask, from the `report-close-cancellation` return (21:53): ship the change the card asked for, with the two things the lab
added. `DecodedFrameLeaseBridge.swift:258-270` drains until in-flight work is zero or the deadline passes, `:267` discards
`CancellationError`, `CloseReport` at `:36-46` holds five stored fields and no reason, and the lab's own correction is that
`:80-89` samples the counters at report assembly rather than atomically with the last loop check.

| what | value |
| --- | --- |
| the entry point | `:258` `close(drainBudgetNanoseconds:) async -> CloseReport` |
| the loop's exits | `:266` zero in-flight, or the deadline |
| the suspension point | `:267` `try? await Task.sleep(nanoseconds: 1_000_000)` |
| stored fields on `CloseReport` | 5, none a reason |
| where the counts are sampled | `:80-89`, at assembly |

## What the change must do

1. The drain has a cancellation exit, and `CloseReport` carries how it ended - drained, deadline or cancelled - in one field.
2. The counts that end up in the report are sampled at the moment the loop decides to leave, not again at assembly, so the
   reason and the counts describe the same instant.
3. The latch keeps one report per bridge and replays it, and the five existing fields keep their meanings.

## What it must not break

The budget default, the pinned-lease naming at `:86`, the latch at `:259`/`:88`, and the `Equatable, Sendable` conformance. A
caller that never cancels sees today's five values.

The scope is desk-read: the file ships whole (285 lines) at `4b651d8d` with its whole-file sha256 in `files/pins.tsv`. Reverse
arms in `files/arms.tsv`: `arm1` adds a reason field, `arm2` adds a cancellation check inside the loop.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
