import Foundation

/// Decoder-side drop counters, parsed and monotonic.
///
/// The module already keeps presenter counters in `CaptureCounter`; the three rows this
/// type answers (`PROP-frame-drop-count`, `PROP-mistimed-frame-count`,
/// `PROP-vo-delayed-frame-count`) are decoder-side and arrive as mpv wire strings. They are
/// read here rather than added to `CaptureCounter`, because adding cases to that public
/// enum would change an existing surface this card does not own.
///
/// A measured zero is present as zero; an unmeasured counter is absent and named.
public struct DecoderDropCounters: Equatable, Sendable {
    public let decoderDropped: UInt64
    public let mistimed: UInt64
    public let voDelayed: UInt64

    public init(decoderDropped: UInt64, mistimed: UInt64, voDelayed: UInt64) {
        self.decoderDropped = decoderDropped
        self.mistimed = mistimed
        self.voDelayed = voDelayed
    }
}

public enum DecoderDropRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case empty(field: String)
    case notANumber(field: String, reported: String)
    case negative(field: String, reported: String)
    case regressed(field: String, previous: UInt64, current: UInt64)
    case invalidTimestamp
    case differentSession
    case nonIncreasingTime

    public var description: String {
        switch self {
        case .empty(let field):
            return "\(field): no value reported"
        case .notANumber(let field, let reported):
            return "\(field): not a number (\(reported))"
        case .negative(let field, let reported):
            return "\(field): negative (\(reported))"
        case .regressed(let field, let previous, let current):
            return "\(field): regressed from \(previous) to \(current)"
        case .invalidTimestamp:
            return "monotonicSeconds: not a finite non-negative time"
        case .differentSession:
            return "session: the report belongs to another session"
        case .nonIncreasingTime:
            return "monotonicSeconds: did not advance"
        }
    }
}

/// One counter from its wire string. Blank is absent, not zero.
public func parseDropCounter(_ raw: String?, field: String) -> Result<UInt64, DecoderDropRefusal> {
    guard let raw else { return .failure(.empty(field: field)) }
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return .failure(.empty(field: field)) }
    if trimmed.hasPrefix("-") {
        return .failure(.negative(field: field, reported: trimmed))
    }
    guard trimmed.allSatisfy({ $0.isNumber }), let value = UInt64(trimmed) else {
        return .failure(.notANumber(field: field, reported: trimmed))
    }
    return .success(value)
}

/// The three rows as one reading. The first refusal wins and names its field.
public func readDropCounters(frameDrops: String?, mistimed: String?,
                             voDelayed: String?) -> Result<DecoderDropCounters, DecoderDropRefusal> {
    let fields: [(String, String?)] = [
        ("decoder-frame-drop-count", frameDrops),
        ("decoder-mistimed-frame-count", mistimed),
        ("vo-delayed-frame-count", voDelayed)
    ]
    var values: [UInt64] = []
    for (field, raw) in fields {
        switch parseDropCounter(raw, field: field) {
        case .success(let value): values.append(value)
        case .failure(let refusal): return .failure(refusal)
        }
    }
    return .success(DecoderDropCounters(decoderDropped: values[0], mistimed: values[1], voDelayed: values[2]))
}

/// Monotonicity: a counter that goes backwards is a named refusal, not a new reading.
/// An unchanged counter is not a regression.
public func advancing(_ previous: DecoderDropCounters,
                      to next: DecoderDropCounters) -> Result<DecoderDropCounters, DecoderDropRefusal> {
    let pairs: [(String, UInt64, UInt64)] = [
        ("decoder-frame-drop-count", previous.decoderDropped, next.decoderDropped),
        ("decoder-mistimed-frame-count", previous.mistimed, next.mistimed),
        ("vo-delayed-frame-count", previous.voDelayed, next.voDelayed)
    ]
    for (field, old, new) in pairs where new < old {
        return .failure(.regressed(field: field, previous: old, current: new))
    }
    return .success(next)
}

/// The reading with the identity it belongs to, next to the module's own snapshot rules.
public struct DecoderDropReport: Equatable, Sendable {
    public let sessionID: UUID
    public let monotonicSeconds: Double
    public let counters: DecoderDropCounters

    public init(sessionID: UUID, monotonicSeconds: Double, counters: DecoderDropCounters) {
        self.sessionID = sessionID
        self.monotonicSeconds = monotonicSeconds
        self.counters = counters
    }
}

public func report(_ counters: DecoderDropCounters, after previous: DecoderDropReport?,
                   at monotonicSeconds: Double, session: UUID) -> Result<DecoderDropReport, DecoderDropRefusal> {
    guard monotonicSeconds.isFinite, monotonicSeconds >= 0 else {
        return .failure(.invalidTimestamp)
    }
    if let previous {
        guard previous.sessionID == session else { return .failure(.differentSession) }
        guard monotonicSeconds > previous.monotonicSeconds else { return .failure(.nonIncreasingTime) }
        if case .failure(let refusal) = advancing(previous.counters, to: counters) {
            return .failure(refusal)
        }
    }
    return .success(DecoderDropReport(sessionID: session, monotonicSeconds: monotonicSeconds, counters: counters))
}
