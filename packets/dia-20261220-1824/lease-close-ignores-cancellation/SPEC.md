# lease-close-ignores-cancellation

Project: gor. Kind: measure.

One claim: `close()` has no cancellation path. `DecodedFrameLeaseBridge.swift:258` declares it `async` and non-throwing, the
drain at `:264-268` breaks only on an empty in-flight count or on the deadline, and its single suspension point at `:267` is
`try? await Task.sleep(nanoseconds: 1_000_000)`, which discards `CancellationError`. A cancelled caller therefore keeps
draining until the 2 s budget expires, and `CloseReport` (`:36-46`) has no field that says the close was abandoned.

| what | value |
| --- | --- |
| the entry point | `:258` `public func close(drainBudgetNanoseconds: UInt64 = 2_000_000_000) async -> CloseReport {` |
| the loop's exit | `:266` `if inFlight == 0 \|\| DispatchTime.now().uptimeNanoseconds >= deadline { break }` |
| the only suspension point | `:267` `try? await Task.sleep(nanoseconds: 1_000_000)` |
| cancellation checks in `:263-269` | 0 |
| a cancelled field on the report | 0 (`:36-46`) |

The question: when the task calling `close()` is cancelled, should the drain stop, and does the report it returns say which
happened?

## What this card does not say

It does not say the drain is wrong to be bounded, and it does not ask for a throwing signature. It does not measure how long
a real drain takes or whether any caller cancels today. It reports that the only suspension point swallows cancellation,
that no line in the loop tests for it, and that the report carries no field for it.

The scope is desk-read: the file ships whole (284 lines) at `4b651d8d`, with the whole-file sha256 in `files/pins.tsv`.
Reverse arms in `files/arms.tsv`: `arm1` lets the sleep throw, `arm2` checks cancellation inside the loop.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
