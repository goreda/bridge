// SeekLegDriver.swift - RUN5 seek contract (docs/dossiers/run5-seek-contract.md)
// section 1 wiring: the ONE driver between the shell's seek path and
// SeekLandingStateMachine + SeekTagAdapter.
//
// Rule S1: no code outside the seek entry's forward may start a seek leg.
// One begin per user seek, through SeekTagAdapter.beginSeek (here:
// seekBegan). Relative seeks are resolved to an absolute target by the
// caller before seekBegan.
//
// The machine DECIDES (section 3 gate classification, L1-L3 landing
// deadline, T1-T4 tags); the performer it is given performs the returned
// effects in order (O1-O4). The driver holds no policy of its own: every
// decision is the machine's, every tag is the adapter's.
//
// Closure captures: the shell captures the Tag that seekBegan returns and
// hands it back with late events and polls, exactly like the canonical
// caller (gor Tests/SeekLanding/main.swift). A stale capture is dropped by
// the adapter with its reason and never reaches the machine.
//
// Counters (T3): pump counters are cumulative in the shell; the driver
// takes cumulative readings and the adapter turns them into per-seek
// deltas. gatePoll's tornDown comes from the real pump teardown signal
// (pumpTeardown), never guessed: the RUN5 classification rests on it.
//
// Product gate comparison (contract section 7, F1 ruling 2026-12-08):
// .greaterThan is the machine TYPE DEFAULT and the driver default. .atLeast
// survives only as an explicit construction, kept for the RUN4 fixture.

