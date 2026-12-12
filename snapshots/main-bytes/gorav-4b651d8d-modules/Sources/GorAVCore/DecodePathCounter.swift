// DecodePathCounter.swift. Pure, Foundation only. Counts admitted decode
// paths and emits the decode log line exactly once per open: the FIRST
// admitted frame after open (or after reset()).
import Foundation

public struct DecodePathCounter: Equatable, Sendable {
    public private(set) var zeroCopyFrames = 0
    public private(set) var cpuFrames = 0
    private var lineEmitted = false

    public init() {}

    /// Notes one admitted frame's decode path. Returns the decode log
    /// line only for the first admitted frame after open/reset, nil
    /// afterwards. `reason` passes through to the line; nil prints the
    /// placeholder (the ordinary software path, not a fallback).
    @discardableResult
    public mutating func note(zeroCopy: Bool, reason: String? = nil) -> String? {
        if zeroCopy { zeroCopyFrames += 1 } else { cpuFrames += 1 }
        guard !lineEmitted else { return nil }
        lineEmitted = true
        return GorAVLogLines.decodeLine(zeroCopy: zeroCopy, reason: reason)
    }

    /// Rearm at each open: the next admitted frame emits the line again
    /// and the counters start over.
    public mutating func reset() {
        zeroCopyFrames = 0
        cpuFrames = 0
        lineEmitted = false
    }
}
