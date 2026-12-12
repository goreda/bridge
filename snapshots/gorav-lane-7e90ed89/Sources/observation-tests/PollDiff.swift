// Main-thread poll diff: pure decision, Foundation only. Test-host source of the poll gate model.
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
// r2 (in2-16, desk audit of P3): the two open decisions are parameters, NOT
// decided here. Defaults reproduce the r1 behaviour.
//   TorrentStoppedBucket: .sidebar (default, r1) or .none (a torrentStopped
//     flip alone changes nothing; the shipped gate key has no such field,
//     Wireframe.swift:550).
//   LayoutThreshold: .atLeast (default, r1: change >= 0.5 point, packet
//     wording) or .greaterThan (change > 0.5, as SidebarUI.swift:232).
// The 'below tolerance' test of r1 was a no-op comparison (identical time);
// it is renamed 'identical time is nil'.

import Foundation

/// Which bucket a torrentStopped flip fires. goreda decides; default = r1.
public enum TorrentStoppedBucket { case sidebar, none }
/// Layout comparison at the 0.5 point boundary. goreda decides; default = r1.
public enum LayoutThreshold { case atLeast, greaterThan }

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
public func pollDiff(old: PollSnapshot?, new: PollSnapshot,
                     torrentStopped: TorrentStoppedBucket = .sidebar,
                     layout: LayoutThreshold = .atLeast) -> PollChange? {
    guard let old = old else { return [.sidebar, .layout, .volume] }
    var change: PollChange = []
    // Exact SidebarKey rule (`last != now`), plus torrentStopped in the
    // sidebar bucket (derivation in the header comment).
    if old.time != new.time || old.duration != new.duration
        || old.progress != new.progress
        || (torrentStopped == .sidebar && old.torrentStopped != new.torrentStopped) {
        change.insert(.sidebar)
    }
    // Layout threshold is the LayoutThreshold parameter (default: 0.5 or more).
    let dw = abs(old.boundsWidth - new.boundsWidth), dh = abs(old.boundsHeight - new.boundsHeight)
    let moved = layout == .atLeast ? (dw >= 0.5 || dh >= 0.5) : (dw > 0.5 || dh > 0.5)
    if moved {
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
        func check(_ cond: Bool, _ name: String) { print("\(cond ? "PASS" : "FAIL") \(name)"); if !cond { failed.append(name) } }

        let a = base()
        // equal snapshots -> nil
        check(pollDiff(old: a, new: a) == nil, "equal snapshots nil")
        // identical time (a no-op copy) -> nil. Renamed from 'below tolerance':
        // under exact equality there is no sub-tolerance change.
        var b = a; b.time = a.time // explicit no-op
        check(pollDiff(old: a, new: b) == nil, "identical time is nil")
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

        // r2 parameter 1: torrentStopped bucket, both values.
        b = a; b.torrentStopped = true
        check(pollDiff(old: a, new: b, torrentStopped: .sidebar) == [.sidebar], "torrentStopped .sidebar: flip fires sidebar")
        check(pollDiff(old: a, new: b, torrentStopped: .none) == nil, "torrentStopped .none: flip alone is nil")
        check(pollDiff(old: a, new: b) == [.sidebar], "torrentStopped default is .sidebar (r1 behaviour)")
        b = a; b.torrentStopped = true; b.volume = 0.1
        check(pollDiff(old: a, new: b, torrentStopped: .none) == [.volume], "torrentStopped .none: other buckets unaffected (volume)")
        b = a; b.torrentStopped = true; b.time = a.time + 1
        check(pollDiff(old: a, new: b, torrentStopped: .none) == [.sidebar], "torrentStopped .none: time still fires sidebar")
        b = a; b.torrentStopped = true
        check(pollDiff(old: b, new: a, torrentStopped: .sidebar) == [.sidebar], "torrentStopped .sidebar: flip back fires sidebar")
        check(pollDiff(old: nil, new: a, torrentStopped: .none) == [.sidebar, .layout, .volume], "torrentStopped .none: old nil still all three")

        // r2 parameter 2: layout threshold, both values, width and height, exact boundary.
        for (name, p) in [("atLeast", LayoutThreshold.atLeast), ("greaterThan", LayoutThreshold.greaterThan)] {
            b = a; b.boundsWidth = a.boundsWidth + 0.4
            check(pollDiff(old: a, new: b, layout: p) == nil, "layout .\(name): width +0.4 is nil")
            b = a; b.boundsWidth = a.boundsWidth + 0.5001
            check(pollDiff(old: a, new: b, layout: p) == [.layout], "layout .\(name): width +0.5001 fires layout")
            b = a; b.boundsHeight = a.boundsHeight - 0.5001
            check(pollDiff(old: a, new: b, layout: p) == [.layout], "layout .\(name): height -0.5001 fires layout")
        }
        b = a; b.boundsWidth = a.boundsWidth + 0.5
        check(pollDiff(old: a, new: b, layout: .atLeast) == [.layout], "layout .atLeast: width +0.5 exactly fires layout")
        check(pollDiff(old: a, new: b, layout: .greaterThan) == nil, "layout .greaterThan: width +0.5 exactly is nil")
        b = a; b.boundsHeight = a.boundsHeight - 0.5
        check(pollDiff(old: a, new: b, layout: .atLeast) == [.layout], "layout .atLeast: height -0.5 exactly fires layout")
        check(pollDiff(old: a, new: b, layout: .greaterThan) == nil, "layout .greaterThan: height -0.5 exactly is nil")
        check(pollDiff(old: a, new: b) == [.layout], "layout default is .atLeast (r1 behaviour)")
        // both parameters together
        b = a; b.torrentStopped = true; b.boundsWidth = a.boundsWidth + 0.5
        check(pollDiff(old: a, new: b, torrentStopped: .none, layout: .greaterThan) == nil, "both parameters strict: flip plus 0.5 is nil")
        check(pollDiff(old: a, new: b, torrentStopped: .sidebar, layout: .atLeast) == [.sidebar, .layout], "both parameters r1: flip plus 0.5 fires both")
        return failed
    }
}
