import Foundation

// 1ns-273 (PROP-eof-reached): the pump's end reason as a surface reading.
//
// "eof-reached" is true for exactly one terminal: `endOfStream`. Every other
// terminal - `sourceEnded`, `cancelled`, `failed` - is a run that stopped, and
// calling any of them an end of stream would report a stream that ended where
// it was actually cut off. So the reading carries the reason rather than
// collapsing four terminals into one boolean.
//
// A pump that has not finalized yet has no terminal, and that is `.unavailable`,
// not `.notReached`: nothing has ended, so nothing has failed to end either.

public struct EndOfStreamFacts: Equatable, Sendable {
    public let reason: String
    public let failureCode: Int32?

    public init(reason: String, failureCode: Int32?) {
        self.reason = reason
        self.failureCode = failureCode
    }
}

public enum EndOfStreamReading: Equatable, Sendable {
    case unavailable
    case reached
    case notReached(EndOfStreamFacts)
}

public enum EndOfStreamRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case failureWithoutCode
    case unknownReason(reported: String)

    public var description: String {
        switch self {
        case .failureWithoutCode:
            return "eof-reached: reason 'failed' without a failure code"
        case .unknownReason(let reported):
            return "eof-reached: unknown end reason (\(reported))"
        }
    }
}

public func readEndOfStream(endReason: String?, failureCode: Int32?) -> Result<EndOfStreamReading, EndOfStreamRefusal> {
    guard let reason = endReason, reason != "none" else { return .success(.unavailable) }
    switch reason {
    case "endOfStream":
        return .success(.reached)
    case "sourceEnded", "cancelled":
        return .success(.notReached(EndOfStreamFacts(reason: reason, failureCode: nil)))
    case "failed":
        guard let code = failureCode else { return .failure(.failureWithoutCode) }
        return .success(.notReached(EndOfStreamFacts(reason: reason, failureCode: code)))
    default:
        return .failure(.unknownReason(reported: reason))
    }
}
