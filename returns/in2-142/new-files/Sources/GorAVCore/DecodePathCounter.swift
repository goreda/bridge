// DecodePathCounter.swift (in2-55, backlog G-002, M1a counter 1). Pure, Foundation only.
// Counts frames by decode path and says when the one-per-open decode line is due.
//
// Rule: the decode line is returned for the FIRST admitted frame after an open and
// nil for every later frame. The line comes from GorAVLogLines.decodeLine; it says
// zero-copy=yes only if that first frame took the zero-copy path. The caller passes
// `reason` (a token, or nil for the ordinary software path); the counter never looks
// it up and passes it through unchanged (nil prints the formatter default).
// reset() is called on every open: it clears both counters and re-arms the line.
import Foundation

public struct DecodePathCounter {
    public private(set) var zeroCopyFrames = 0
    public private(set) var cpuFrames = 0
    private var lineDone = false

    public init() {}

    /// Call once per admitted frame. Returns the decode line for the first frame
    /// after an open (or after reset()), nil afterwards.
    public mutating func note(zeroCopy: Bool, reason: String?) -> String? {
        if zeroCopy { zeroCopyFrames += 1 } else { cpuFrames += 1 }
        if lineDone { return nil }
        lineDone = true
        return GorAVLogLines.decodeLine(zeroCopy: zeroCopy, reason: reason)
    }

    /// Call on every open: counters back to zero, the next frame prints the line again.
    public mutating func reset() {
        zeroCopyFrames = 0
        cpuFrames = 0
        lineDone = false
    }
}
