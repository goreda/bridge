import Foundation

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
    /// The whole answer of the last discovery: what was found, what was skipped and why, or the
    /// reason the sidecar directory could not be listed. `candidates` is this answer's candidate
    /// list; an unreadable directory and a directory with no sidecars are different answers here.
    public private(set) var discovery: SubtitleAutoLoad.Discovery = .listed(candidates: [], skipped: [])
    public private(set) var controller = SubtitleController()
    public var generation: UInt64 { producer.generation }
    /// What this session's cue samples did: the refusals the producer names, counted where the
    /// fault happens. A frozen film clock or a stale generation now reads as a count here instead
    /// of as silence; the output's own two counters cannot see either fault (see CueSampleCounters).
    public var cueSampleCounters: SubtitleCueProducer.CueSampleCounters { producer.sampleCounters }
    private var producer: SubtitleCueProducer
    // 199r-03: cancellation lifetime owned by SubtitleLoadLedger, 1:1 with the
    // previous ad-hoc sourceRevision/per-slot ticket pair (SubtitleSidecarPlan.swift).
    private var loadLedger = SubtitleLoadLedger()
    private var closed: Bool { loadLedger.closed }
    private var filmTime: Double?
    /// Embedded cues currently shown, so the clock side can clear them at their end time.
    private var embeddedActive: [SubtitleController.Slot: (identity: SubtitleController.CueIdentity, cue: SubtitleCue)] = [:]
    private let emit: (SubtitleCueBatch) -> Void
    private let loader: Loader

    public init(session: UInt64, emit: @escaping (SubtitleCueBatch) -> Void,
                loader: @escaping Loader = { path in
                    try await Task.detached(priority: .utility) { try SubtitleTrack.load(path: path) }.value
                }) {
        self.session = session; self.emit = emit; self.loader = loader
        producer = SubtitleCueProducer(session: session)
    }
    /// Always clears the previous source before admission, including a refused
    /// remote replacement. A missing video is distinct from a valid source with
    /// no sidecars. Source paths and candidate paths are canonical local paths.
    @discardableResult
    public func replaceSource(path: String) -> SubtitleSidecarRefusal? {
        guard !closed else { return .closed }
        invalidateLoads(); clearGeneration(); controller = SubtitleController()
        filmTime = nil; sourcePath = nil; candidates = []
        discovery = .listed(candidates: [], skipped: [])
        guard path.hasPrefix("/"), !path.contains("://") else { return .unsupportedSource }
        let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
        var directory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &directory), !directory.boolValue else { return .sourceUnavailable }
        sourcePath = url.path
        let parent = url.deletingLastPathComponent().path
        discovery = SubtitleAutoLoad.discoverOutcome(forVideoPath: url.path)
        candidates = discovery.candidates.filter { candidate in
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
        guard !closed else { return .refused(.closed) }
        guard sourcePath != nil else { return .refused(.sourceUnavailable) }
        // A directory that could not be listed is not a video without sidecars. The fact stays a
        // fact only when discovery actually read the directory.
        if case .refused(.directoryUnreadable) = discovery { return .refused(.unreadable) }
        if let exact = candidates.first(where: { $0.tag == nil && $0.format == "srt" }) {
            return await select(path: exact.path, slot: .primary)
        }
        if candidates.contains(where: { $0.tag == nil && $0.format == "ass" }) { return .refused(.unsupportedASS) }
        return .noExactSidecar
    }
    public func select(path: String, slot: SubtitleController.Slot) async -> SubtitleSidecarSelection {
        guard !closed else { return .refused(.closed) }
        guard sourcePath != nil else { return .refused(.notDiscovered) }
        guard let candidate = candidates.first(where: { $0.path == path }) else {
            if case .refused(.directoryUnreadable) = discovery { return .refused(.unreadable) }
            return .refused(.notDiscovered)
        }
        guard candidate.format == "srt" else { return .refused(.unsupportedASS) }
        guard let lease = loadLedger.issue(Self.leaseSlot(slot)) else { return .refused(.closed) }
        let track: SubtitleTrack.Track
        do { track = try await loader(candidate.path) }
        catch {
            guard loadLedger.honors(lease) else { return .refused(.staleCompletion) }
            if Task.isCancelled { return .refused(.staleCompletion) }
            if case SubtitleTrack.LoadError.unreadable = error { return .refused(.unreadable) }
            return .refused(.malformed)
        }
        guard !Task.isCancelled, loadLedger.honors(lease) else { return .refused(.staleCompletion) }
        guard track.format == "srt", track.styles.isEmpty, track.unsupportedOverrides.isEmpty,
              track.skippedStyles.isEmpty else { return .refused(.unsupportedASS) }
        clearGeneration()
        if slot == .primary { controller.selectPrimary(track) } else { controller.selectSecondary(track) }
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
        guard !closed, session == self.session, filmTime.isFinite,
              generation == producer.generation else { return }
        // The clock is this session's own finite clock at the current generation, so it is
        // remembered BEFORE anything is loaded: a subtitle selected while the clock is not
        // advancing then renders at the clock the host already gave us, instead of waiting for the
        // next accepted sample. Nothing else about the sample changes - a session with nothing
        // loaded still samples nothing, and the emit path is the same one.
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
