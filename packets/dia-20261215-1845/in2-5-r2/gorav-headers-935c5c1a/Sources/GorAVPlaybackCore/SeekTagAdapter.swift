// SeekTagAdapter.swift (in2-13, M1b r4; in2-18 r2 adds video feeds and an exact elapsed helper). Pure, Foundation only, plain structs.
// Sits between the shell and SeekLandingStateMachine (r3):
//  - mints ONE tag per seek (the shell's seekCounter semantics: +1 at each
//    seek that begins, never tracker.generation; TAG-SITES.md R1);
//  - snapshots the cumulative pump counters at seek begin and turns later
//    cumulative readings into per-seek deltas (Frame0Poll fields, R3);
//  - turns a late closure event into advance(_, taggedGeneration:) input, or
//    drops it with a reason (stale tag, counter went backwards, no seek).
// No shell types. The adapter does not call the machine; it returns the
// event plus the tag to pass, and the caller feeds the machine.
//
// Mapping assumption (tested against the real machine): the machine bumps its
// own generation by exactly 1 on every beginSeek it is fed, starting at 0.
// The adapter mirrors that count, so Tag.machineGeneration is what
// advance(_:taggedGeneration:) must receive. Feed EVERY beginSeek the adapter
// returns to the machine, in order, or the mirror drifts.
