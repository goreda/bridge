// CacheAccounting: portable generation-scoped cache byte accounting (SUPPORT only).
// No I/O, no eviction, no player/ffmpeg/live cache wiring. Darwin/Linux portable.
// Archive item identifiers enter only through the explicit boundary below
// (ArchiveItemSource.identifier); this type never re-implements identifier rules.
//
// Concurrency scope: synchronous single-owner. Instances are NOT thread-safe;
// confinement is the caller's responsibility. The only shared state is the
// instance-id counter, owned by LockedCounter below (NSLock-based, Sendable);
// strict Swift 6 complete-concurrency clean, no nonisolated(unsafe).
// Deployment floor preserved: NSLock predates macOS 13; no macOS-15-only
// symbols (no Synchronization.Mutex).
import Foundation

