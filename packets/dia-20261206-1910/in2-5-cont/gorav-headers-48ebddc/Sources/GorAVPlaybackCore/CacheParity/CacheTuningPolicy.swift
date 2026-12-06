// CacheParity: immutable per-source cache tuning policy (SUPPORT only).
// Row: GORAV-CACHE-PARITY (lane/cache-parity-20261119, base main c1431906).
// Parity baseline is gor's pinned mpv cache surface (docs/LEDGER.tsv @ gor
// 56181f76): launch --cache=yes --cache-secs=8 --cache-pause-initial=no
// (AppDelegate.swift:1266-1268); the runtime knobs cache, cache-on-disk,
// cache-pause and cache-pause-wait are set per source by gor's TorrentManager
// and MenuActions. This module decides nothing at runtime: it holds one
// immutable CacheTuningPolicy per CacheSourceKind, registered once and read
// many times. No I/O, no eviction, no player/ffmpeg/live cache wiring, no
// edit of the lab-merged CacheAccounting; the policy's forwardCapacityBytes
// is the intended feed for CacheAccounting.capacity. Darwin/Linux portable.
//
// Provenance classes, kept explicit:
//  - GOR-PINNED: values read from the pinned LEDGER rows above.
//  - MPV-DEFAULT: values gor does not set at launch, so mpv's default applies
//    (pending gor-source readback of the per-source runtime sites).
//  - PROVISIONAL: module placeholders pending evidence; never a parity claim.
//
// 2026-11-19 flip: the mangled "ln"/128M LEDGER launch row is resolved from
// in-repo bytes. Historical gorav commit f7ebdf56 (170e byte-identical
// transfer of the l8 lane from goreda/instinct 440dbbfa) carries
// archive/gor/Sources/gor/AppDelegate.swift:959-964 as the literal mpv
// launch array: --cache=yes --cache-secs=8 --cache-pause-initial=no
// --demuxer-max-bytes=128M --demuxer-max-back-bytes=32M
// --demuxer-readahead-secs=10. The first three match the LEDGER's gor@56181f76
// pins exactly (line numbers differ across the snapshots: 1266-1268 there,
// 959-961 here; same relative cluster order), so the 128M row at 56181f76:1269
// is --demuxer-max-bytes, and the back-bytes/readahead pins come from the same
// cluster. forwardCapacityBytes, backCapacityBytes and readaheadSecs are now
// GOR-PINNED, not PROVISIONAL.
//
// Concurrency scope: policies are immutable values; the table is the only
// shared state and serializes every access through NSLock, so a policy read
// on any thread (decode, UI, stats) is race-free. Strict Swift 6
// complete-concurrency clean with ONE explicit @unchecked Sendable waiver on
// the table, stated at the type. NSLock predates macOS 13; no macOS-15-only
// symbols (no Synchronization.Mutex) - deployment floor preserved.
import Foundation

/// Typed refusals for table operations. Value validation uses a failable
/// initializer, matching the module's existing validated-value style.
