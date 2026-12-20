// ExportProgressModel.swift
// Weighted progress for one export run.
// Uses: Foundation
// Engine: none

import Foundation

/// The percent and the ETA are one arithmetic seen from two sides, so the number cannot sit still while work
/// continues and the estimate cannot collapse when the last frame is handed over.
///
/// The run has two shares: the frames handed to the encoder, and the tail. The tail is real work the old counter
/// hid - x265 draining its lookahead and B-frame buffer (in the owner's 02:41 run, 75% of the output bytes were
/// written after the last frame), the muxer closing, and the file check decoding the output. Its length is
/// measured at every published terminal and reused as the next run's estimate; an unmeasured tail is a named
/// default bounded by the frames phase, never a silent zero.
public struct ExportProgressModel: Equatable {
    public struct Tail: Equatable {
        public var seconds: Double
        public init(seconds: Double) { self.seconds = seconds.isFinite ? max(0, seconds) : 0 }
    }

    public struct Reading: Equatable {
        /// 0...100. 100 means every share is spent; a running row is displayed below it.
        public var percent: Double
        /// nil while no frame rate has been measured yet, or when the tail has already overrun its estimate
        /// (unknown is shown as unknown, never as 0:00).
        public var etaSeconds: Double?
        public var inTail: Bool
    }

    public var plannedFrames: Int64
    public var tail: Tail

    public init(plannedFrames: Int64, tail: Tail) {
        self.plannedFrames = plannedFrames
        self.tail = tail
    }

    /// `secondsPerFrame` is measured this run (elapsed / frames handed over); `tailElapsed` is the time since the
    /// last frame was handed to the encoder, 0 while frames are still being handed over.
    public func reading(framesHandedOver: Int64, secondsPerFrame: Double, tailElapsed: Double) -> Reading {
        guard plannedFrames > 0 else { return Reading(percent: 0, etaSeconds: nil, inTail: false) }
        let perFrame = secondsPerFrame.isFinite && secondsPerFrame > 0 ? secondsPerFrame : 0
        let tailFrames = perFrame > 0 ? tail.seconds / perFrame : 0
        let total = Double(plannedFrames) + tailFrames
        let handed = Double(min(max(0, framesHandedOver), plannedFrames))
        let inTail = framesHandedOver >= plannedFrames
        var done = handed
        if inTail, perFrame > 0 { done += min(tailFrames, max(0, tailElapsed) / perFrame) }
        let percent = total > 0 ? min(100, max(0, 100 * done / total)) : 0
        var eta: Double?
        if perFrame > 0 {
            // An overrun tail has no honest remaining figure: report unknown rather than a zero that is wrong.
            eta = inTail && tailElapsed > tail.seconds ? nil : max(0, total - done) * perFrame
        }
        return Reading(percent: percent, etaSeconds: eta, inTail: inTail)
    }

    /// The tail estimate used for a run: the measured one when there is one, otherwise `defaultSeconds`, bounded by
    /// the frames phase so a first run neither claims 100% early nor hides a long drain behind a short guess.
    public static func tailEstimate(framesSeconds: Double, defaultSeconds: Double = 5) -> Double {
        let measured = storedTailSeconds()
        let value = measured > 0 ? measured : defaultSeconds
        let cap = framesSeconds > 0 ? max(1, framesSeconds * 0.25) : value
        return min(max(1, value), cap)
    }

    public static let tailSecondsKey = "gor.export.tailSeconds"

    public static func storedTailSeconds() -> Double {
        let v = UserDefaults.standard.double(forKey: tailSecondsKey)
        return v.isFinite && v > 0 ? v : 0
    }

    /// Only a published run teaches the model: a refused or failed run's tail is not what the next one costs.
    public static func storeTailSeconds(_ seconds: Double) {
        guard seconds.isFinite, seconds > 0 else { return }
        UserDefaults.standard.set(seconds, forKey: tailSecondsKey)
    }
}
