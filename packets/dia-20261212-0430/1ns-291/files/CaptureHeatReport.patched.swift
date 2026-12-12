import Foundation

/// D8Probes-compatible CPU submission timestamps, not CPU service time or GPU time.
/// A bridge must supply the presenter's session identity; no identity is inferred.
public struct CaptureSubmissionSample: Equatable, Sendable {
    public let sessionID: UUID
    public let frameID: UInt64
    public let beginSeconds: Double
    public let commitEndSeconds: Double?

    public init(sessionID: UUID, frameID: UInt64, beginSeconds: Double,
                commitEndSeconds: Double?) {
        self.sessionID = sessionID
        self.frameID = frameID
        self.beginSeconds = beginSeconds
        self.commitEndSeconds = commitEndSeconds
    }
}

public enum CaptureSubmissionField: String, CaseIterable, Equatable, Sendable {
    case beginSeconds, commitEndSeconds
}
/// One named reason a submission sample cannot be read against the presenter's clock.
/// The order is the order the report has always applied the rules - the begin time
/// first, then the commit end - so a sample that breaks two rules is reported by the
/// rule that rejects it first.
public enum CaptureSubmissionFault: Equatable, Sendable, CustomStringConvertible {
    case nonFinite(CaptureSubmissionField)
    case negativeBegin(Double)
    case beginBeyondClock(begin: Double, clock: Double)
    case endBeforeBegin(begin: Double, end: Double)
    case endBeyondClock(end: Double, clock: Double)
    public var field: CaptureSubmissionField {
        switch self {
        case .nonFinite(let f): return f
        case .negativeBegin, .beginBeyondClock: return .beginSeconds
        case .endBeforeBegin, .endBeyondClock: return .commitEndSeconds
        }
    }
    public var description: String {
        switch self {
        case .nonFinite(let f): return "\(f.rawValue) is not finite"
        case .negativeBegin(let v): return "beginSeconds \(v) is negative"
        case .beginBeyondClock(let b, let c): return "beginSeconds \(b) is after the presenter clock \(c)"
        case .endBeforeBegin(let b, let e): return "commitEndSeconds \(e) is before beginSeconds \(b)"
        case .endBeyondClock(let e, let c): return "commitEndSeconds \(e) is after the presenter clock \(c)"
        }
    }
}
public extension CaptureSubmissionSample {
    /// Every reason this sample cannot be read against `clock`, in the report's own order.
    /// A sample with no commit end has no end faults: it is an incomplete sample, not a
    /// refused one, and the report counts it instead of throwing.
    func faults(clock: Double) -> [CaptureSubmissionFault] {
        var faults: [CaptureSubmissionFault] = []
        if !beginSeconds.isFinite { faults.append(.nonFinite(.beginSeconds)) }
        else if beginSeconds < 0 { faults.append(.negativeBegin(beginSeconds)) }
        else if beginSeconds > clock {
            faults.append(.beginBeyondClock(begin: beginSeconds, clock: clock))
        }
        if let end = commitEndSeconds {
            if !end.isFinite { faults.append(.nonFinite(.commitEndSeconds)) }
            else if end < beginSeconds { faults.append(.endBeforeBegin(begin: beginSeconds, end: end)) }
            else if end > clock { faults.append(.endBeyondClock(end: end, clock: clock)) }
        }
        return faults
    }
}

public enum CaptureHeatReportError: Error, Equatable, Sendable {
    case foreignSession
    case duplicateFrame
    case invalidSubmissionTime
}

/// Threshold-free evidence only. No pass/fail, heat diagnosis, CPU percentage,
/// thermal state, watts, decode duration or GPU completion is inferred from counts.
/// Missing D8 probes remain unavailable, even when upload counters are present.
public struct CaptureHeatReport: Equatable, Sendable {
    public let presenter: CaptureHUDFeed
    public let completeSubmissionSamples: Int
    public let incompleteSubmissionSamples: Int
    public let meanSubmissionWallSeconds: Double?
    public let maxSubmissionWallSeconds: Double?

    public init(presenter: CaptureHUDFeed,
                submissionSamples: [CaptureSubmissionSample] = []) throws {
        var seen = Set<UInt64>()
        var durations: [Double] = []
        var incomplete = 0
        for sample in submissionSamples {
            guard sample.sessionID == presenter.snapshot.sessionID else {
                throw CaptureHeatReportError.foreignSession
            }
            guard seen.insert(sample.frameID).inserted else {
                throw CaptureHeatReportError.duplicateFrame
            }
            guard !sample.faults(clock: presenter.snapshot.monotonicSeconds)
                    .contains(where: { $0.field == .beginSeconds }) else {
                throw CaptureHeatReportError.invalidSubmissionTime
            }
            guard let end = sample.commitEndSeconds else {
                incomplete += 1
                continue
            }
            guard !sample.faults(clock: presenter.snapshot.monotonicSeconds)
                    .contains(where: { $0.field == .commitEndSeconds }) else {
                throw CaptureHeatReportError.invalidSubmissionTime
            }
            let duration = end - sample.beginSeconds
            guard duration.isFinite else { throw CaptureHeatReportError.invalidSubmissionTime }
            durations.append(duration)
        }
        self.presenter = presenter
        completeSubmissionSamples = durations.count
        incompleteSubmissionSamples = incomplete
        // Divide before summing to avoid overflow from a large finite total.
        let mean = durations.isEmpty ? nil : durations.reduce(0) { $0 + $1 / Double(durations.count) }
        if let mean, !mean.isFinite { throw CaptureHeatReportError.invalidSubmissionTime }
        meanSubmissionWallSeconds = mean
        maxSubmissionWallSeconds = durations.max()
    }
}
