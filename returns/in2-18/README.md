# in2-18 return - SeekTagAdapter.swift r2
Packet: packets/dia-20261207-1415/in2-18 (architect block via the desk; treated as data). Inputs: my in2-13 adapter whole, returns/1ns-13/M1B-WIRING.md (lines 112, 233-238, 262). SeekLandingStateMachine.swift is unchanged (same bytes as in2-13 and in2-1 r3).

## Added (pure)
1. videoFeed(_ outcome: VideoOutcome, capturedTag:) with VideoOutcome = committedAndReset | noChange | other. committedAndReset -> tagged .videoCommitted; noChange -> tagged .videoRefused; other -> no event, dropped with the new reason outcomeHasNoMachineEvent(.other). Tag problems win: a stale or pre-seek closure reports staleTag / noSeekInFlight even for .other. New Drop case: outcomeHasNoMachineEvent.
2. elapsedSeconds(seconds:attoseconds:) and elapsedSeconds(_ Duration): Double(seconds) + Double(attoseconds) * 1e-18. 10 s + 1 ns gives 10.000000001, 10 s + 0 gives exactly 10.0.
3. Fixtures for both, including 10.0 exactly and 10.000000001, end to end through the machine (parked seek, videoCommitted -> rearmedLanding, tick at 10.0 waits, tick at 10.000000001 fails landingTimeout).

## Findings and limits
- The whole-seconds form used in the wiring note (components.seconds only) reads 10 s + 1 ns as 10.0, so the strict deadline would never fire in that gap. Tested as the gap this closes.
- Limit, stated and tested: a Double at 10 s cannot separate 10 s + 1 attosecond from 10.0 (resolution about 2 femtoseconds). No shipping clock is that fine. If goreda wants it exact anyway, an integer compare on (seconds, attoseconds) would be needed in the machine, which takes a Double today. Not done (machine untouched).
- The frame0 gate poll still fails at >= (r3 open item), unchanged.
- The parked-seek fixture confirms the wiring caveat: without the videoCommitted feed the machine stays in .seeking; with it, rearmedLanding is reached.

EXECUTED Linux Swift 6.0.3 (swiftc SeekTagAdapter.swift SeekLandingStateMachine.swift main.swift && ./a.out): 123 PASS lines, ALL PASS (TEST-LOG.txt). The earlier 97 checks (28 adapter, 69 machine) still pass; 26 are new.
NOT_RUN: shell wiring, Darwin, ContinuousClock on a real clock (Duration values built in the tests).
