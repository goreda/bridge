// L2 presenter: telemetry counters mirroring KitDisplayTelemetry semantics
// 1:1 (GorAVMacShell/DisplaySink.swift) so the v1.4 comparison is
// field-for-field, plus presenter-specific counters. r3 (r2 finding 1):
// counters are SESSION-SCOPED - a recreated presenter starts a fresh
// session via beginSession() so no recreate inherits a dead session's
// numbers; lifetimeTotals() accumulates across sessions for the matrix.
// Pure Swift, no AppKit. AUTHORED NEW 2026-10-25, L2 lane.
import Foundation
#if canImport(GorAVPlaybackCore)
import GorAVPlaybackCore
#endif
import GorAVCore

@MainActor public enum MetalPresenterTelemetry {
    /// Same semantics as KitDisplayTelemetry.uploads: frames handed to the GPU.
    public static var uploads = 0
    /// Same semantics as KitDisplayTelemetry.visibleUploads.
    public static var visibleUploads = 0
    /// Same semantics as KitDisplayTelemetry.noPixels.
    public static var noPixels = 0
    /// Same contract as KitDisplayTelemetry.closedByUser: windowShouldClose
    /// records intent (and, r3, synchronously seals the presenter).
    public static var closedByUser = false
    // Presenter-specific receipts:
    public static var resizeEvents = 0
    public static var fullscreenEntries = 0
    public static var fullscreenExits = 0
    /// nextDrawable() returned nil (occluded/minimized); frame counted as
    /// uploaded (GPU work done) but no present happened. Reported, never hidden.
    public static var drawableNilPresents = 0
    /// P31: renderer registration refusals surfaced at the presenter
    /// (sealed/identity/length/domain) - the flat fallback after a
    /// refusal is counted, never silent.
    public static var stereoBindingRefusals = 0
    public static var readbacks = 0
    /// Typed rejections at the presenter boundary (invalid/stale/closed).
    public static var uploadRejections = 0
    /// Queued show/resize work observed AFTER close (seal witness).
    public static var staleWorkAfterClose = 0
    /// Typed seal barrier residuals (r6 finding 1): seal() returned with
    /// admitted frames still uncommitted - surfaced, never hidden.
    public static var sealResidualEvents = 0
    public static var sealResidualPending = 0
    /// Typed geometry-change rejections (r6 finding 2).
    public static var geometryRejections = 0
    /// Window-mode-only controls invoked in embed mode (typed no-ops).
    public static var windowModeNoOps = 0
    /// Sequence-space exhaustion stops (r6 finding 6: never a wrap alias).
    public static var sequenceExhausted = 0
    /// r8 trunk-contract port: ticketed shows consumed through the shared
    /// CancelCommit authority (commitFrame accepted = admission + contents
    /// assignment in ONE critical section).
    public static var ticketedCommits = 0
    /// r8: ticketed shows REFUSED typed - no commit authority bound, the
    /// close fence, or a stale/foreign ticket. Never a default-accept.
    public static var ticketRefusals = 0

    private static var captureStatsSessionID = UUID()

    private static var lifetime = [String: Int]()

    /// Session start (presenter init / recreate): session counters reset,
    /// so a recreate can never contaminate or be contaminated (r2 finding 1).
    public static func beginSession() {
        captureStatsSessionID = UUID()
        accumulate()
        uploads = 0; visibleUploads = 0; noPixels = 0; closedByUser = false
        resizeEvents = 0; fullscreenEntries = 0; fullscreenExits = 0
        drawableNilPresents = 0; readbacks = 0
        uploadRejections = 0; staleWorkAfterClose = 0
        sealResidualEvents = 0; sealResidualPending = 0
        geometryRejections = 0; sequenceExhausted = 0
        windowModeNoOps = 0
        ticketedCommits = 0; ticketRefusals = 0
    }

    /// Matrix-section reset without a new session (kept for the check CLI).
    public static func reset() {
        captureStatsSessionID = UUID()
        uploads = 0; visibleUploads = 0; noPixels = 0; closedByUser = false
        resizeEvents = 0; fullscreenEntries = 0; fullscreenExits = 0
        drawableNilPresents = 0; readbacks = 0
        uploadRejections = 0; staleWorkAfterClose = 0
        sealResidualEvents = 0; sealResidualPending = 0
        geometryRejections = 0; sequenceExhausted = 0
        windowModeNoOps = 0
        ticketedCommits = 0; ticketRefusals = 0
    }

