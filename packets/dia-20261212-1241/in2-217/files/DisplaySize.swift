import Foundation

/// The size a video is displayed at, from the coded size and the pixel aspect ratio.
///
/// The inventory carries `uncroppedWidth`, `uncroppedHeight` and a **nullable** `pixelAspect` with its
/// origin (`MediaInventory.swift:230-233`). Nothing in the shipped tree turns those into a display size
/// (a code search for `displaySize` returns 0 hits), so today a caller that wants one multiplies by hand
/// and, when the aspect is unknown, quietly shows the coded size instead - the substitution this type
/// exists to make impossible.
public struct DisplaySize: Equatable, Sendable {
    /// Display width: the coded width scaled by the pixel aspect, rounded and never below 1.
    public let width: Int
    /// Display height: the coded height. A pixel aspect scales width only; scaling both would apply it twice.
    public let height: Int
    /// The aspect this size was computed with, carried so the number is auditable.
    public let pixelAspect: Double
    public let codedWidth: Int
    public let codedHeight: Int

    public init(width: Int, height: Int, pixelAspect: Double, codedWidth: Int, codedHeight: Int) {
        self.width = width
        self.height = height
        self.pixelAspect = pixelAspect
        self.codedWidth = codedWidth
        self.codedHeight = codedHeight
    }
}

/// An absent display size is a refusal with its reason, never the coded size standing in for it.
public enum DisplaySizeRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The coded size is not a size: a zero or negative side cannot be scaled into one.
    case noCodedSize(width: Int, height: Int)
    /// The pixel aspect is not carried. This is an absence, and the coded size is NOT the answer.
    case aspectUnknown
    /// A non-finite aspect (NaN, infinite) is a broken value, not an aspect of 1.
    case aspectNotFinite(Double)
    /// A zero or negative aspect cannot describe a display.
    case aspectNotPositive(Double)

    public var description: String {
        switch self {
        case .noCodedSize(let width, let height):
            return "no display size: coded size \(width)x\(height) is not a size"
        case .aspectUnknown:
            return "no display size: the pixel aspect is not carried, and the coded size is not a substitute"
        case .aspectNotFinite(let aspect):
            return "no display size: pixel aspect \(aspect) is not a finite number"
        case .aspectNotPositive(let aspect):
            return "no display size: pixel aspect \(aspect) is not positive"
        }
    }
}

/// Display size from the coded size and a nullable pixel aspect.
///
/// Rounding: the scaled width is rounded to the nearest integer, halves away from zero, and clamped to at
/// least 1 - a display width of 0 is not a display.
public func displaySize(codedWidth: Int, codedHeight: Int, pixelAspect: Double?) -> Result<DisplaySize, DisplaySizeRefusal> {
    guard codedWidth > 0, codedHeight > 0 else {
        return .failure(.noCodedSize(width: codedWidth, height: codedHeight))
    }
    guard let aspect = pixelAspect else { return .failure(.aspectUnknown) }
    guard aspect.isFinite else { return .failure(.aspectNotFinite(aspect)) }
    guard aspect > 0 else { return .failure(.aspectNotPositive(aspect)) }
    let scaled = (Double(codedWidth) * aspect).rounded(.toNearestOrAwayFromZero)
    let width = max(1, Int(scaled))
    return .success(DisplaySize(width: width, height: codedHeight, pixelAspect: aspect,
                                codedWidth: codedWidth, codedHeight: codedHeight))
}
