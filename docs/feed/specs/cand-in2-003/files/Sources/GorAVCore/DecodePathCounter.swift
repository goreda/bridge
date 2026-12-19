// DecodePathCounter.swift. Pure, Foundation only. Counts admitted decode
// paths and emits the decode log line exactly once per open: the FIRST
// admitted frame after open (or after reset()).
import Foundation

public struct DecodePathCounter: Equatable, Sendable {
    public private(set) var zeroCopyFrames = 0
    public private(set) var cpuFrames = 0
    private var lineEmitted = false

    /// The decode path this counter last saw, nil before the first admitted frame.
    /// The line below is emitted once per open, so a session that starts zero-copy and
    /// falls back to the CPU path mid-run logs `zero-copy=yes` for the rest of its life:
    /// the counters know, the log does not. These two make the change nameable.
    public enum Path: String, Equatable, Sendable { case zeroCopy, cpu }
    public private(set) var currentPath: Path?
    public private(set) var pathChanges = 0

    public init() {}

    /// Notes one admitted frame's decode path. Returns the decode log
    /// line only for the first admitted frame after open/reset, nil
    /// afterwards. `reason` passes through to the line; nil prints the
    /// placeholder (the ordinary software path, not a fallback).
    @discardableResult
    public mutating func note(zeroCopy: Bool, reason: String? = nil) -> String? {
        if zeroCopy { zeroCopyFrames += 1 } else { cpuFrames += 1 }
        let path: Path = zeroCopy ? .zeroCopy : .cpu
        if let previous = currentPath, previous != path { pathChanges += 1 }
        currentPath = path
        guard !lineEmitted else { return nil }
        lineEmitted = true
        return GorAVLogLines.decodeLine(zeroCopy: zeroCopy, reason: reason)
    }

    /// A line naming the path change, or nil when the path has not changed since open.
    /// Separate from `note` on purpose: the once-per-open decode line is parsed by the
    /// gate and its shape does not move. A caller that wants the change in the log prints
    /// this when it is non-nil, and the line says how many changes it is summarising.
    public func pathChangeLine() -> String? {
        guard pathChanges > 0, let path = currentPath else { return nil }
        let token = path == .zeroCopy ? "zero-copy" : "cpu"
        return "[gorav] decode vt path-change to=\(token) changes=\(pathChanges)"
    }

    /// Rearm at each open: the next admitted frame emits the line again
    /// and the counters start over.
    public mutating func reset() {
        zeroCopyFrames = 0
        cpuFrames = 0
        lineEmitted = false
        currentPath = nil
        pathChanges = 0
    }
}
