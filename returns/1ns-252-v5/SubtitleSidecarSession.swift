import Foundation
import GorAVCore

public enum SubtitleSidecarRefusal: Error, Equatable, Sendable {
    case closed, unsupportedSource, sourceUnavailable, notDiscovered, unsupportedASS
    case unreadable, malformed, staleCompletion, invalidDelay
}
public enum SubtitleSidecarSelection: Equatable, Sendable {
    case selected(path: String, slot: SubtitleController.Slot)
    case noExactSidecar
    case refused(SubtitleSidecarRefusal)
}

/// The actual portable selection/clock producer owner. No remote discovery,
/// network I/O, language ranking or guessed tagged default. The host delivers
/// emit synchronously to its render consumer. All completions recheck source
/// revision and per-slot request ticket before changing selection or cues.
@MainActor
public final class SubtitleSidecarSession {
    public typealias Loader = @Sendable (String) async throws -> SubtitleTrack.Track
    public let session: UInt64
    public private(set) var sourcePath: String?
    public private(set) var candidates: [SubtitleAutoLoad.Candidate] = []
    public private(set) var controller = SubtitleController()
    public var generation: UInt64 { producer.generation }
    private var producer: SubtitleCueProducer
    // 199r-03: cancellation lifetime owned by SubtitleLoadLedger, 1:1 with the
    // previous ad-hoc sourceRevision/per-slot ticket pair (SubtitleSidecarPlan.swift).
    private var loadLedger = SubtitleLoadLedger()
    private var closed: Bool { loadLedger.closed }
    private var filmTime: Double?
    /// Embedded cues currently shown, so the clock side can clear them at their end time.
    private var embeddedActive: [SubtitleController.Slot: (identity: SubtitleController.CueIdentity, cue: SubtitleCue)] = [:]
    private let emit: (SubtitleCueBatch) -> Void
    /// 1ns-252 v4: the module's own [gorav] subtitles line, one per event,
    /// through GorAVLogSink only. Defaults to the module's defaultSink, which
    /// is GorAVCore's printing default sink, so the channel prints without
    /// any host injection; a host that wants quiet or a test that wants to
    /// capture replaces it.
    public var logSink: GorAVLogSink = SubtitleLogLine.defaultSink
    private let loader: Loader

    public init(session: UInt64, emit: @escaping (SubtitleCueBatch) -> Void,
                loader: @escaping Loader = { path in
                    try await Task.detached(priority: .utility) { try SubtitleTrack.load(path: path) }.value
                }) {
        self.session = session; self.emit = emit; self.loader = loader
        producer = SubtitleCueProducer(session: session)
        // Event: session open. Never per batch, never per cue.
        log(.open(session: session, generation: producer.generation))
    }

