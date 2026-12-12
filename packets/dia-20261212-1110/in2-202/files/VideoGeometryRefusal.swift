// Video geometry: a refused input names the field that failed.
// Rows: OBS-F01, OBS-F02.
//
// HostTransform.swift's effectiveVideoRect (:67-75) refuses four inputs with a
// single guard and returns nil:
//
//     guard drawableW > 0, drawableH > 0, frameW > 0, frameH > 0 else { return nil }
//
// effectiveVideoGeometry (:77-80) propagates the same nil. A caller holding a
// nil therefore cannot tell which of the four values was unusable - the same
// one-nil-for-many-reasons shape the frame-size card (in2-201) fixed for the
// absence side. This file names the field.
//
// The checked path does NOT re-implement the arithmetic: once the four inputs
// are known good it calls the module's own effectiveVideoRect, so the rect a
// caller gets is bit-identical to the plain path.
//
// Pure values only: no Metal, no AppKit, no I/O, and HostTransform.swift is not
// edited.
import Foundation

/// The four inputs effectiveVideoRect refuses, by name.
public enum VideoGeometryField: String, Equatable, Sendable, CaseIterable {
    case drawableWidth
    case drawableHeight
    case frameWidth
    case frameHeight
}

/// Which field was unusable, and the value it carried.
public enum VideoGeometryRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case nonPositive(field: VideoGeometryField, value: Int)

    public var description: String {
        switch self {
        case .nonPositive(let field, let value):
            return "video geometry input \(field.rawValue) is not positive: \(value)"
        }
    }
}

/// The checked rect. The four inputs are judged in declaration order, so an
/// input with several bad fields always reports the first one, and a good input
/// returns exactly the rect `effectiveVideoRect` returns.
public func checkedVideoRect(drawableW: Int,
                             drawableH: Int,
                             frameW: Int,
                             frameH: Int,
                             _ t: HostTransform) -> Result<VideoRect, VideoGeometryRefusal> {
    let inputs: [(VideoGeometryField, Int)] = [(.drawableWidth, drawableW),
                                               (.drawableHeight, drawableH),
                                               (.frameWidth, frameW),
                                               (.frameHeight, frameH)]
    for (field, value) in inputs where value <= 0 {
        return .failure(.nonPositive(field: field, value: value))
    }
    guard let rect = effectiveVideoRect(drawableW: drawableW, drawableH: drawableH,
                                        frameW: frameW, frameH: frameH, t) else {
        // Unreachable once every input is positive; kept as a typed refusal
        // rather than a crash so the signature has no nil hole.
        return .failure(.nonPositive(field: .frameWidth, value: frameW))
    }
    return .success(rect)
}

/// The checked geometry: same field-by-field judgement, then the module's own
/// effectiveVideoGeometry.
public func checkedVideoGeometry(drawableW: Int,
                                 drawableH: Int,
                                 frameW: Int,
                                 frameH: Int,
                                 _ t: HostTransform) -> Result<EffectiveVideoGeometry, VideoGeometryRefusal> {
    switch checkedVideoRect(drawableW: drawableW, drawableH: drawableH,
                            frameW: frameW, frameH: frameH, t) {
    case .failure(let refusal):
        return .failure(refusal)
    case .success:
        guard let geometry = effectiveVideoGeometry(drawableW: drawableW, drawableH: drawableH,
                                                    frameW: frameW, frameH: frameH, t) else {
            return .failure(.nonPositive(field: .frameWidth, value: frameW))
        }
        return .success(geometry)
    }
}
