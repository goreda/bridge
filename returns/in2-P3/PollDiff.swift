// returns/in2-P3 - P3 main-thread poll diff (docs/STATE.md next item 2).
// Pure diff decision, Foundation only, no new imports.
//
// Rules (grounded in the attached sources):
// - sidebar: the exact tolerance rule of PollApplyGate.sidebarNeeded
//   (Wireframe.swift @ d4e9b611, lines 549-552) is exact Double equality on
//   the SidebarKey fields time/duration/progress: `last != now`. Kept
//   exactly: ANY nonzero change fires, including NaN vs NaN (Double `!=`
//   treats NaN as unequal, so a NaN time re-fires every poll - same as the
//   shipped gate). A torrentStopped flip joins this bucket: the packet
//   states layout changes ONLY when bounds change by 0.5 point or more, and
//   volume is its own bucket, so sidebar is the only remaining bucket.
// - layout: bounds width or height changed by 0.5 point or more (packet
//   wording; note the existing SidebarUI.swift self-sync site at line 232
//   uses strictly-greater than 0.5 for frame-width sync - flagged in the
//   return note, the packet's "0.5 or more" governs here).
// - volume: exact Float equality.
// - old == nil: all three (first poll applies everything).

import Foundation

public struct PollSnapshot: Equatable {
    public var time: Double
    public var duration: Double
    public var progress: Double
    public var volume: Float
    public var torrentStopped: Bool
    public var boundsWidth: Double
    public var boundsHeight: Double
    public init(time: Double, duration: Double, progress: Double, volume: Float,
                torrentStopped: Bool, boundsWidth: Double, boundsHeight: Double) {
        self.time = time; self.duration = duration; self.progress = progress
        self.volume = volume; self.torrentStopped = torrentStopped
        self.boundsWidth = boundsWidth; self.boundsHeight = boundsHeight
    }
}

public struct PollChange: OptionSet, Equatable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let sidebar = PollChange(rawValue: 1 << 0)
    public static let layout  = PollChange(rawValue: 1 << 1)
    public static let volume  = PollChange(rawValue: 1 << 2)
}

/// nil when equal (nothing to redraw).
public func pollDiff(old: PollSnapshot?, new: PollSnapshot) -> PollChange? {
    guard let old = old else { return [.sidebar, .layout, .volume] }
    var change: PollChange = []
    // Exact SidebarKey rule (`last != now`), plus torrentStopped in the
    // sidebar bucket (derivation in the header comment).
    if old.time != new.time || old.duration != new.duration
        || old.progress != new.progress || old.torrentStopped != new.torrentStopped {
        change.insert(.sidebar)
    }
    // Layout changes only at 0.5 point or more (packet rule).
    if abs(old.boundsWidth - new.boundsWidth) >= 0.5
        || abs(old.boundsHeight - new.boundsHeight) >= 0.5 {
        change.insert(.layout)
    }
    if old.volume != new.volume { change.insert(.volume) }
    return change.isEmpty ? nil : change
}

// MARK: - Tests (ride inside the module; run() returns failed check names)

public enum PollDiffTests {
    private static func base() -> PollSnapshot {
        PollSnapshot(time: 12.5, duration: 3600, progress: 0.4, volume: 0.8,
                     torrentStopped: false, boundsWidth: 1280, boundsHeight: 720)
    }
    public static func run() -> [String] {
        var failed: [String] = []
        func check(_ cond: Bool, _ name: String) { if !cond { failed.append(name) } }

        let a = base()
        // equal snapshots -> nil
        check(pollDiff(old: a, new: a) == nil, "equal snapshots nil")
        // time change below the tolerance (delta 0 is the only sub-tolerance
        // change under exact equality): identical time elsewhere -> nil
        var b = a; b.time = a.time // explicit no-op
        check(pollDiff(old: a, new: b) == nil, "time below tolerance nil")
        // time change above the tolerance: any nonzero delta fires sidebar only
        b = a; b.time = a.time + 1e-9
        check(pollDiff(old: a, new: b) == [.sidebar], "time above tolerance sidebar")
        // duration / progress fire the same bucket
        b = a; b.duration = a.duration + 1e-9
        check(pollDiff(old: a, new: b) == [.sidebar], "duration change sidebar")
        b = a; b.progress = a.progress + 1e-9
        check(pollDiff(old: a, new: b) == [.sidebar], "progress change sidebar")
        // volume only
        b = a; b.volume = 0.7
        check(pollDiff(old: a, new: b) == [.volume], "volume only")
        // bounds only: below threshold nil, at threshold layout, above layout
        b = a; b.boundsWidth = a.boundsWidth + 0.4
        check(pollDiff(old: a, new: b) == nil, "bounds below 0.5 nil")
        b = a; b.boundsWidth = a.boundsWidth + 0.5
        check(pollDiff(old: a, new: b) == [.layout], "bounds at 0.5 layout")
        b = a; b.boundsHeight = a.boundsHeight - 0.75
        check(pollDiff(old: a, new: b) == [.layout], "bounds above 0.5 layout")
        // torrentStopped flip -> sidebar bucket, nothing else
        b = a; b.torrentStopped = true
        check(pollDiff(old: a, new: b) == [.sidebar], "torrentStopped flip sidebar")
        // old nil -> all three
        check(pollDiff(old: nil, new: a) == [.sidebar, .layout, .volume], "old nil all three")
        // NaN time: exact-equality rule means NaN != NaN fires (documented,
        // same as the shipped PollApplyGate); NaN vs NaN -> sidebar only
        b = a; b.time = .nan
        var c = a; c.time = .nan
        check(pollDiff(old: b, new: c) == [.sidebar], "NaN vs NaN sidebar (exact rule)")
        c = a
        check(pollDiff(old: b, new: c) == [.sidebar], "NaN vs number sidebar")
        // combined change unions buckets
        b = a; b.volume = 0.1; b.boundsWidth = a.boundsWidth + 10; b.time = a.time + 1
        check(pollDiff(old: a, new: b) == [.sidebar, .layout, .volume], "combined union")
        return failed
    }
}
