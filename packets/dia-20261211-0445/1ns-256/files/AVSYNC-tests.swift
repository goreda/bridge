// 1ns-256 (PROP-avsync) tests. Fragment: append to the GorAVPlaybackCore test
// target. Counting runner assumed. 7 top-level check statements, no loop, so the
// run must print ALL_CHECKS_PASS n=7.

// S1 a zero offset against the clock master is a reading, not a refusal
check(avSyncReading(seconds: 0, master: .clock) == .success(AVSyncReading(seconds: 0, master: .clock)), "S1 zero offset is a reading")

// S2 a positive offset means audio is ahead
check(avSyncReading(seconds: 0.04, master: .clock).map(\.isAudioAhead) == .success(true), "S2 positive offset is audio ahead")

// S3 a negative offset means video is ahead
check(avSyncReading(seconds: -0.04, master: .clock).map(\.isAudioAhead) == .success(false), "S3 negative offset is video ahead")

// S4 a NaN offset is refused as non-finite, not compared and dropped
check(avSyncReading(seconds: .nan, master: .clock) == .failure(.nonFiniteSeconds(value: .nan)), "S4 NaN refused as non-finite")

// S5 an infinite offset is refused as non-finite
check(avSyncReading(seconds: .infinity, master: .clock) == .failure(.nonFiniteSeconds(value: .infinity)), "S5 infinite refused as non-finite")

// S6 the audio master the core does not implement is refused, never relabelled to clock
check(avSyncReading(seconds: 0.01, master: .audioNotImplemented) == .failure(.audioMasterNotImplemented), "S6 audio master refused, not relabelled")

// S7 the reading carries the master it was measured against
check(avSyncReading(seconds: 0.02, master: .clock).map(\.master) == .success(SyncMaster.clock), "S7 reading carries its master")
