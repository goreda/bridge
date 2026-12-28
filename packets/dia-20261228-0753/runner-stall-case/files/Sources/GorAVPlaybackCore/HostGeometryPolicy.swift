import Foundation
// Sources/GorAVPlaybackCore/HostGeometryPolicy.swift
// Uses: HostTransform, FrameUniformABI.FitID, ControlBus.ModeToken
// Layer: L2
//
// G-042 (docs/BACKLOG-gorav.tsv:25) decision layer over the host transform.
// HostTransform.swift owns the pan/zoom math, the NDC quad and the effective
// video rect. This file owns what a player decides with them: which fit mode
// maps to which transform, how a zoom step keeps the point under the cursor
// still, how far a pan may travel before the image leaves the drawable edge,
// and where a reset lands. Pure Swift: no AppKit, no Metal, no I/O, no state.
//
// Default behaviour, stated once so no caller can drift into it by accident:
//   - mode .fit is HostTransform.identity, which is what the renderer draws
//     today (MetalRenderer.swift:1765 and :2240 pin FitID.fit).
//   - at zoom 1 the aspect-fit rect is no larger than the drawable, so the pan
//     limit is zero on both axes and clampedPan returns identity pan. A pan
//     request before any zoom is a no-op, never a movement.
//   - a zero-step zoom returns the transform it was given, unchanged, whatever
//     anchor it was asked for.
//   - nothing here is applied by any caller yet: the policy is additive and
//     cannot move a pixel until something calls it.
//
// What is deliberately absent: stretch. HostTransform magnifies the aspect-fit
// rect and preserves the frame aspect, so a stretch is not expressible as a
// transform. The FitID path owns it (FrameUniformABI.swift:14-23). Asking this
// policy for stretch is a typed refusal, never a silent fit.

public enum HostFitMode: String, Equatable, Sendable, CaseIterable {
    case fit, fill, stretch

    /// The token gor sends through ControlCommand.setFit (ControlBus.swift:78).
    public init?(token: ModeToken) {
        self.init(rawValue: token.name)
    }

    public var modeToken: ModeToken? { ModeToken(rawValue) }

    public var fitID: FrameUniformABI.FitID {
        switch self {
        case .fit: return .fit
        case .fill: return .fill
        case .stretch: return .stretch
        }
    }
}

public enum HostGeometryRefusal: Error, Equatable, Sendable {
    public enum Field: String, Equatable, Sendable {
        case frameWidth, frameHeight, drawableWidth, drawableHeight
    }
    case nonPositiveDimension(field: Field, value: Int)
    /// stretch cannot be written as a HostTransform; the FitID path owns it.
    case stretchIsNotATransform
    /// The drawable is so far from the frame aspect that fill needs more than
    /// HostTransform.maxAbsLog2Zoom stops; no zoom is guessed.
    case fillNeedsMoreThanZoomRange(neededLog2Zoom: Double, limit: Double)
    /// A zoom step would leave the accepted range; the caller treats this as a
    /// no-op, never as a clamp to the limit.
    case zoomWouldLeaveRange(requestedLog2Zoom: Double, limit: Double)
    case anchorNotFinite
    /// The anchor must be a point inside the drawable, given as fractions of it.
    case anchorOutsideDrawable(x: Double, y: Double)
    /// HostTransform refused the result (non-finite or out of range).
    case transformRefused(panX: Double, panY: Double, log2Zoom: Double)
}

public enum HostGeometryPolicy {
    /// One zoom step. Four steps per octave: 1.19x per step, a whole doubling in
    /// four presses, which is the granularity a keyboard zoom wants.
    public static let zoomStepLog2 = 0.25
    public static let reset = HostTransform.identity

