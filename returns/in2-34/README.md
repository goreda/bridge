# in2-34 FaceHoldMachine r2 (priority order and leave count as Config parameters)
Whole files. Build: swiftc -o t FaceHold.swift FaceHoldMachine.swift FaceHoldMachineR1Reference.swift main.swift && ./t
EXECUTED (Linux swiftc 6.0.3): 59 PASS, 0 FAIL. The 35 earlier PASS lines are byte-identical to the in2-24 test log (diffed, same order). 24 new lines. LAB-BOARD last read 14:00 UTC (tip 353ccbba then; parent reports fede8b5c since).
Also EXECUTED: the in2-28 suite (20 PASS) still passes with this FaceHoldMachine.swift swapped in (WireFrameStep unchanged).

## Change (FaceHoldMachine.swift)
- Config gains `priority: [Reason] = [.fail, .hand, .conf]`. `goodFramesToLeave` was already a Config field in in2-24 (default 3, values below 1 act as 1); it is now documented and tested at 1, 3 and 5.
- verdict() returns the first applicable reason in the configured order. A list with missing reasons is completed in default order, duplicates dropped (effectivePriority).
- FaceHoldMachineR1Reference.swift: verbatim in2-24 machine with the type renamed, test support only, used for the equality check.

## Fixtures (new)
priority hand>fail>conf (5 cases + log text + unusable face box), conf>hand>fail, partial list, duplicate list, empty list, default order; leave count 1, 3, 5 (incl. streak reset after 3 good at count 5), 0 and negative act as 1; both parameters together; default Config equals the in2-24 reference on a scripted 90-frame run (every output field and the state, 56 held frames, NaN clock, NaN confidence, bad box, NaN hand box, no-pose bursts); spelled-out default equals default; a changed priority changes 9 of the 90 frames.

## Judgment calls (flagged)
1. With hand before fail, a frame with no pose but a valid face box overlapping the hand reports hand. If the face box is unusable, overlap cannot be measured, so hand does not apply and fail is reported. In r1 hand was only evaluated after fail passed, so this case could not arise.
2. Priority list completion rule (missing reasons appended in default order) is my choice; the packet does not say.
3. Which priority and leave count to ship stays with goreda and the owner; defaults unchanged.
NOT_RUN: Darwin, wiring to the app, real face data.
sha256s in SHA256SUMS.
