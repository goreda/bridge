// WireFitFixtures.swift
// Fixtures for WireGeometry.fit and cover (Wireframe.swift line 247 and the
// cover function after it). No product edit: the two functions are restated
// here against a Foundation-only Rect so they run on Linux Swift 6.0.3.
// Packet: in2-11 (dia-20261207-1415). Lab: in2.
import Foundation

struct WireFitFixtures {
    /// Foundation-only rectangle (CoreGraphics is Darwin-only).
    struct Rect: Equatable {
        let x: Double
        let y: Double
        let width: Double
        let height: Double
        var midX: Double { x + width / 2 }
        var midY: Double { y + height / 2 }
    }

    /// Verbatim logic of WireGeometry.fit: the largest rectangle of the given
    /// aspect inside `rect`, centred. Degenerate input returns `rect`.
    static func fit(aspect: Double, in rect: Rect) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let width = rect.height * aspect
            return Rect(x: rect.midX - width / 2, y: rect.y, width: width, height: rect.height)
        }
        let height = rect.width / aspect
        return Rect(x: rect.x, y: rect.midY - height / 2, width: rect.width, height: height)
    }

    /// Verbatim logic of WireGeometry.cover: the smallest rectangle of the
    /// given aspect that covers `rect`, centred. Degenerate input returns `rect`.
    static func cover(aspect: Double, in rect: Rect) -> Rect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let height = rect.width / aspect
            return Rect(x: rect.x, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        let width = rect.height * aspect
        return Rect(x: rect.midX - width / 2, y: rect.y, width: width, height: rect.height)
    }

    /// One fixture: an input, the hand-computed expectations, a tolerance.
    struct Fixture {
        let name: String
        let rect: Rect
        let aspect: Double
        let expectedFit: Rect
        let expectedCover: Rect
        let tolerance: Double
    }

    /// True when `outer` contains `inner` on both axes (tolerance eps) and the
    /// centre did not move.
    static func contains(_ outer: Rect, _ inner: Rect, eps: Double) -> Bool {
        outer.x <= inner.x + eps && outer.y <= inner.y + eps
            && outer.x + outer.width >= inner.x + inner.width - eps
            && outer.y + outer.height >= inner.y + inner.height - eps
    }

    static func centreHeld(_ a: Rect, _ b: Rect, eps: Double) -> Bool {
        abs(a.midX - b.midX) <= eps && abs(a.midY - b.midY) <= eps
    }
}
