import Foundation

// 1ns-274 (product-native: pace anchor): the resume anchor as a typed reading.
//
// The anchor is a PAIR or it is nothing. A media time without the wall time it
// was bound at is not an anchor, and a wall time without a media time is not
// one either; half a pair is refused rather than completed with a zero.
//
// And the anchor is not the playhead: it says where a resume binds, not where
// the position is. Nothing here publishes it as a position, and nothing derives
// a position from it.

public struct PaceAnchor: Equatable, Sendable {
    public let mediaSeconds: Double
    public let wallSeconds: Double

    public init(mediaSeconds: Double, wallSeconds: Double) {
        self.mediaSeconds = mediaSeconds
        self.wallSeconds = wallSeconds
    }
}

public enum PaceAnchorReading: Equatable, Sendable {
    case unavailable
    case bound(PaceAnchor)
}

public enum PaceAnchorRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case incompletePair(reported: String)
    case nonFiniteMedia(reported: Double)
    case nonFiniteWall(reported: Double)
    case negativeMedia(reported: Double)

    public var description: String {
        switch self {
        case .incompletePair(let reported):
            return "pace-anchor: incomplete pair (\(reported))"
        case .nonFiniteMedia(let reported):
            return "pace-anchor: non-finite mediaSeconds (\(reported))"
        case .nonFiniteWall(let reported):
            return "pace-anchor: non-finite wallSeconds (\(reported))"
        case .negativeMedia(let reported):
            return "pace-anchor: negative mediaSeconds (\(reported))"
        }
    }
}

public func readPaceAnchor(mediaSeconds: Double?, wallSeconds: Double?) -> Result<PaceAnchorReading, PaceAnchorRefusal> {
    switch (mediaSeconds, wallSeconds) {
    case (nil, nil):
        return .success(.unavailable)
    case (nil, .some):
        return .failure(.incompletePair(reported: "mediaSeconds absent, wallSeconds present"))
    case (.some, nil):
        return .failure(.incompletePair(reported: "wallSeconds absent, mediaSeconds present"))
    case (.some(let m), .some(let w)):
        guard m.isFinite else { return .failure(.nonFiniteMedia(reported: m)) }
        guard w.isFinite else { return .failure(.nonFiniteWall(reported: w)) }
        guard m >= 0 else { return .failure(.negativeMedia(reported: m)) }
        return .success(.bound(PaceAnchor(mediaSeconds: m, wallSeconds: w)))
    }
}
