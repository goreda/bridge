/// Product-native names that mpv does not report. This namespace is separate
/// from ObservationProperty, which contains only mpv property names.
public enum ProductSurfaceProperty: String, CaseIterable, Sendable {
    case seekPrerollSkipped = "seek-preroll-skipped"
}

public enum SeekPrerollSkippedReading: Equatable, Sendable {
    case noDecoder
    case skipped(Int)
}

public enum SeekPrerollSkippedRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case negative(reported: Int)

    public var description: String {
        switch self {
        case .negative(let reported):
            return "seek-preroll-skipped: negative count \(reported)"
        }
    }
}

public func seekPrerollSkippedReading(_ value: Int?) -> Result<SeekPrerollSkippedReading, SeekPrerollSkippedRefusal> {
    guard let value else { return .success(.noDecoder) }
    guard value >= 0 else { return .failure(.negative(reported: value)) }
    return .success(.skipped(value))
}
