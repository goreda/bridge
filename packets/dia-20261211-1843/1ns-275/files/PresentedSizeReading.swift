import Foundation

// 1ns-275 (PROP-width, PROP-height): the presented frame size as a typed reading.
//
// The surface carries `width` and `height`, and `EffectiveVideoGeometry`
// (HostTransform.swift:56-60) already holds the presented frame size beside the
// drawable size and the on-screen rect. This reading publishes the presented
// size and nothing else.
//
// Two rules. First: **the presented size is not the coded size.** Before the
// first presented frame there is no presented size, and substituting the coded
// size would report a frame the presenter never drew. Second: the two members
// are one reading - a width without its height is not a size, so a geometry
// that carries one without the other is refused rather than half-published.

public struct PresentedSize: Equatable, Sendable {
    public let width: Int
    public let height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

public enum PresentedSizeReading: Equatable, Sendable {
    case unavailable
    case size(PresentedSize)
}

public enum PresentedSizeRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case nonPositiveWidth(reported: Int)
    case nonPositiveHeight(reported: Int)
    case halfSize(reported: String)

    public var description: String {
        switch self {
        case .nonPositiveWidth(let reported):
            return "presented-size: non-positive width (\(reported))"
        case .nonPositiveHeight(let reported):
            return "presented-size: non-positive height (\(reported))"
        case .halfSize(let reported):
            return "presented-size: half a size (\(reported))"
        }
    }
}

public func readPresentedSize(frameWidth: Int?, frameHeight: Int?) -> Result<PresentedSizeReading, PresentedSizeRefusal> {
    switch (frameWidth, frameHeight) {
    case (nil, nil):
        return .success(.unavailable)
    case (nil, .some):
        return .failure(.halfSize(reported: "frameHeight present, frameWidth absent"))
    case (.some, nil):
        return .failure(.halfSize(reported: "frameWidth present, frameHeight absent"))
    case (.some(let w), .some(let h)):
        guard w > 0 else { return .failure(.nonPositiveWidth(reported: w)) }
        guard h > 0 else { return .failure(.nonPositiveHeight(reported: h)) }
        return .success(.size(PresentedSize(width: w, height: h)))
    }
}