    static func checkedDimensions(frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> (dw: Double, dh: Double, fw: Double, fh: Double) {
        guard frameW > 0 else { throw HostGeometryRefusal.nonPositiveDimension(field: .frameWidth, value: frameW) }
        guard frameH > 0 else { throw HostGeometryRefusal.nonPositiveDimension(field: .frameHeight, value: frameH) }
        guard drawableW > 0 else { throw HostGeometryRefusal.nonPositiveDimension(field: .drawableWidth, value: drawableW) }
        guard drawableH > 0 else { throw HostGeometryRefusal.nonPositiveDimension(field: .drawableHeight, value: drawableH) }
        return (Double(drawableW), Double(drawableH), Double(frameW), Double(frameH))
    }

    /// How far fill has to zoom past fit, in log2 stops. 0 when the drawable
    /// already matches the frame aspect (fill and fit are then the same rect).
    public static func fillLog2Zoom(frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> Double {
        let d = try checkedDimensions(frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
        let sx = d.dw / d.fw, sy = d.dh / d.fh
        return log2(max(sx, sy) / min(sx, sy))
    }

    /// The transform a mode starts from, before any pan or zoom the user adds.
    public static func baseTransform(mode: HostFitMode, frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> HostTransform {
        switch mode {
        case .fit:
            _ = try checkedDimensions(frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
            return .identity
        case .stretch:
            throw HostGeometryRefusal.stretchIsNotATransform
        case .fill:
            let l = try fillLog2Zoom(frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
            guard l <= HostTransform.maxAbsLog2Zoom else {
                throw HostGeometryRefusal.fillNeedsMoreThanZoomRange(neededLog2Zoom: l, limit: HostTransform.maxAbsLog2Zoom)
            }
            guard let t = HostTransform(panX: 0, panY: 0, log2Zoom: l) else {
                throw HostGeometryRefusal.transformRefused(panX: 0, panY: 0, log2Zoom: l)
            }
            return t
        }
    }

    /// Zoom by whole steps with the drawable point (anchorX, anchorY) held still.
    /// The anchor is a fraction of the drawable, origin top-left, y down, which
    /// is the same frame of reference as effectiveVideoRect.
    public static func zoomed(_ t: HostTransform, steps: Int, anchorX: Double, anchorY: Double,
                              frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> HostTransform {
        let d = try checkedDimensions(frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
        guard anchorX.isFinite, anchorY.isFinite else { throw HostGeometryRefusal.anchorNotFinite }
        guard anchorX >= 0, anchorX <= 1, anchorY >= 0, anchorY <= 1 else {
            throw HostGeometryRefusal.anchorOutsideDrawable(x: anchorX, y: anchorY)
        }
        let delta = Double(steps) * zoomStepLog2
        let wanted = t.log2Zoom + delta
        let limit = HostTransform.maxAbsLog2Zoom
        guard abs(wanted) <= limit + 1e-12 else {
            throw HostGeometryRefusal.zoomWouldLeaveRange(requestedLog2Zoom: wanted, limit: limit)
        }
        let k = exp2(delta)
        let cx = d.dw / 2 + t.panX * d.dw
        let cy = d.dh / 2 - t.panY * d.dh
        let ax = anchorX * d.dw, ay = anchorY * d.dh
        let ncx = ax + k * (cx - ax)
        let ncy = ay + k * (cy - ay)
        let panX = (ncx - d.dw / 2) / d.dw
        let panY = (d.dh / 2 - ncy) / d.dh
        guard let out = HostTransform(panX: panX, panY: panY, log2Zoom: wanted) else {
            throw HostGeometryRefusal.transformRefused(panX: panX, panY: panY, log2Zoom: wanted)
        }
        return out
    }

    /// How far the centre may move, per axis, before an image edge enters the
    /// drawable. Zero on an axis the image does not overflow.
    public static func panLimits(_ t: HostTransform, frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> (x: Double, y: Double) {
        let d = try checkedDimensions(frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
        let s = min(d.dw / d.fw, d.dh / d.fh)
        let w = d.fw * s * t.zoom, h = d.fh * s * t.zoom
        return (max(0, (w - d.dw) / (2 * d.dw)), max(0, (h - d.dh) / (2 * d.dh)))
    }

    /// Clamp pan to the image edges, keeping the sign. This is a display bound,
    /// not input validation: a pan past the edge would show background, so the
    /// request is trimmed to the last legal position instead of being refused.
    public static func clampedPan(_ t: HostTransform, frameW: Int, frameH: Int, drawableW: Int, drawableH: Int) throws -> HostTransform {
        let lim = try panLimits(t, frameW: frameW, frameH: frameH, drawableW: drawableW, drawableH: drawableH)
        let px = min(max(t.panX, -lim.x), lim.x)
        let py = min(max(t.panY, -lim.y), lim.y)
        guard let out = HostTransform(panX: px, panY: py, log2Zoom: t.log2Zoom) else {
            throw HostGeometryRefusal.transformRefused(panX: px, panY: py, log2Zoom: t.log2Zoom)
        }
        return out
    }
}
