import Foundation

// 1ns-320 (CONF-global-sub-margin-x 100, CONF-global-sub-margin-y 5): the two
// configured margins become one pure inset of the safe rectangle the placement
// helper already consumes (SubtitlePositionBounds.propose). The typography file
// states that it "introduces NO product default position or margin" and adopts
// none of the historical layout defaults; this file is where the configured
// margin enters, and it never clamps and never guesses a safe area.

/// The configured subtitle margins, in the caller's common coordinate space.
public struct SubtitleMargins: Equatable, Sendable {
    /// mpv's own defaults for sub-margin-x and sub-margin-y.
    public static let mpvDefaultX = 100.0
    public static let mpvDefaultY = 5.0

    public let x: Double
    public let y: Double

    /// nil for a negative or non-finite value: a margin is not clamped.
    public init?(x: Double, y: Double) {
        guard x.isFinite, y.isFinite, x >= 0, y >= 0 else { return nil }
        self.x = x
        self.y = y
    }
}

/// Why a container did not yield a safe rectangle.
public enum MarginBoxRefusal: Error, Equatable, Sendable {
    /// The margin pair itself is not usable (negative or non-finite).
    case unusableMargin(x: Double, y: Double)
    /// The margins leave no strictly positive area inside the container.
    case marginsConsumeBox(width: Double, height: Double)
    /// The container did not form a valid safe rectangle to begin with.
    case degenerateContainer
}

public enum SubtitleMarginBox {
    /// The safe rectangle left inside `container` after the configured margins
    /// are inset on both sides. Pure: no viewport, no safe-area inference, and
    /// a refusal instead of a clamped box.
    public static func safeRectangle(container: SafeRectangle,
                                     margins: SubtitleMargins) -> Result<SafeRectangle, MarginBoxRefusal> {
        let width = container.width - 2 * margins.x
        let height = container.height - 2 * margins.y
        guard width.isFinite, height.isFinite else {
            return .failure(.marginsConsumeBox(width: width, height: height))
        }
        guard width > 0, height > 0 else {
            return .failure(.marginsConsumeBox(width: width, height: height))
        }
        let minX = container.minX + margins.x
        let minY = container.minY + margins.y
        guard let inset = SafeRectangle(minX: minX, minY: minY, width: width, height: height) else {
            return .failure(.degenerateContainer)
        }
        // The inset must stay inside the container it came from.
        guard inset.maxX <= container.maxX, inset.maxY <= container.maxY else {
            return .failure(.degenerateContainer)
        }
        return .success(inset)
    }

    /// The same inset starting from a margin pair that has already been
    /// refused at construction: the pair is carried, never rebuilt.
    public static func safeRectangle(container: SafeRectangle,
                                     rawX: Double, rawY: Double) -> Result<SafeRectangle, MarginBoxRefusal> {
        guard let margins = SubtitleMargins(x: rawX, y: rawY) else {
            return .failure(.unusableMargin(x: rawX, y: rawY))
        }
        return safeRectangle(container: container, margins: margins)
    }
}
