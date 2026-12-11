import Foundation

// 1ns-276 (product-native: presented rect): a degenerate geometry input is a
// named refusal, not nil.
//
// `effectiveVideoRect` (HostTransform.swift:67-68) guards four inputs and
// returns nil if any is non-positive, so a caller that gets nil cannot tell
// WHICH input was zero - and a caller debugging a black frame needs exactly
// that. This reading refuses by name, lists every degenerate input in
// declaration order, and otherwise returns the rect the existing function
// already computes.

public enum GeometryInput: String, Equatable, Sendable, CaseIterable {
    case drawableWidth
    case drawableHeight
    case frameWidth
    case frameHeight
}

public enum PresentedRectRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case degenerate(inputs: [GeometryInput])

    public var description: String {
        switch self {
        case .degenerate(let inputs):
            return "presented-rect: degenerate input(s): " + inputs.map { $0.rawValue }.joined(separator: ", ")
        }
    }
}

public func readPresentedRect(drawableW: Int, drawableH: Int, frameW: Int, frameH: Int,
                              _ transform: HostTransform) -> Result<VideoRect, PresentedRectRefusal> {
    var bad: [GeometryInput] = []
    if drawableW <= 0 { bad.append(.drawableWidth) }
    if drawableH <= 0 { bad.append(.drawableHeight) }
    if frameW <= 0 { bad.append(.frameWidth) }
    if frameH <= 0 { bad.append(.frameHeight) }
    guard bad.isEmpty else { return .failure(.degenerate(inputs: bad)) }
    guard let rect = effectiveVideoRect(drawableW: drawableW, drawableH: drawableH,
                                        frameW: frameW, frameH: frameH, transform) else {
        return .failure(.degenerate(inputs: []))
    }
    return .success(rect)
}
