// Drop counts: the decoder level is an honest absence, the pump level is carried.
// Row: OBS-F09.
//
// PlaybackCore.swift's PumpStats (:489-500) carries four pump-side counters -
// `dropped` :490, `fencedShows` :492, `outOfOrderDrops` :499, `nonFiniteDrops`
// :500 - and nothing else. There is no decoder-level drop counter anywhere in
// the export (grep: no `decoderDrop`, no `dropCount`), so a caller that asks
// "how many frames did the decoder drop" has no number, and the two nearest
// pump counters are not that number: an out-of-order or non-finite drop is a
// pump-side rejection of a frame that arrived, not a frame the decoder failed
// to produce.
//
// The failure this prevents is a zero. A report that answers a decoder question
// with 0, or with outOfOrderDrops standing in for it, reads as "the decoder
// dropped nothing" - a claim nobody measured. This file types the absence with
// its reason and keeps the pump counters in their own case, so a zero can only
// ever mean a pump counter that was actually zero.
//
// Pure values only: no I/O, and PlaybackCore.swift is not edited.
import Foundation

/// Which level a drop count is asked about.
public enum DropCountScope: String, Equatable, Sendable, CaseIterable {
    case decoder
    case pump
}

/// The pump counters as the product carries them, by their own field names.
public enum PumpDropField: String, Equatable, Sendable, CaseIterable {
    case dropped
    case outOfOrderDrops
    case nonFiniteDrops
    case fencedShows
}

/// Why a decoder-level drop count is not answered with a number.
public enum DecoderDropCountAbsence: Error, Equatable, Sendable, CustomStringConvertible {
    /// No decoder-level drop counter exists at this pin. The pump's own
    /// counters are a different measurement, not a substitute.
    case notCarried

    public var description: String {
        "no decoder-level drop counter is carried: dropped, outOfOrderDrops and nonFiniteDrops are pump-side counters, not decoder drops"
    }
}

/// The four pump counters, validated non-negative so a report cannot carry a
/// count the pump could not have produced.
public struct PumpDropCounters: Equatable, Sendable {
    public let dropped: Int
    public let outOfOrderDrops: Int
    public let nonFiniteDrops: Int
    public let fencedShows: Int

    /// nil when any count is negative.
    public init?(dropped: Int, outOfOrderDrops: Int, nonFiniteDrops: Int, fencedShows: Int) {
        guard dropped >= 0, outOfOrderDrops >= 0, nonFiniteDrops >= 0, fencedShows >= 0 else {
            return nil
        }
        self.dropped = dropped
        self.outOfOrderDrops = outOfOrderDrops
        self.nonFiniteDrops = nonFiniteDrops
        self.fencedShows = fencedShows
    }

    public func value(for field: PumpDropField) -> Int {
        switch field {
        case .dropped: return dropped
        case .outOfOrderDrops: return outOfOrderDrops
        case .nonFiniteDrops: return nonFiniteDrops
        case .fencedShows: return fencedShows
        }
    }
}

/// The answer to a drop-count question: carried counters, or a named absence.
/// There is deliberately no zero-filled decoder case.
public enum DropCountAnswer: Equatable, Sendable {
    case counters(PumpDropCounters)
    case absent(DecoderDropCountAbsence)

    /// The counters, or nil when the answer is an absence.
    public var counters: PumpDropCounters? {
        if case .counters(let counters) = self { return counters }
        return nil
    }

    /// The reason, or nil when counters were carried.
    public var absence: DecoderDropCountAbsence? {
        if case .absent(let absence) = self { return absence }
        return nil
    }
}

/// Answers the question for a scope. The decoder scope is always the typed
/// absence; the pump scope is always the counters it was given.
public func dropCountAnswer(for scope: DropCountScope, pump: PumpDropCounters) -> DropCountAnswer {
    switch scope {
    case .decoder: return .absent(.notCarried)
    case .pump: return .counters(pump)
    }
}
