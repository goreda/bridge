import Foundation

/// Fake engine for the P-B1 tests. Records every call, returns scripted values,
/// replays scripted errors, and delivers observer callbacks on `set`.
/// Its served vocabulary is the approved E1 row set delivered at bridge commit
/// 0fe957bed27c486a58b19f5515cce7d662cabae5 (commands loadfile/seek/stop; properties
/// pause, time-pos, duration, track-list, speed, volume, sid, mute, audio, sub);
/// unknown names throw, never silently succeed.