    private static func accumulate() {
        lifetime["uploads", default: 0] += uploads
        lifetime["visibleUploads", default: 0] += visibleUploads
        lifetime["noPixels", default: 0] += noPixels
        lifetime["staleWorkAfterClose", default: 0] += staleWorkAfterClose
    }
    public static func lifetimeTotals() -> [String: Int] {
        var t = lifetime
        t["uploads", default: 0] += uploads
        t["visibleUploads", default: 0] += visibleUploads
        t["noPixels", default: 0] += noPixels
        t["staleWorkAfterClose", default: 0] += staleWorkAfterClose
        return t
    }

    /// Actor-isolated read of the actual presenter counters. Negative/corrupt
    /// producer values are unavailable, never clamped to a fabricated zero.
    /// This is an upload witness, not GPU completion or visible-pixel proof.
    public static func captureStatsSnapshot() throws -> CaptureStatsSnapshot {
        let raw: [CaptureCounter: Int] = [
            .uploads: uploads,
            .visibleUploads: visibleUploads,
            .noPixels: noPixels,
            .resizeEvents: resizeEvents,
            .fullscreenEntries: fullscreenEntries,
            .fullscreenExits: fullscreenExits,
            .drawableNilPresents: drawableNilPresents,
            .readbacks: readbacks,
            .uploadRejections: uploadRejections,
            .staleWorkAfterClose: staleWorkAfterClose,
            .sealResidualEvents: sealResidualEvents,
            .sealResidualPending: sealResidualPending,
            .geometryRejections: geometryRejections,
            .windowModeNoOps: windowModeNoOps,
            .sequenceExhausted: sequenceExhausted,
            .ticketedCommits: ticketedCommits,
            .ticketRefusals: ticketRefusals
        ]
        let measured = raw.reduce(into: [CaptureCounter: UInt64]()) { result, pair in
            if let value = UInt64(exactly: pair.value) { result[pair.key] = value }
        }
        return try CaptureStatsSnapshot(source: .metalPresenter,
            sessionID: captureStatsSessionID,
            monotonicSeconds: ProcessInfo.processInfo.systemUptime,
            counters: measured, closedByUser: closedByUser)
    }

}

/// 1ns-253 v3 (CALLER-video): the presenter's `[gorav] present` line, one per
/// event, through GorAVLogSink only. The line names the event, never a
/// telemetry dump: no timestamp, no counters, no frame content.
public enum MetalPresenterLogEvent: Equatable, Sendable {
    case open(session: UInt64, generation: UInt64)
    case load(drawableWidth: Int, drawableHeight: Int)
    case refuse(reason: String)
    case error(kind: String)
}

public enum MetalPresenterLogLine {
    public static let prefix = "[gorav] present"

    public static func line(for event: MetalPresenterLogEvent) -> String {
        switch event {
        case .open(let session, let generation):
            return "\(prefix) open session=\(session) gen=\(generation)"
        case .load(let drawableWidth, let drawableHeight):
            return "\(prefix) load drawable=\(drawableWidth)x\(drawableHeight)"
        case .refuse(let reason):
            return "\(prefix) refuse reason=\(reason)"
        case .error(let kind):
            return "\(prefix) error kind=\(kind)"
        }
    }

    /// A nil event is a frame with no event: no line. This is how
    /// "never per frame" is enforced by the type rather than by discipline.
    public static func line(for event: MetalPresenterLogEvent?) -> String? {
        guard let event else { return nil }
        // Round 217: name the target by its result type. Both `line(for:)`
        // overloads accept a non-optional event - the optional one by implicit
        // promotion - so an untyped call here is ambiguous, which is the one
        // error v4 hit. A present event's line is a String, so this call reaches
        // the non-optional overload above; the optional overload would only wrap
        // that String in a second Optional.
        let text: String = line(for: event)
        return text
    }

    /// The sink that prints even when no host injects one: GorAVCore's
    /// default sink, a top-level constant in this tree (GorAVLogSink.swift:12).
    public static let defaultSink: GorAVLogSink = gorAVDefaultLogSink

    /// One line per event, through the sink only; a nil sink is silent.
    public static func emit(_ event: MetalPresenterLogEvent, to sink: GorAVLogSink?) {
        guard let sink else { return }
        sink(line(for: event))
    }
}
