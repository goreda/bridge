# implement-termination-reason-snapshots-its-exit-decision

Project: gor. Kind: change.

Base: gorav unreproducible (the desk cannot read the gorav tree; the carried slice is DecodedFrameLeaseBridge.swift as it stands at 4b651d8d, and the corrected service pin the patch lands on is cd70aa3875c6714f228bb815c41da874aa6a8b8a)

The ask, from the `close-termination-reason` return (22:09:39): that return accepted the pinned baseline gap and held the
implementation and the exit-decision snapshot. This card is the snapshot. In the carried file, `close()` reads the in-flight
count inside the loop at `:265`, under the lock the helpers take at `:70-72`, and then builds the report from a second sample
at assembly, `:80-89`, so the outcome and the counts describe two different instants. `CloseReport` at `:36-46` carries five
stored fields and no field that says how the drain ended. The latch at `:259` is a check-then-act across an await, so two
overlapping first closes both assemble and the later assignment wins. And `:267` drops the cancellation with `try?`.

| what | value |
| --- | --- |
| the entry point | `:258` `close(drainBudgetNanoseconds:) async -> CloseReport` |
| the loop's exits | `:266` zero in-flight, or the deadline |
| the suspension point | `:267` `try? await Task.sleep(nanoseconds: 1_000_000)` |
| the latch | `:259` guard, `:88` assignment |
| where the counts are sampled | `:83-87`, at assembly |
| stored fields on `CloseReport` | 5, none a reason |

## What the change must do

1. The reason and the counts are captured in the same exit decision: the in-flight count the report stores is the one that
   decision read, under the lock that decides to leave, and the report is not re-sampled after the decision.
2. Overlapping first closes get one report: the latch guard and the latch assignment sit inside one locked decision, so a
   second caller that arrives while the first is still draining receives the latched report instead of assembling its own.
3. A cancellation arrives as the reason rather than as an error: `close` keeps its non-throwing signature, a cancelled drain
   is recorded as one of the exit values, and a caller that never cancels sees the drained value.

## What it must not break

The budget default, the pinned-lease naming at `:86`, the `Equatable, Sendable` conformance of the report, and the five
stored fields with the meanings they have today. A drain that reaches zero in-flight before the deadline reports the drained
exit.

## The package

`files/slices/DecodedFrameLeaseBridge.swift` is the carried baseline: 284 lines, 13459 bytes, with its sha256 in
`files/pins.tsv`. `files/candidate/DecodedFrameLeaseBridge.swift` is the desk's reference candidate. It is not the lab's
patch; it exists so the four checks are known to be passable and so the two negative arms are derived from a file that
passes. `files/fixture/arm1` removes the guard from the locked decision, so two overlapping first closes each latch their
own report; `files/fixture/arm2` decides the reason in the locked decision and samples the counts later under a second lock.
`files/arms.tsv` names the check each arm breaks, and `run.sh` requires each arm to break that one and nothing else.

## What the lab owes

A patch applicable to the corrected service pin `cd70aa3875c6714f228bb815c41da874aa6a8b8a` - the anchors above are the
carried slice's line numbers, and a patch that lands where those lines have moved rebases them and says so - a candidate of
its own, the two negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the candidate passes the four checks, the carried baseline fails four of four, and each arm shows its own diagnosis; the lab's patch lands on the corrected pin with its LEDGER row.
