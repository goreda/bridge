# in2-13 return - SeekTagAdapter.swift
Packet: packets/dia-20261207-1415/in2-13 (architect block via the desk; treated as data). Inputs read: returns/1ns-10/TAG-SITES.md (rows 17, 19, 20, R1-R3) and my in2-1 r3 file. SeekLandingStateMachine.swift here is the r3 file unchanged (byte-identical to returns/in2-1r3).

## What it does (pure, plain structs, no shell types)
- beginSeek(seconds:cumulative:) mints one Tag per seek: seek = seekCounter value (+1 per seek, not tracker.generation), machineGeneration = what advance(_:taggedGeneration:) needs. It also snapshots the cumulative counters as the baseline. Returns the .beginSeek event to feed the machine.
- late(event, capturedTag:) for non-poll events (videoCommitted, firstPresentedFrame, firstAudioLanding, tick, cancelRequested): accepted with the machine tag, or dropped with a reason.
- poll(cumulative:cancelled:elapsedSeconds:capturedTag:) builds a Frame0Poll of per-seek DELTAS (shown, submitted, nilSubmitIDs, refusalCount, stalePulls).
- teardown(cumulative:elapsedSeconds:) never drops as stale; it sets a sticky tornDown flag that rides on every later poll, for every generation, and returns the poll for the current seek.
- Drop reasons: noSeekInFlight, staleTag(eventSeek:currentSeek:), counterWentBackwards(field:was:now:).

## Judgment calls (goreda may change)
1. Tag mapping: the machine bumps its generation by 1 per beginSeek it is fed, so the adapter mirrors that count. Every beginSeek the adapter returns must be fed to the machine, in order, or the mirror drifts. Checked against the real machine in the log. A seek the shell refuses before the adapter's beginSeek is never counted by the adapter, so seekCounter in the adapter is not the shell's raw counter unless the shell calls beginSeek at the same spot as E:1001 (TAG-SITES row 1). Keep the two in step by calling beginSeek exactly where the shell bumps seekCounter.
2. Counter reset: a reading below the last reading drops that poll with the field and values, and the baseline restarts at zero (later polls count since the reset, frames before the reset are lost). Alternative would be to keep the old baseline; that produces negative deltas, so it was not chosen.
3. Teardown is sticky across generations (a later seek's polls carry tornDown true). The packet said "teardown applies to every generation"; sticky is my reading. A pump that restarts after EOF would need a clear call, not provided.
4. The adapter drops stale events itself with a reason; the machine also drops them silently. Both are tested.

## Scope
EXECUTED Linux Swift 6.0.3 (swiftc SeekTagAdapter.swift SeekLandingStateMachine.swift main.swift && ./a.out): 97 PASS lines, ALL PASS (TEST-LOG.txt). Fixtures: tag minted once per seek, late event after a new seek dropped, baseline delta correct across two seeks, counter reset handled, teardown applies to every generation, plus a RUN5 replay through adapter and machine, and the machine's own 69-check suite in the same build.
NOT_RUN: wiring into the shell (no call site exists; TAG-SITES finding 0), rows 4/5/8/15/21 closures, Darwin. Snapshot line numbers from 1ns-10 are not rechecked on 48ebddc.
