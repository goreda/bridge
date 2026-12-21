# implement-termination-reason-snapshots-its-exit-decision

Project: gor. Kind: change.

Base: gorav ed616158

The ask, from the `close-termination-reason` return (22:09:39) and its HOLD on the exit-decision snapshot. The earlier cut of
this card was measured against a 284-line file that gorav `7b3003c60` still carries; gorav `ed616158` carries a 299-line file,
and `8fdefc2a9` already landed two of the four things the first cut asked for. This card is the remainder, measured on the file
`ed616158` carries: 299 lines, 14553 bytes, sha256 in `files/pins.tsv`.

## Already green at this base, and out of scope

Two of the four properties are in the base and this card does not ask for them again. A patch that rewrites them is out of
scope, and the checks below do not measure them.

| property | where it is green at `ed616158` |
| --- | --- |
| the report says how the drain ended | `:49` `public var drainEndedByCancellation = false`, written at `:93`; with `:44` `undrainedDecoderReleases` the three endings are distinguishable (drained: flag false and count 0; deadline: flag false and count above 0; cancelled: flag true) |
| a cancellation arrives as the reason, not as an error | `:264` the non-throwing signature, `:282` `catch { drainCancelled = true; break }`, `:93` the record |

## What the change must do

1. The counts and the reason leave in one exit decision. At this base the loop reads the in-flight count at `:272` and the
   report is built from a second read at `:93` inside `assembleAndLatchReport` (`:85-96`), under a second lock acquisition, so
   the reason and the counts describe two different instants. The report must store the count the decision read.
2. Overlapping first closes get one report. At this base the latch guard is at `:265` and the latch is at `:94`, two lock
   acquisitions with awaits between them, so two callers that arrive while the first is draining both assemble and the later
   assignment wins. The guard and the latch must sit in one locked decision.

## What it must not break

The budget default, the pinned-lease naming, the `Equatable, Sendable` conformance, the five stored fields and the
`drainEndedByCancellation` field with the meaning it has at `:49`, and the non-throwing signature at `:264`. A caller that never
cancels sees the drained ending and the same values it sees today.

## The package

`files/slices/DecodedFrameLeaseBridge.swift` is the file gorav `ed616158` carries, byte-identical to it (299 lines, 14553
bytes, sha256 in `files/pins.tsv`). `files/candidate/DecodedFrameLeaseBridge.swift` is the desk's reference candidate. It is
not the lab's patch; it exists so the two checks are known passable and so the two negative arms are derived from a file that
passes. `files/fixture/arm1` removes the guard from the locked decision, so two overlapping first closes each latch their own
report; `files/fixture/arm2` decides the reason in the locked decision and samples the counts later under a second lock.
`files/arms.tsv` names the check each arm breaks, and `run.sh` requires each arm to break that one and nothing else.

## What the lab owes

A patch applicable to `ed616158` - a patch that lands where these line numbers have moved rebases them and says so - a
candidate of its own, the two negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the candidate passes the two checks, the carried baseline fails two of two, and each arm shows its own diagnosis and nothing else; the lab's patch lands on `ed616158` with its LEDGER row.
