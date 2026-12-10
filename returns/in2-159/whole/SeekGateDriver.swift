// SeekGateDriver.swift (in2-139). Pure, Foundation only, Linux-buildable. Runs the frame0 gate loop of one seek
// through SeekTagAdapter + SeekLandingStateMachine and reports one result. Clock, sleep and counter sampling are injected.
// Gate window stays 10 s and the machine compare stays `>=` (in2-37).
import Foundation

public enum SeekGateResult: Equatable, Sendable {
    case presented                  // a frame was shown: caller reads the pump anchor
    case rearmNilAnchor             // RUN5: torn down with frames submitted and none refused: nil-anchor landing
    case failed(reason: String)     // "frame0Timeout", "frame0UnavailableAtTeardown", ...
    case cancelled
}

public struct SeekGateSample: Sendable {
    public var counters: SeekTagAdapter.Counters   // cumulative, as the pump reports them
    public var tornDown: Bool
    public var cancelled: Bool
    public init(counters: SeekTagAdapter.Counters, tornDown: Bool, cancelled: Bool) {
        self.counters = counters; self.tornDown = tornDown; self.cancelled = cancelled
    }
}

public enum SeekGateDriver {
    /// `baseline`: cumulative counters read at seek begin, before the video seek.
    public static func run(seconds: Double,
                           baseline: SeekTagAdapter.Counters,
                           gateWindowSeconds: Double = 10.0,
                           comparison: GatePollComparison = .atLeast,   // in2-145: .atLeast keeps `elapsed >= window`
                           videoOutcome: SeekTagAdapter.VideoOutcome = .committedAndReset,   // in2-159: default = the old fixed feed
                           sample: () async -> SeekGateSample,
                           elapsed: () -> Duration,
                           sleep: () async -> Void) async -> SeekGateResult {
        var adapter = SeekTagAdapter()
        var machine = SeekLandingStateMachine(gateWindowSeconds: gateWindowSeconds, gatePollComparison: comparison)
        let begin = adapter.beginSeek(seconds: seconds, cumulative: baseline)
        _ = machine.advance(begin.event)
        // in2-159: the video leg result enters through the adapter's tagged videoFeed (in2-18 r2.1);
        // committedAndReset feeds .videoCommitted exactly as before, noChange feeds .videoRefused, other feeds nothing.
        if let f = adapter.videoFeed(videoOutcome, capturedTag: begin.tag).feed {
            _ = machine.advance(f.event, taggedGeneration: f.taggedGeneration)
        }
        if case .failed(let reason) = machine.phase { return .failed(reason: reason) }
        // videoRefused: the machine went back to idle with the producer resumed intact, so there is no gate to run.
        if case .idle = machine.phase { return .failed(reason: "videoRefused") }
        while true {
            let s = await sample()
            let e = SeekTagAdapter.elapsedSeconds(elapsed())
            let r: SeekTagAdapter.Result
            if s.tornDown {
                r = adapter.teardown(cumulative: s.counters, elapsedSeconds: e)
            } else {
                r = adapter.poll(cumulative: s.counters, cancelled: s.cancelled, elapsedSeconds: e, capturedTag: begin.tag)
            }
            if let f = r.feed { _ = machine.advance(f.event, taggedGeneration: f.taggedGeneration) }
            switch machine.phase {
            case .awaitingAudioLanding: return .presented
            case .rearmedLanding: return .rearmNilAnchor
            case .failed(let reason): return s.cancelled ? .cancelled : .failed(reason: reason)
            default: break
            }
            await sleep()
        }
    }
}
