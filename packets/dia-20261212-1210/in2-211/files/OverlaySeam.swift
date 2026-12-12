// Overlay seam: whether an overlay may be presented now, and whether the seam
// has a product caller at all.
// Row: OVERLAY-UNREACHED (refill r1, rank 4).
//
// MetalPresenter.showOverlay is at :1314 in the shipped file
// (Sources/GorAVMetalPresenter/core/MetalPresenter.swift, 87,602 B, 1,522 lines,
// blob 3477b7f5) and its body is three lines: a `closed` guard returning
// .sealed (:1315), a missing-metalLayer guard returning .noDrawable (:1316), and
// the render call. Its only caller is the CLI check
// (Sources/GorAVMetalPresenter/cli/MetalCheck.swift); the refill's absence proof
// is that `showOverlay` has exactly two occurrences in the tree, the definition
// and that CLI file.
//
// So two different facts are true at once, and neither is visible from the
// signature: the seam refuses in a fixed order, and no product path reaches it.
// A viewer therefore cannot see an overlay, and nothing in the API says so.
//
// This file types both, as pure values: the refusal order the presenter already
// has, and a reachability answer computed from the call sites a caller declares.
// It does not add a product call site (that is app work, macOS-only) and it does
// not edit the presenter.
//
// Pure values only: no Metal, no AppKit, no I/O, Linux-buildable.
import Foundation

/// Who is calling the seam.
public enum OverlayCallSite: String, Equatable, Sendable, CaseIterable {
    /// A path the shipped app runs.
    case product
    /// The presenter's own command-line check.
    case cliCheck
}

/// The state the seam is asked about, as the presenter's own guards see it.
public struct OverlaySeamRequest: Equatable, Sendable {
    public let callSite: OverlayCallSite
    /// The presenter's `closed` flag (:1315).
    public let isClosed: Bool
    /// Whether the view has a metal layer (:1316).
    public let hasDrawable: Bool
    /// Whether the overlay's identity still matches the retained frame.
    public let overlayIdentityIsCurrent: Bool

    public init(callSite: OverlayCallSite, isClosed: Bool, hasDrawable: Bool,
                overlayIdentityIsCurrent: Bool) {
        self.callSite = callSite
        self.isClosed = isClosed
        self.hasDrawable = hasDrawable
        self.overlayIdentityIsCurrent = overlayIdentityIsCurrent
    }
}

/// Why the seam refused. The first two are the presenter's own typed outcomes;
/// the third is the overlay being stale, which the presenter documents as
/// `.overlayRefused` (:1312) and which must never present the base frame bare.
public enum OverlaySeamRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case sealed
    case noDrawable
    case staleOverlay

    public var description: String {
        switch self {
        case .sealed: return "overlay refused: the presenter is sealed"
        case .noDrawable: return "overlay refused: the view has no drawable"
        case .staleOverlay: return "overlay refused: the overlay identity is stale for the retained frame"
        }
    }
}

/// The decision, in the presenter's own order.
public enum OverlaySeamDecision: Equatable, Sendable {
    case present
    case refused(OverlaySeamRefusal)

    public var refusal: OverlaySeamRefusal? {
        if case .refused(let refusal) = self { return refusal }
        return nil
    }
}

/// The seam's order: closed, then drawable, then identity. A caller with several
/// broken conditions gets the same first answer the presenter gives.
public func overlaySeamDecision(_ request: OverlaySeamRequest) -> OverlaySeamDecision {
    guard !request.isClosed else { return .refused(.sealed) }
    guard request.hasDrawable else { return .refused(.noDrawable) }
    guard request.overlayIdentityIsCurrent else { return .refused(.staleOverlay) }
    return .present
}

/// Whether the seam has any product caller, given the call sites that exist.
/// An empty set is unreachable: a seam nobody calls cannot show anything.
public func overlaySeamIsReachable(callSites: [OverlayCallSite]) -> Bool {
    callSites.contains(.product)
}