    /// The single seam every event line goes through; no print in this module.
    private func log(_ event: SubtitleLogEvent) { SubtitleLogLine.emit(event, to: logSink) }
    /// Always clears the previous source before admission, including a refused
    /// remote replacement. A missing video is distinct from a valid source with
    /// no sidecars. Source paths and candidate paths are canonical local paths.
    @discardableResult
    public func replaceSource(path: String) -> SubtitleSidecarRefusal? {
        guard !closed else { return .closed }
        invalidateLoads(); clearGeneration(); controller = SubtitleController()
        filmTime = nil; sourcePath = nil; candidates = []
        guard path.hasPrefix("/"), !path.contains("://") else { return .unsupportedSource }
        let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        var directory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &directory), !directory.boolValue else { return .sourceUnavailable }
        sourcePath = url.path
        let parent = url.deletingLastPathComponent().path
        candidates = SubtitleAutoLoad.discover(forVideoPath: url.path).filter { candidate in
            let canonical = URL(fileURLWithPath: candidate.path).standardizedFileURL.resolvingSymlinksInPath()
            var isDirectory: ObjCBool = false
            return canonical.deletingLastPathComponent().path == parent
                && FileManager.default.fileExists(atPath: canonical.path, isDirectory: &isDirectory) && !isDirectory.boolValue
        }.map { SubtitleAutoLoad.Candidate(path: URL(fileURLWithPath: $0.path).standardizedFileURL.resolvingSymlinksInPath().path,
                                          tag: $0.tag, format: $0.format) }
        return nil
    }
    /// Exact SRT only. Tagged files are never selected without an explicit choice.
    public func loadExactPrimary() async -> SubtitleSidecarSelection {
        guard !closed else { log(.refuse(slot: .primary, reason: "closed")); return .refused(.closed) }
        guard sourcePath != nil else { log(.refuse(slot: .primary, reason: "sourceUnavailable")); return .refused(.sourceUnavailable) }
        if let exact = candidates.first(where: { $0.tag == nil && $0.format == "srt" }) {
            return await select(path: exact.path, slot: .primary)
        }
        if candidates.contains(where: { $0.tag == nil && $0.format == "ass" }) { log(.refuse(slot: .primary, reason: "unsupportedASS")); return .refused(.unsupportedASS) }
        return .noExactSidecar
    }
    public func select(path: String, slot: SubtitleController.Slot) async -> SubtitleSidecarSelection {
        guard !closed else { log(.refuse(slot: slot, reason: "closed")); return .refused(.closed) }
        guard sourcePath != nil, let candidate = candidates.first(where: { $0.path == path }) else { log(.refuse(slot: slot, reason: "notDiscovered")); return .refused(.notDiscovered) }
        guard candidate.format == "srt" else { log(.refuse(slot: slot, reason: "unsupportedASS")); return .refused(.unsupportedASS) }
        guard let lease = loadLedger.issue(Self.leaseSlot(slot)) else { log(.refuse(slot: slot, reason: "closed")); return .refused(.closed) }
        let track: SubtitleTrack.Track
        do { track = try await loader(candidate.path) }
        catch {
            guard loadLedger.honors(lease) else { log(.refuse(slot: slot, reason: "staleCompletion")); return .refused(.staleCompletion) }
            if Task.isCancelled { log(.refuse(slot: slot, reason: "staleCompletion")); return .refused(.staleCompletion) }
            if case SubtitleTrack.LoadError.unreadable = error { log(.error(slot: slot, kind: "unreadable")); return .refused(.unreadable) }
            log(.error(slot: slot, kind: "malformed"))
            return .refused(.malformed)
        }
        guard !Task.isCancelled, loadLedger.honors(lease) else { log(.refuse(slot: slot, reason: "staleCompletion")); return .refused(.staleCompletion) }
        guard track.format == "srt", track.styles.isEmpty, track.unsupportedOverrides.isEmpty,
              track.skippedStyles.isEmpty else { log(.refuse(slot: slot, reason: "unsupportedASS")); return .refused(.unsupportedASS) }
        clearGeneration()
        if slot == .primary { controller.selectPrimary(track) } else { controller.selectSecondary(track) }
        // Events: the load completed for the slot, then the selection itself.
        // The selector is the closed SubtitleLogSelector token, never user
        // text: a tag is the raw filename substring after "<base>." and a
        // basename is arbitrary, so neither the tag value nor the file name
        // can reach the log. This path is a completed sidecar selection, so
        // the token is .sidecar; the formatter has no String selector
        // parameter to receive free text with (v5).
        log(.load(slot: slot, cues: track.cues.count))
        log(.select(slot: slot, selector: .sidecar))
        sampleLastTime()
        return .selected(path: candidate.path, slot: slot)
    }
    @discardableResult
    public func setDelay(_ seconds: Double, slot: SubtitleController.Slot) -> SubtitleSidecarRefusal? {
        guard !closed else { return .closed }
        guard seconds.isFinite else { return .invalidDelay }
        controller.setDelay(seconds, slot: slot); clearGeneration(); sampleLastTime(); return nil
    }
    public func setVisible(_ visible: Bool, slot: SubtitleController.Slot) {
        guard !closed else { return }
        controller.setVisible(visible, slot: slot); clearGeneration(); sampleLastTime()
    }
    /// Same semantics as SubtitleController.reset: keep primary; remove secondary,
    /// zero delay and restore visibility. Invalidates pre-reset async loads.
    public func reset() {
        guard !closed else { return }
        invalidateLoads(); clearGeneration(); controller.reset(); sampleLastTime()
    }
    /// Explicit external controller replacement shares the same source/async fence.
    @discardableResult
    public func setController(_ value: SubtitleController) -> Bool {
        guard !closed, sourcePath != nil else { return false }
        for track in [value.primary, value.secondary].compactMap({ $0 }) {
            guard track.format == "srt", track.styles.isEmpty,
                  track.unsupportedOverrides.isEmpty, track.skippedStyles.isEmpty else { return false }
        }
        invalidateLoads(); clearGeneration(); controller = value; sampleLastTime(); return true
    }
    public func sample(session: UInt64, generation: UInt64, filmTime: Double) {
        guard !closed, sourcePath != nil || !embeddedActive.isEmpty, session == self.session,
              generation == producer.generation, filmTime.isFinite else { return }
        self.filmTime = filmTime
        expireEmbedded(at: filmTime)
        if sourcePath != nil { sampleLastTime() }
    }
    public func seekBegan() {
        guard !closed else { return }
        invalidateLoads(); clearGeneration(); filmTime = nil
    }
    /// route embedded-subtitle cue events (EmbeddedCueSession, from the demux tap)
    /// into this session's own emit path. Nothing is routed after close.
    public func routeEmbedded(_ events: [CueOutputEvent]) {
        guard let batch = producer.embedded(events) else { return }
        for e in events {
            switch e {
            case .appeared(let slot, let identity, let cue): embeddedActive[slot] = (identity, cue)
            case .disappeared(let slot, let identity):
                if embeddedActive[slot]?.identity == identity { embeddedActive[slot] = nil }
            }
        }
        emit(batch)
    }
    /// Clock-side clear. A cue whose end time is at or before filmTime disappears; the packet
    /// path never emits .disappeared itself.
    private func expireEmbedded(at filmTime: Double) {
        let due = embeddedActive.filter { $0.value.cue.endSeconds <= filmTime }
        guard !due.isEmpty else { return }
        let slots: [SubtitleController.Slot] = [.primary, .secondary]
        let events: [CueOutputEvent] = slots.compactMap { s in
            due[s].map { CueOutputEvent.disappeared(slot: s, identity: $0.identity) }
        }
        for k in due.keys { embeddedActive[k] = nil }
        if let batch = producer.embedded(events) { emit(batch) }
    }
    /// Same entry as routeEmbedded, for callers that hold the host-facing name.
    public func applyEmbedded(_ events: [CueOutputEvent]) { routeEmbedded(events) }
    public func close() {
        guard !closed else { return }
        loadLedger.close(); sourcePath = nil; candidates = []; filmTime = nil
        controller = SubtitleController()
        if let batch = producer.close() { emit(batch) }
    }
    private func sampleLastTime() {
        guard let filmTime, let batch = producer.sample(session: session, generation: producer.generation,
                                                       filmTime: filmTime, controller: controller) else { return }
        emit(batch)
    }
    private func clearGeneration() { embeddedActive.removeAll(); if let batch = producer.advance() { emit(batch) } }
    private func invalidateLoads() { loadLedger.invalidateAll() }
    private static func leaseSlot(_ slot: SubtitleController.Slot) -> SubtitleSidecarSlot {
        slot == .primary ? .primary : .secondary
    }
}
