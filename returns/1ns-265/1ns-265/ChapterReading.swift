import Foundation

/// 1ns-265 PROP-chapter: the current chapter as a typed reading over the
/// module's own table. The module owns the chapter vocabulary already -
/// ChapterNavigationEntry (ChapterNavigation.swift:4), ChapterNavigationRefusal
/// (:12), and target(entries:position:direction:) (:16), which answers only
/// where a move goes. Nothing reports which chapter a position is in. This
/// file adds that reading only: pure function and values, no player coupling,
/// no observation registration, no shell code. The reading carries the
/// module's own entry; no second chapter type, no second navigation path, and
/// target keeps its behaviour and its cases. The one genuinely new failure -
/// inside the inventory's file but outside the range the table covers - lives
/// in ChapterNavigationRefusal as .positionOutsideTable(position:), so a
/// caller handles one error type across the whole chapter surface.

/// The accepted reading. A file with no chapter table is `.unavailable`: a
/// fact, not a failure, and not chapter 0.
public enum ChapterReading: Equatable, Sendable {
    /// The file carries no chapter table.
    case unavailable
    /// The chapter the position is in, carried as the module's own entry.
    case current(ChapterNavigationEntry)
}

/// Reads which chapter a position is in. An empty table is
/// `.success(.unavailable)`. A nil, non-finite or negative position is
/// `.unknownPosition`, exactly the rule target already applies. The table is
/// validated with the same inventory rules target uses - non-negative
/// indices, no duplicates, finite starts and ends, endSeconds >=
/// startSeconds, strictly increasing starts, and a millisecond conversion
/// that Int64(exactly:) accepts - and a table that fails any of them is
/// `.invalidInventory`. A position before the first entry's start or past
/// the last entry's end is `.positionOutsideTable(position:)` carrying the
/// position as passed: refused, never clamped to chapter 0 or to the last
/// chapter, because a clamped index reports a chapter the position is not
/// in. Otherwise the last entry whose startSeconds <= position is the
/// current chapter, with a boundary position belonging to the chapter that
/// starts there.
public func currentChapter(entries: [ChapterNavigationEntry], position: Double?) -> Result<ChapterReading, ChapterNavigationRefusal> {
    guard !entries.isEmpty else {
        return .success(.unavailable)
    }
    guard let position, position.isFinite, position >= 0 else {
        return .failure(.unknownPosition)
    }
    var seen = Set<Int>(); var prior = -Double.infinity
    for entry in entries {
        guard entry.index >= 0, seen.insert(entry.index).inserted,
              entry.startSeconds.isFinite, entry.endSeconds.isFinite,
              entry.startSeconds >= 0, entry.endSeconds >= entry.startSeconds,
              entry.startSeconds > prior,
              Int64(exactly: (entry.startSeconds * 1000).rounded(.towardZero)) != nil else {
            return .failure(.invalidInventory)
        }
        prior = entry.startSeconds
    }
    guard let first = entries.first, let last = entries.last,
          position >= first.startSeconds, position <= last.endSeconds else {
        return .failure(.positionOutsideTable(position: position))
    }
    let current = entries.lastIndex { $0.startSeconds <= position } ?? 0
    return .success(.current(entries[current]))
}
