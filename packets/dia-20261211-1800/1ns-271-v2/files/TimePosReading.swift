import Foundation

// 1ns-271 v2 (PROP-time-pos): the playhead position as a surface reading.
//
// A position read belongs to a generation. A committed seek bumps
// PlayheadTracker.generation and clears the anchor, so a read taken for another
// generation describes a playhead that no longer exists; it is refused, and the
// refusal does not touch the tracker.
//
// An absent position is `.none`, never `.double(0)`: zero is the first frame's
// real position, and publishing it before the first frame would report a
// playhead the product does not have.

public struct TimePosReading: Equatable, Sendable {
    public let generation: Int
    public let value: ObservationValue

    public init(generation: Int, value: ObservationValue) {
        self.generation = generation
        self.value = value
    }
}

public enum TimePosRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case staleGeneration(reported: Int, current: Int)

    public var description: String {
        switch self {
        case .staleGeneration(let reported, let current):
            return "time-pos: stale generation (reported \(reported), current \(current))"
        }
    }
}

public func readTimePos(tracker: inout PlayheadTracker,
                        clockNow: Double,
                        durationSeconds: Double?,
                        expectedGeneration: Int) -> Result<TimePosReading, TimePosRefusal> {
    guard tracker.generation == expectedGeneration else {
        return .failure(.staleGeneration(reported: expectedGeneration, current: tracker.generation))
    }
    let generation = tracker.generation
    guard let seconds = tracker.read(clockNow: clockNow, durationSeconds: durationSeconds) else {
        return .success(TimePosReading(generation: generation, value: .none))
    }
    return .success(TimePosReading(generation: generation, value: .double(seconds)))
}
