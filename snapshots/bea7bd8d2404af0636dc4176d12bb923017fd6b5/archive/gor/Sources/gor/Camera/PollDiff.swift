// H-0759 (in2 P3, bridge 2286a4c5), integrated 2026-12-06 beside PollApplyGate (Camera/Wireframe.swift): the poll.frame decision in PPController.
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
