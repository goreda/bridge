// Display size: coded size times pixel aspect, and an absence when the aspect
// is unknown. Never the coded size standing in for it.
// Rows: OBS-F03, OBS-F04.
//
// MediaInventory.swift's NativeStereoEntryEvidence (:223-245) carries the opened
// decoder's coded size as `uncroppedWidth` :230 / `uncroppedHeight` :231 and the
// pixel aspect as `pixelAspect: Double?` :232 with its origin :233. It carries
// no display size: the product never multiplies the two, so every caller that
// wants the size the picture is shown at does its own arithmetic - and when
// `pixelAspect` is nil the tempting shortcut is to use the coded size, which
// publishes a number the container never gave (an anamorphic frame shown square).
//
// This file types the product: a display size, or the named reason there is
// none. A nil aspect is `.pixelAspectUnknown` and produces no size at all.
//
// Pure values only: no I/O, and MediaInventory.swift is not edited.
import Foundation

/// Why a display size is not published.
public enum DisplaySizeAbsence: Error, Equatable, Sendable, CustomStringConvertible {
    /// The pixel aspect is not carried for this source. The coded size is NOT a
    /// substitute: without the aspect the display size is unknown.
    case pixelAspectUnknown
    /// A pixel aspect was carried but cannot be used (not finite, not positive).
    case unusablePixelAspect(Double)
    /// The coded size itself is not usable.
    case unusableCodedSize(width: Int, height: Int)

    public var description: String {
        switch self {
        case .pixelAspectUnknown:
            return "display size unknown: the pixel aspect is not carried"
        case .unusablePixelAspect(let value):
            return "display size unknown: pixel aspect is not usable: \(value)"
        case .unusableCodedSize(let width, let height):
            return "display size unknown: coded size is not usable: \(width)x\(height)"
        }
    }
}

/// The size the picture is shown at: the coded width scaled by the pixel aspect,
/// the coded height unchanged, the width rounded to the nearest pixel.
public struct DisplaySize: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public let pixelAspect: Double

    public init(width: Int, height: Int, pixelAspect: Double) {
        self.width = width
        self.height = height
        self.pixelAspect = pixelAspect
    }
}

/// A display size, or the named reason there is none. There is deliberately no
/// case that carries the coded size.
public enum DisplaySizeReport: Equatable, Sendable {
    case size(DisplaySize)
    case absent(DisplaySizeAbsence)

    public var size: DisplaySize? {
        if case .size(let size) = self { return size }
        return nil
    }

    public var absence: DisplaySizeAbsence? {
        if case .absent(let absence) = self { return absence }
        return nil
    }
}

/// Computes the display size. A nil aspect is the absence, never the coded size;
/// a non-positive or non-finite aspect and a non-positive coded dimension are
/// their own absences.
public func displaySizeReport(codedWidth: Int,
                              codedHeight: Int,
                              pixelAspect: Double?) -> DisplaySizeReport {
    guard codedWidth > 0, codedHeight > 0 else {
        return .absent(.unusableCodedSize(width: codedWidth, height: codedHeight))
    }
    guard let pixelAspect else { return .absent(.pixelAspectUnknown) }
    guard pixelAspect.isFinite, pixelAspect > 0 else {
        return .absent(.unusablePixelAspect(pixelAspect))
    }
    let width = Int((Double(codedWidth) * pixelAspect).rounded())
    return .size(DisplaySize(width: width, height: codedHeight, pixelAspect: pixelAspect))
}
