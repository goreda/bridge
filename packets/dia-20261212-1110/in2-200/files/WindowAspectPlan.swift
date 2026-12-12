import Foundation

/// The three aspect rows as one typed plan.
///
/// `PROP-video-params-aspect` reports the content ratio, `PROP-keepaspect` decides whether
/// that ratio is honoured, and `PROP-keepaspect-window` decides whether the window follows the
/// content or the content letterboxes inside the window. The module already owns the window
/// geometry (`WindowModePlan.swift`) and has no aspect anywhere, so the app carries a literal.
/// This type is that plan, and it refuses an impossible fit instead of guessing one.
public struct AspectRatio: Equatable, Sendable {
    public let numerator: Int
    public let denominator: Int

    public init(numerator: Int, denominator: Int) {
        self.numerator = numerator
        self.denominator = denominator
    }

    public var value: Double { Double(numerator) / Double(denominator) }
}

public enum AspectPlanRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case empty(field: String)
    case notARatio(field: String, reported: String)
    case zeroDenominator(reported: String)
    case degenerateWindow
    case impossibleFit

    public var description: String {
        switch self {
        case .empty(let field):
            return "\(field): no value reported"
        case .notARatio(let field, let reported):
            return "\(field): not a ratio (\(reported))"
        case .zeroDenominator(let reported):
            return "video-params/aspect: zero denominator (\(reported))"
        case .degenerateWindow:
            return "window: not a finite positive box"
        case .impossibleFit:
            return "aspect: the fit rounds a dimension to zero"
        }
    }
}

/// `16:9`, `9:16` or a bare decimal (`1.7778`). Blank is absent, not 1:1.
public func parseAspect(_ raw: String?) -> Result<AspectRatio, AspectPlanRefusal> {
    guard let raw else { return .failure(.empty(field: "video-params/aspect")) }
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return .failure(.empty(field: "video-params/aspect")) }
    if trimmed.contains(":") {
        let parts = trimmed.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let n = Int(parts[0]), let d = Int(parts[1]) else {
            return .failure(.notARatio(field: "video-params/aspect", reported: trimmed))
        }
        guard d != 0 else { return .failure(.zeroDenominator(reported: trimmed)) }
        guard n > 0, d > 0 else { return .failure(.notARatio(field: "video-params/aspect", reported: trimmed)) }
        return .success(AspectRatio(numerator: n, denominator: d))
    }
    guard let v = Double(trimmed), v.isFinite, v > 0 else {
        return .failure(.notARatio(field: "video-params/aspect", reported: trimmed))
    }
    return .success(AspectRatio(numerator: Int((v * 1_000_000).rounded()), denominator: 1_000_000))
}

/// What the window and the content should be, and whether the content letterboxes.
public struct AspectPlan: Equatable, Sendable {
    public let contentWidth: Double
    public let contentHeight: Double
    public let windowWidth: Double
    public let windowHeight: Double
    public let letterboxed: Bool

    public init(contentWidth: Double, contentHeight: Double,
                windowWidth: Double, windowHeight: Double, letterboxed: Bool) {
        self.contentWidth = contentWidth
        self.contentHeight = contentHeight
        self.windowWidth = windowWidth
        self.windowHeight = windowHeight
        self.letterboxed = letterboxed
    }
}

/// The plan for one box. `keepAspect == false` fills the box and ignores the ratio, which is
/// what the row means; `keepAspectWindow == true` shrinks the window to the content so nothing
/// letterboxes; an aspect whose fit rounds a dimension to zero is refused, never floored.
public func planAspect(aspect: AspectRatio, keepAspect: Bool, keepAspectWindow: Bool,
                       boxWidth: Double, boxHeight: Double) -> Result<AspectPlan, AspectPlanRefusal> {
    guard boxWidth.isFinite, boxHeight.isFinite, boxWidth > 0, boxHeight > 0 else {
        return .failure(.degenerateWindow)
    }
    guard keepAspect else {
        return .success(AspectPlan(contentWidth: boxWidth, contentHeight: boxHeight,
                                   windowWidth: boxWidth, windowHeight: boxHeight, letterboxed: false))
    }
    let ratio = aspect.value
    guard ratio.isFinite, ratio > 0 else { return .failure(.impossibleFit) }
    let fitHeight = boxWidth / ratio
    let rawWidth: Double
    let rawHeight: Double
    if fitHeight <= boxHeight {
        rawWidth = boxWidth
        rawHeight = fitHeight
    } else {
        rawHeight = boxHeight
        rawWidth = boxHeight * ratio
    }
    // Rounded to the module's own 1e-3 precision, exactly as `PipSize.fit` does: a dimension
    // that rounds to zero is a sub-pixel sliver, not a window, and is refused rather than floored.
    let roundedWidth = (rawWidth * 1000).rounded() / 1000
    let roundedHeight = (rawHeight * 1000).rounded() / 1000
    guard roundedWidth.isFinite, roundedHeight.isFinite, roundedWidth > 0, roundedHeight > 0 else {
        return .failure(.impossibleFit)
    }
    let contentWidth = roundedWidth
    let contentHeight = roundedHeight
    let letterboxed = contentWidth < boxWidth - 1e-9 || contentHeight < boxHeight - 1e-9
    if keepAspectWindow {
        return .success(AspectPlan(contentWidth: contentWidth, contentHeight: contentHeight,
                                   windowWidth: contentWidth, windowHeight: contentHeight,
                                   letterboxed: false))
    }
    return .success(AspectPlan(contentWidth: contentWidth, contentHeight: contentHeight,
                               windowWidth: boxWidth, windowHeight: boxHeight,
                               letterboxed: letterboxed))
}
