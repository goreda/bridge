import Foundation

/// Counters retain their producer's meaning. Upload is not proof of presentation.
public enum CaptureCounter: String, CaseIterable, Sendable {
    case uploads, visibleUploads, noPixels, resizeEvents
    case fullscreenEntries, fullscreenExits, drawableNilPresents, readbacks
    case uploadRejections, staleWorkAfterClose, sealResidualEvents
    case sealResidualPending, geometryRejections, windowModeNoOps
    case sequenceExhausted, ticketedCommits, ticketRefusals
}

public enum CaptureStatsSource: String, Sendable { case metalPresenter }

public enum CaptureStatsError: Error, Equatable {
    case invalidTimestamp
    case differentSource
    case differentSession
    case nonIncreasingTime
    case counterRegressed(CaptureCounter)
}

/// A measured zero is present as zero; an unmeasured counter is absent.
/// No FPS, CPU, thermal, decoder, or display-completion claim is synthesized.
public struct CaptureStatsSnapshot: Equatable, Sendable {
    public let source: CaptureStatsSource
    public let sessionID: UUID
    public let monotonicSeconds: Double
    public let counters: [CaptureCounter: UInt64]
    public let closedByUser: Bool

    public init(source: CaptureStatsSource, sessionID: UUID,
                monotonicSeconds: Double, counters: [CaptureCounter: UInt64],
                closedByUser: Bool) throws {
        guard monotonicSeconds.isFinite, monotonicSeconds >= 0 else {
            throw CaptureStatsError.invalidTimestamp
        }
        self.source = source
        self.sessionID = sessionID
        self.monotonicSeconds = monotonicSeconds
        self.counters = counters
        self.closedByUser = closedByUser
    }

    public subscript(_ counter: CaptureCounter) -> UInt64? { counters[counter] }
}

/// One named reason two snapshots cannot be read as an interval, in the order the
/// interval has always applied the rules.
public enum CaptureIntervalFault: Equatable, Sendable, CustomStringConvertible {
    case differentSource(earlier: CaptureStatsSource, later: CaptureStatsSource)
    case differentSession
    case nonFiniteElapsed(Double)
    case nonIncreasingElapsed(Double)
    case counterRegressed(CaptureCounter)
    case rateNotFinite(CaptureCounter)
    public var description: String {
        switch self {
        case .differentSource(let a, let b): return "source \(a.rawValue) vs \(b.rawValue)"
        case .differentSession: return "the two snapshots are from different sessions"
        case .nonFiniteElapsed(let v): return "elapsed \(v) is not finite"
        case .nonIncreasingElapsed(let v): return "elapsed \(v) is not positive"
        case .counterRegressed(let k): return "\(k) went backwards"
        case .rateNotFinite(let k): return "\(k) does not divide into a finite rate"
        }
    }
}
public extension CaptureStatsInterval {
    /// Every reason the pair is not an interval, in the interval's own order: source,
    /// session, elapsed, then each counter in declaration order. A counter present at
    /// only one endpoint is not a fault - it is simply not rated, as before.
    static func faults(from earlier: CaptureStatsSnapshot,
                       to later: CaptureStatsSnapshot) -> [CaptureIntervalFault] {
        var faults: [CaptureIntervalFault] = []
        if earlier.source != later.source {
            faults.append(.differentSource(earlier: earlier.source, later: later.source))
        }
        if earlier.sessionID != later.sessionID { faults.append(.differentSession) }
        let elapsed = later.monotonicSeconds - earlier.monotonicSeconds
        if !elapsed.isFinite { faults.append(.nonFiniteElapsed(elapsed)) }
        else if elapsed <= 0 { faults.append(.nonIncreasingElapsed(elapsed)) }
        for key in CaptureCounter.allCases where key != .sealResidualPending {
            guard let before = earlier[key], let after = later[key] else { continue }
            if after < before { faults.append(.counterRegressed(key)) }
            else if elapsed.isFinite, elapsed > 0, !(Double(after - before) / elapsed).isFinite {
                faults.append(.rateNotFinite(key))
            }
        }
        return faults
    }
}

/// Rates apply only to counters observed at both endpoints in the same session.
/// sealResidualPending is a gauge and is never turned into a rate.
public struct CaptureStatsInterval: Equatable, Sendable {
    public let elapsedSeconds: Double
    public let deltas: [CaptureCounter: UInt64]
    public let ratesPerSecond: [CaptureCounter: Double]

    public init(from earlier: CaptureStatsSnapshot, to later: CaptureStatsSnapshot) throws {
        // One definition of the interval's rules, in the interval's own order; the first
        // fault decides the error this initialiser has always thrown for it.
        if let first = CaptureStatsInterval.faults(from: earlier, to: later).first {
            switch first {
            case .differentSource: throw CaptureStatsError.differentSource
            case .differentSession: throw CaptureStatsError.differentSession
            case .nonFiniteElapsed, .nonIncreasingElapsed: throw CaptureStatsError.nonIncreasingTime
            case .counterRegressed(let key): throw CaptureStatsError.counterRegressed(key)
            case .rateNotFinite: throw CaptureStatsError.invalidTimestamp
            }
        }
        let elapsed = later.monotonicSeconds - earlier.monotonicSeconds
        var deltas: [CaptureCounter: UInt64] = [:]
        var rates: [CaptureCounter: Double] = [:]
        for key in CaptureCounter.allCases where key != .sealResidualPending {
            guard let before = earlier[key], let after = later[key] else { continue }
            let delta = after - before
            deltas[key] = delta
            rates[key] = Double(delta) / elapsed
        }
        elapsedSeconds = elapsed
        self.deltas = deltas
        ratesPerSecond = rates
    }
}
