import Foundation

// 1ns-272 v2 (PROP-pause): the pump's three pause facts as one surface reading.
//
// Absent is `.unavailable`, not `.playing`. Before a pump run exists nothing
// knows whether playback is paused, and a `false` there would claim the product
// knows it is playing.
//
// The facts must agree with each other. `isPaused` with a zero pause count is a
// contradiction no pump produces, so it is refused rather than reported, and the
// reading never repairs a fact it was given.

public struct PauseFacts: Equatable, Sendable {
    public let isPaused: Bool
    public let pauseCount: Int
    public let pausedWallSeconds: Double

    public init(isPaused: Bool, pauseCount: Int, pausedWallSeconds: Double) {
        self.isPaused = isPaused
        self.pauseCount = pauseCount
        self.pausedWallSeconds = pausedWallSeconds
    }
}

public enum PauseReading: Equatable, Sendable {
    case unavailable
    case paused(PauseFacts)
    case playing(PauseFacts)
}

public enum PauseRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case negativeCount(reported: Int)
    case countContradictsState
    case nonFiniteWall(reported: Double)
    case negativeWall(reported: Double)

    public var description: String {
        switch self {
        case .negativeCount(let reported):
            return "pause: negative pauseCount (\(reported))"
        case .countContradictsState:
            return "pause: isPaused with pauseCount 0 contradicts itself"
        case .nonFiniteWall(let reported):
            return "pause: non-finite pausedWallSeconds (\(reported))"
        case .negativeWall(let reported):
            return "pause: negative pausedWallSeconds (\(reported))"
        }
    }
}

public func readPause(facts: PauseFacts?) -> Result<PauseReading, PauseRefusal> {
    guard let f = facts else { return .success(.unavailable) }
    guard f.pauseCount >= 0 else { return .failure(.negativeCount(reported: f.pauseCount)) }
    if f.isPaused && f.pauseCount == 0 { return .failure(.countContradictsState) }
    guard f.pausedWallSeconds.isFinite else { return .failure(.nonFiniteWall(reported: f.pausedWallSeconds)) }
    guard f.pausedWallSeconds >= 0 else { return .failure(.negativeWall(reported: f.pausedWallSeconds)) }
    return .success(f.isPaused ? .paused(f) : .playing(f))
}
