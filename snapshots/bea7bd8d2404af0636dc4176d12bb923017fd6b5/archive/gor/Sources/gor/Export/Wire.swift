// Export/Wire.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportWireEmitter.swift, ExportWireObserver.swift, ExportWireOrdinal.swift, ExportWireOutboxCore.swift, ExportStartContract.swift, ExportSourcePtsPlan.swift.
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
import GorAVCore

// MARK: - ExportWireEmitter.swift
// Player/ExportWireEmitter.swift
// Builds the host-to-scripts export wire messages (reset, per-frame request) as mpv script-message commands and hands each to a non-blocking enqueue.
// Uses: ExportWireOrdinal, ExportRunValidation
// Engine: none

/// NOT built: the source contract's real request clock progression / max frame step is not checked here (it cannot be checked from one request); an unsupported step surfaces only as the scripts' typed photon-export-fail.
/// ENQUEUE-ONLY contract: `enqueue` must only queue the line for the writer. It must not wait for a reply, must not call back into the lease box synchronously, and must not do
/// blocking socket I/O: the lease source calls it while holding its condition lock. The real binding is the persistent connection's outbox core (admission-only; the drain runs
/// in a separate owner turn in MPVCommand.swift); that binding is composition work and NOT wired here. A Bool true means "queued", never "delivered", never "accepted by the scripts".
/// A blocking enqueue is a contract violation, not a supported mode.
public struct ExportWireEmitter {
    public enum Refusal: Error, Equatable { case invalidEpoch, invalidTime, invalidOrdinal, notQueued }
    public let enqueue: (String) -> Bool
    public init(enqueue: @escaping (String) -> Bool) { self.enqueue = enqueue }

    static func line(_ parts: [String]) -> String {
        let items = parts.map { p in "\"" + p + "\"" }.joined(separator: ",")   // every part is canonical decimal or a fixed message name: nothing needs escaping
        return "{\"command\":[\"script-message\"," + items + "]}"
    }
    private func time(_ v: Int64) throws -> String {
        guard v.magnitude <= UInt64(ExportRunValidation.safeIntMax) else { throw Refusal.invalidTime }
        return String(v)
    }
    /// photon-export-reset <epoch> <pts_us> <origin_us> (photon-common.lua L347): epoch >= 1 safe integer; the pts - origin difference must itself stay a safe integer.
    public func reset(epoch: Int64, ptsUs: Int64, originUs: Int64) throws {
        guard ExportRunValidation.validEpoch(epoch) else { throw Refusal.invalidEpoch }
        let p = try time(ptsUs), o = try time(originUs)
        let d = ptsUs.subtractingReportingOverflow(originUs)
        guard !d.overflow, d.partialValue.magnitude <= UInt64(ExportRunValidation.safeIntMax) else { throw Refusal.invalidTime }
        guard enqueue(Self.line(["photon-export-reset", String(epoch), p, o])) else { throw Refusal.notQueued }
    }
    /// photon-export-req <epoch> <ordinal> <pts_us> <origin_us>: the ordinal on the wire is the feed ordinal + 1 (first legal wire request is 1). Returns the wire ordinal that was queued.
    @discardableResult
    public func request(epoch: Int64, feedOrdinal: Int, ptsUs: Int64, originUs: Int64) throws -> Int {
        guard ExportRunValidation.validEpoch(epoch) else { throw Refusal.invalidEpoch }
        guard let w = ExportWireOrdinal.wire(forFeed: feedOrdinal) else { throw Refusal.invalidOrdinal }
        let p = try time(ptsUs), o = try time(originUs)
        // Same overflow-safe pts - origin guard as reset(): the Lua side consumes the ordinal first and may then reject an unsafe difference, which would poison the epoch. Refused BEFORE enqueue.
        let d = ptsUs.subtractingReportingOverflow(originUs)
        guard !d.overflow, d.partialValue.magnitude <= UInt64(ExportRunValidation.safeIntMax) else { throw Refusal.invalidTime }
        guard enqueue(Self.line(["photon-export-req", String(epoch), String(w), p, o])) else { throw Refusal.notQueued }
        return w
    }
}

// MARK: - ExportWireObserver.swift
// Player/ExportWireObserver.swift
// Parses the photon export reset/ready/fail script-messages and load/receipt changes into source-labelled events for the run lease box.
// Uses: ExportRunLeaseBox, ExportEventSource, ExportAcceptedIdentity
// Engine: mpv

/// The owner queue's accepted load state, read where the message is READ (inline on the owner queue, never from another thread's later view).
/// connectionEpoch is bumped by the owner on every file-loaded, purge and reconnect.
public struct ExportOwnerSnapshot: Equatable {
    public var session: String, opening: UInt64, path: String, receiptRunId: String?, connectionEpoch: UInt64
    public init(session: String, opening: UInt64, path: String, receiptRunId: String?, connectionEpoch: UInt64) {
        self.session = session; self.opening = opening; self.path = path; self.receiptRunId = receiptRunId; self.connectionEpoch = connectionEpoch
    }
}

/// All entry points run on the owner (connection) queue. The label is captured from `ownerSnapshot()` at the moment a message is read and applied in the same
/// turn: an unlabelled wire message is NEVER stamped with a later "current" identity, and a message with no owner snapshot is dropped and counted.
/// Wire layout (photon-common.lua, 46017ec7): reset <epoch> <pts_us> <origin_us>; ready <epoch> <script>; ack <epoch> <ordinal> <script> (ignored here);
/// fail <epoch> <ordinal> <script> <why>. None carries a run id or pin.
public final class ExportWireObserver {
    public let box: ExportRunLeaseBox
    private let lock = NSLock()
    private var owner: (() -> ExportOwnerSnapshot?)?
    private var loadSerial = 0
    public private(set) var dropped = 0, ignoredAcks = 0
    public init(box: ExportRunLeaseBox, ownerSnapshot: (() -> ExportOwnerSnapshot?)? = nil) { self.box = box; self.owner = ownerSnapshot }
    public func bindOwner(_ f: @escaping () -> ExportOwnerSnapshot?) { lock.lock(); owner = f; lock.unlock() }
    private func snap() -> ExportOwnerSnapshot? { lock.lock(); let o = owner; lock.unlock(); return o?() }
    private func src(_ s: ExportOwnerSnapshot) -> ExportEventSource { ExportEventSource(session: s.session, opening: s.opening, connectionEpoch: s.connectionEpoch, runId: nil) }

    /// Fired after every purge/unload application (start-file AND reconnect): the composition binds it to the frame settlement tracker's abandon, so a purge
    /// can never leave a pending frame request to be completed by a late callback (purge/cancel are bound to abandon).
    public var onPurge: (() -> Void)?
    /// Owner purge (start-file, reconnect): any prepared or pending run is invalid, and any pending frame request is abandoned through onPurge.
    public func noteUnloaded() { box.apply(.unloaded); onPurge?() }
    /// The host emitted photon-export-reset for the pending request, recorded where it is sent on the owner queue (a hub echo is not required and not trusted).
    public func noteResetIssued(epoch: Int64) {
        guard let s = snap() else { dropped += 1; return }
        box.markResetIssued(epoch: epoch, source: src(s))
    }
    /// The live owner state (accepted load, connection epoch, accepted receipt run id), read inline on the owner queue; nil when the owner holds no accepted load.
    /// Bound by the composition to ExportFrameSettlement.noteAck; nil = acks are counted and ignored.
    public var onAck: ((Int64, Int, String) -> Void)?
    public var onFail: ((Int64, Int, String) -> Void)?
    public func currentOwner() -> ExportOwnerSnapshot? { snap() }
    /// The label a request is issued under: captured now, on the owner queue.
    public func requestOrigin() -> ExportEventSource? { snap().map(src) }
    /// Sessions this observer has seen in its lifetime, kept only to avoid re-consuming a launch voucher on repeat loads of one session. An UNSEEN session
    /// is never freshness evidence by itself (a controller attaching to an already running mpv has not seen its session either): only a session the
    /// exclusive issuer vouched for (box.noteVerifiedLaunch, recorded by the real launch path) establishes the fresh-lifecycle basis, once, at its first load.
    private var seenSessions = Set<String>()
    /// Vouched sessions whose first OBSERVED load was not the session's first load (opening != 1): the voucher was consumed but no basis was
    /// established (a late observer cannot establish first-load trust). Counted, never silent.
    public private(set) var refusedLaunches = 0
    /// file-loaded, after the owner has advanced its own state.
    public func noteLoaded() {
        guard let s = snap() else { box.apply(.unloaded); dropped += 1; return }
        loadSerial += 1
        if !seenSessions.contains(s.session) {
            seenSessions.insert(s.session)
            box.beginNewLifetime(session: s.session)   // a session this observer has not seen: if the box tracks another session, its coverage/basis belonged to another process and is dropped
            if box.consumeVerifiedLaunch(session: s.session) {   // the launch owner vouched for this exact session
                if s.opening == 1 {   // only the session's FIRST load establishes the fresh-lifecycle basis (a late observer at opening 2 does not)
                    box.establishFreshLifecycleWatermark(origin: src(s))
                } else { refusedLaunches += 1 }
            }
        }
        box.apply(.fileLoaded(path: s.path, generation: loadSerial, connectionEpoch: s.connectionEpoch, pathObservation: nil, accepted: ExportAcceptedIdentity(session: s.session, opening: s.opening, path: s.path), receiptRunId: s.receiptRunId))
    }
    /// The owner accepted an epoch-bound load receipt.
    public func noteReceipt() {
        guard let s = snap(), let r = s.receiptRunId else { dropped += 1; return }
        // After a reconnect purge the box has no load (reconnect emits no file-loaded): establish it from the owner snapshot first.
        if box.observedConnectionEpoch() != s.connectionEpoch { noteLoaded() }
        box.apply(.runIdObserved(r, source: src(s)))
    }
    /// The verified look capture's pin for the current run (from the snapshot envelope, not the wire). Source is captured by the caller at capture time.
    public func notePin(_ pin: String, runId: String, capturedAt s: ExportOwnerSnapshot) {
        box.apply(.lookPin(pin, source: ExportEventSource(session: s.session, opening: s.opening, connectionEpoch: s.connectionEpoch, runId: runId)))
    }

    /// Canonical decimal safe integer only (the scripts never accept anything else).
    static func safeInt(_ t: String) -> Int64? {
        guard !t.isEmpty, t.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }), t == "0" || t.first != "0", let v = Int64(t), v <= ExportRunValidation.safeIntMax else { return nil }
        return v
    }
    /// A signed safe integer (pts and origin may be negative on the Lua side). Canonical decimal only: a deliberately narrow host form, NOT a claim about
    /// everything Lua tonumber accepts.
    static func signedSafeInt(_ t: String) -> Int64? {
        if t.hasPrefix("-") { guard t != "-0", let m = safeInt(String(t.dropFirst())) else { return nil }; return -m }
        return safeInt(t)
    }
    public func handle(args: [String]) {
        guard let name = args.first else { return }
        switch name {
        case "photon-export-reset":
            guard args.count == 4, let e = Self.safeInt(args[1]), e >= 1, let pts = Self.signedSafeInt(args[2]), let org = Self.signedSafeInt(args[3]),
                  !pts.subtractingReportingOverflow(org).overflow, abs(pts &- org) <= ExportRunValidation.safeIntMax, let s = snap() else { dropped += 1; return }
            box.apply(.resetObserved(e, source: src(s)))
        case "photon-export-ready":
            guard args.count == 3, let e = Self.safeInt(args[1]), !args[2].isEmpty, let s = snap() else { dropped += 1; return }
            box.apply(.ready(epoch: e, script: args[2], source: src(s)))
        case "photon-export-fail":
            guard args.count == 5, let e = Self.safeInt(args[1]), let o = Self.safeInt(args[2]), !args[3].isEmpty, let s = snap() else { dropped += 1; return }
            box.apply(.exportFail(epoch: e, ordinal: o, script: args[3], source: src(s)))
            onFail?(e, Int(o), args[3])   // the same valid FAIL also reaches the per-request tracker (in addition to the prepare invalidation above)
        case "photon-export-ack":
            // per-request settlement: never readiness. Forwarded to the settlement tracker when one is bound; otherwise counted and ignored.
            guard args.count == 4, let e = Self.safeInt(args[1]), let o = Self.safeInt(args[2]), !args[3].isEmpty, let sink = onAck else { ignoredAcks += 1; return }
            sink(e, Int(o), args[3])
        default: break
        }
    }
}

// MARK: - ExportWireOrdinal.swift
// Player/ExportWireOrdinal.swift
// Maps the export feed's zero-based frame ordinal to the Lua wire request ordinal (first legal wire request is 1) with overflow checks.
// Uses: ExportRunValidation
// Engine: none

/// The feed ordinal i = 0..N-1 and the Lua wire request ordinal i+1 are two roles that are never mixed: the Lua side rejects ordinal <= its current value and requires current+1,
/// so after a reset (wire ordinal 0 = no request accepted in that epoch, never settlement evidence) the first legal request is 1. ACK and chain seal must match the WIRE ordinal.
/// The feed keeps its own zero-based numbering; the Lua numbering is not changed to suit it, and the renderer sequence is never reused as either.
enum ExportWireOrdinal {
    static func wire(forFeed i: Int) -> Int? {
        guard i >= 0, i < Int(ExportRunValidation.safeIntMax) else { return nil }
        return i + 1
    }
    static func feed(forWire w: Int) -> Int? {
        guard w >= 1, w <= Int(ExportRunValidation.safeIntMax) else { return nil }
        return w - 1
    }
}

// MARK: - ExportWireOutboxCore.swift
// Sources/gor/Engine/ExportWireOutboxCore.swift
// The export outbox state machine: bounded synchronous admission (reservation ONLY: no socket I/O and no synchronous callbacks from enqueue),
// caller-minted immutable entry identity validated against the current connection+load scope, byte-offset writes with bounded EINTR continue,
// EAGAIN/peer-error terminal typed cancel with zero replay, typed purge on disconnect/stop/run-invalidation, and a bounded per-turn drain budget.
// Transport ownership lives here (Engine); the wire policy types it consumes stay in Player. PersistentEventConnection drives this with the real
// nonblocking socket (composition work); tests drive it with a scripted transport.
// Uses: ExportWireWriteFailure. Engine: none (no Darwin imports: the transport closure carries the socket).

/// One write attempt against the live socket: the bytes accepted (0..<count = short write) or a typed failure. The caller maps its socket call + errno onto this.
public enum ExportWireWriteFailure: Error, Equatable { case interrupted, wouldBlock, peerClosed }

/// The export outbox. Confinement: every call runs on the caller's ONE serial owner context (no internal locking by design); the audit names that
/// serial confinement, not a lock.
///
/// Contracts this type keeps (source of truth: this file):
/// - enqueue performs admission ONLY: reserve the slot, validate the immutable tag, return. It never touches the transport and never invokes a
///   callback: callers (the wire emitter's enqueue closure) run under the lease adapter's condition lock, where I/O and callbacks deadlock.
///   Refusals are recorded as deferred terminals and delivered by deliverTerminals()/drain() in a separate owner turn.
/// - Ordinary control lines (runId == nil) are connection-scoped: their own admission lane (maxPendingOrdinary) and they survive noteLoad,
///   restoring the pre-outbox direct-write reliability for registrations/resets. Run-scoped (export) entries keep the load-scoped purge.
/// - drain is the only writer: one socket, one serialized write cursor; a partial line is finished or killed before any other line is attempted.
///   Every write result is range-validated (0, negative and over-remaining counts are terminal, never loops or silent corruption), EINTR is
///   retried in place with a bound, and one drain call has a hard work/time budget: it yields with entries still pending instead of occupying
///   the owner unboundedly (the owner re-schedules).
/// - Terminal state is fully established BEFORE any callback fires (entry removed, socketDead latched), and every callback re-checks the
///   drain generation: a reentrant cancel/setTransport from a callback invalidates the in-flight drain instead of double-removing.
public final class ExportWireOutboxCore {
    /// One queued export line with its immutable identity. A line is never carried across a reconnect: setTransport cancels everything pending, typed.
    public struct Entry: Equatable {
        public let connectionEpoch: UInt64
        public let loadSession: String
        public let loadOpening: UInt64
        public let runId: String?
        public let attempt: UInt64?
        public let line: String
        public init(connectionEpoch: UInt64, loadSession: String, loadOpening: UInt64, runId: String?, attempt: UInt64?, line: String) {
            self.connectionEpoch = connectionEpoch; self.loadSession = loadSession; self.loadOpening = loadOpening
            self.runId = runId; self.attempt = attempt; self.line = line
        }
    }
    /// The scope an entry's tag is validated against at admission: the live connection generation AND the load it belongs to. A stale
    /// connection or a stale load refuses fail-closed. run/attempt identity is carried for typed terminals and run invalidation; the
    /// run's validity itself is the settlement tracker's (an already-sent line's cancellation is the run invalidation upstream, never an un-send).
    public private(set) var connectionEpoch: UInt64
    public private(set) var loadSession: String
    public private(set) var loadOpening: UInt64
    public let maxPending: Int
    /// Admission bound for ORDINARY control lines (runId == nil: observe registrations, resets, fences).
    /// These are connection-scoped; the export bound (maxPending) starving them to a silent drop cost the
    /// crop/fit path its observe registrations (regression vs the pre-outbox direct writes, which were
    /// unbounded FIFO on the owner queue). Total pending stays bounded: maxPending + maxPendingOrdinary.
    public let maxPendingOrdinary: Int
    /// One drain call's hard budget: it stops after this many bytes OR this much owner time, whichever first — checked after EVERY write,
    /// including mid-entry: a single huge line cannot occupy the turn. A partially written entry keeps its byte cursor across the yield
    /// (firstOffset) and resumes exactly there on the next turn; no bytes are re-sent.
    public let maxDrainBytes: Int
    public let maxDrainSeconds: TimeInterval
    /// Consecutive EINTR retries tolerated on one write call before the entry dies typed (EINTR continue is bounded, never a loop).
    public let maxInterrupts: Int
    /// Admission bound on one line's wire size: a bigger line is refused fail-closed (typed "line-too-large", deferred) instead of
    /// monopolizing the drain budget.
    public let maxLineBytes: Int
    private var transport: ([UInt8]) -> Result<Int, ExportWireWriteFailure>
    private var pending = [Entry]()
    /// The persistent write cursor of pending.first: survives a budget yield mid-entry, reset when an entry completes or dies.
    private var firstOffset = 0
    /// Refused entries whose typed terminal has not been delivered yet (enqueue never fires callbacks). BOUNDED (maxPending): a refusal
    /// storm cannot grow memory unboundedly; overflows are dropped and counted (the caller already holds the synchronous false).
    private var deferredTerminals = [(Entry, String)]() { didSet { peakPendingTerminalCount = max(peakPendingTerminalCount, deferredTerminals.count) } }
    /// TEST SEAMS (internal, observation only): retained deferred-terminal storage now / at its peak.
    var pendingTerminalCount: Int { deferredTerminals.count }
    private(set) var peakPendingTerminalCount = 0
    public private(set) var droppedTerminals = 0
    private var overflowPendingCount = 0
    private var overflowEntry: Entry?
    /// Latched when a drain kills the socket: later entries admit (bounded) and wait for the caller's teardown/setTransport instead of writing
    /// into a dead socket one funeral at a time. Cleared only by setTransport (a genuinely new connection).
    private var socketDead = false
    /// Reentry guard: a callback fired by drain reentering drain is a no-op; mutating calls (cancelAll/setTransport/dropRun) bump `generation`,
    /// which the in-flight drain checks after every callback before touching the list again.
    private var draining = false
    private var generation: UInt64 = 0
    /// EVERY entry that will never be (fully) written gets exactly one typed terminal result here: overflow or stale scope at admission (deferred),
    /// partial-write@<offset> / write-failed / write-invalid mid-line, run invalidation, or the disconnect/stop purge reason.
    public var onTerminal: ((Entry, String) -> Void)?
    /// The socket died mid-line (wouldBlock, invalid progress or peer error after the entry began): the caller tears the connection down and
    /// reconnects. Fired AFTER the entry's own terminal was recorded and socketDead latched; the core never replays the line on the next transport.
    public var onDead: (() -> Void)?
    public private(set) var completed = 0
    /// Number of entries still queued (observation; the owner uses it to decide whether to re-schedule a drain after a budgeted yield).
    public var pendingCount: Int { pending.count }
    public init(epoch: UInt64, loadSession: String = "", loadOpening: UInt64 = 0, maxPending: Int = 64,
                maxPendingOrdinary: Int = 256,
                maxDrainBytes: Int = 65536, maxDrainSeconds: TimeInterval = 0.02, maxInterrupts: Int = 8, maxLineBytes: Int = 1_048_576,
                transport: @escaping ([UInt8]) -> Result<Int, ExportWireWriteFailure>) {
        self.connectionEpoch = epoch; self.loadSession = loadSession; self.loadOpening = loadOpening
        self.maxPending = maxPending; self.maxPendingOrdinary = maxPendingOrdinary
        self.maxDrainBytes = maxDrainBytes; self.maxDrainSeconds = maxDrainSeconds; self.maxInterrupts = maxInterrupts; self.maxLineBytes = maxLineBytes
        self.transport = transport
    }
    /// Records a typed refusal without firing a callback (enqueue may run under the caller's condition lock). Bounded: past maxPending
    /// undelivered refusals the refusal is dropped and counted — the caller already holds the synchronous refusal (false).
    /// Retained storage is bounded at 4 x maxPending; past the ceiling a refusal is counted (droppedTerminals) and folded into ONE aggregated
    /// "overflow" terminal that names how many refusals it stands for (delivered with the next owner turn, never retained).
    private func deferTerminal(_ e: Entry, _ reason: String) {
        if deferredTerminals.count >= 4 * maxPending { droppedTerminals += 1; overflowPendingCount += 1; overflowEntry = e }
        else { deferredTerminals.append((e, reason)) }
    }
    /// Bounded synchronous admission: reserve the slot, nothing else. false = refused fail-closed (stale connection/load or full); the refusal's
    /// typed terminal is deferred to deliverTerminals()/the next drain, because this call may run under the caller's condition lock.
    @discardableResult
    public func enqueue(_ entry: Entry) -> Bool {
        guard entry.connectionEpoch == connectionEpoch, entry.loadSession == loadSession, entry.loadOpening == loadOpening else {
            deferTerminal(entry, "stale-scope"); return false
        }
        guard entry.line.utf8.count + (entry.line.hasSuffix("\n") ? 0 : 1) <= maxLineBytes else { deferTerminal(entry, "line-too-large"); return false }
        // Per-lane admission: each lane is bounded against its OWN count, so neither an export flood nor a
        // control storm can starve the other lane out of the shared FIFO.
        if entry.runId == nil {
            let ordinaryPending = pending.reduce(0) { $0 + ($1.runId == nil ? 1 : 0) }
            guard ordinaryPending < maxPendingOrdinary else { deferTerminal(entry, "ordinary-outbox-full"); return false }
        } else {
            let runPending = pending.reduce(0) { $0 + ($1.runId != nil ? 1 : 0) }
            guard runPending < maxPending else { deferTerminal(entry, "outbox-full"); return false }
        }
        pending.append(entry)
        return true
    }
    /// Delivers deferred admission-refusal terminals. State was settled at refusal time; this only runs the callbacks. Called by the owner turn
    /// (drain calls it first); safe any time on the owner context.
    public func deliverTerminals() {
        var due = deferredTerminals
        deferredTerminals.removeAll()
        if overflowPendingCount > 0, let e = overflowEntry { due.append((e, "overflow: \(overflowPendingCount) further refusal terminals aggregated")); overflowPendingCount = 0; overflowEntry = nil }
        for (e, r) in due { onTerminal?(e, r) }
    }
    /// Disconnect/purge/cancel: every pending entry and every deferred terminal dies typed. State (the lists) is cleared BEFORE the callbacks run.
    public func cancelAll(_ reason: String) {
        generation &+= 1
        let fireDead = firstOffset > 0 && !socketDead   // exactly-once latch: only the transition declares the death
        if firstOffset > 0 { socketDead = true }        // a partially written head can never be completed or followed: the wire is corrupt
        let deadPending = pending                       // ALL state settled (lists, cursor, overflow account) BEFORE any callback:
        pending.removeAll()                             // a real onDead -> teardown reenters cancelAll and must find a clean core
        firstOffset = 0
        let deadDeferred = deferredTerminals
        deferredTerminals.removeAll()
        let overflowN = overflowPendingCount, overflowE = overflowEntry
        overflowPendingCount = 0; overflowEntry = nil
        if fireDead { onDead?() }
        if overflowN > 0, let e = overflowE { onTerminal?(e, "overflow: \(overflowN) further refusal terminals aggregated") }
        for e in deadPending { onTerminal?(e, reason) }
        for (e, _) in deadDeferred { onTerminal?(e, reason) }
    }
    /// Run invalidation: every still-queued entry of a dead run dies typed ("run-invalidated"); entries already sent are un-cancellable on the
    /// wire — their cancellation IS this invalidation, which the settlement tracker's attempt abandon mirrors upstream.
    public func dropRun(_ runId: String, reason: String = "run-invalidated") {
        generation &+= 1
        let fireDead = pending.first?.runId == runId && firstOffset > 0 && !socketDead   // torn head: the wire is corrupt — declared dead once, state settled BEFORE any callback (a reentrant teardown reentering cancelAll/dropRun finds a clean core)
        if pending.first?.runId == runId {
            if firstOffset > 0 { socketDead = true }
            firstOffset = 0
        }
        let hit = pending.filter { $0.runId == runId }
        pending.removeAll { $0.runId == runId }
        if fireDead { onDead?() }
        for e in hit { onTerminal?(e, reason) }
    }
    /// A load change on the SAME connection (called ONLY from the owner's real load-change path, never from an enqueue: a caller-supplied tag
    /// is not scope authority): still-queued RUN-SCOPED entries of the old load die typed ("load-changed"), deferred like admission refusals.
    /// ORDINARY control lines (runId == nil: observe registrations, transition resets, fences) are connection-scoped and SURVIVE a load
    /// change: the pre-outbox direct writes ran in order across loads too, and purging these lost the crop path's observe registrations
    /// (regression vs 8da). A partially written head dies on any lane: the wire is corrupt and the caller's teardown purges the rest.
    /// The connection epoch and transport are untouched.
    public func noteLoad(session: String, opening: UInt64) {
        if session == loadSession { guard opening > loadOpening else { return } }   // same session never rolls back; a NEW session (any opening) advances
        generation &+= 1
        let fireDead = firstOffset > 0 && !socketDead   // torn head: the new load's first line must never glue onto cut JSON — declare death once, state settled BEFORE any callback
        if firstOffset > 0 {
            socketDead = true
            if let head = pending.first { pending.removeFirst(); deferTerminal(head, "load-changed") }   // a cut head never completes, any lane
            firstOffset = 0
        }
        let dead = pending.filter { $0.runId != nil }
        pending.removeAll { $0.runId != nil }
        loadSession = session; loadOpening = opening
        if fireDead { onDead?() }
        for e in dead { deferTerminal(e, "load-changed") }
    }
    /// A new connection generation with its transport and load scope: everything pending from the old one dies typed ("disconnected");
    /// nothing is replayed.
    public func setTransport(epoch: UInt64, loadSession: String, loadOpening: UInt64,
                             transport: @escaping ([UInt8]) -> Result<Int, ExportWireWriteFailure>) {
        cancelAll("disconnected")
        connectionEpoch = epoch; self.loadSession = loadSession; self.loadOpening = loadOpening
        self.transport = transport
        socketDead = false
    }
    /// The owner-turn writer. Delivers deferred terminals first, then writes pending entries in FIFO order under the per-call budget.
    /// A short write resumes at its byte offset; bounded EINTR continues in place; a wouldBlock, peer error, or invalid progress (zero,
    /// negative, over-remaining) ends the ENTRY with a typed terminal naming the offset and reports the dead socket (the caller tears down;
    /// the line is never replayed). Budget exhausted with entries pending: returns; the owner re-schedules.
    public func drain() {
        deliverTerminals()
        guard !draining else { return }                 // reentry from a callback: the outer drain continues after it
        draining = true
        defer { draining = false }
        let started = ProcessInfo.processInfo.systemUptime
        var bytesThisTurn = 0
        while let e = pending.first {
            if socketDead { return }                    // pending entries wait for the typed purge, never a write into the dead fd
            if bytesThisTurn > 0, bytesThisTurn >= maxDrainBytes || ProcessInfo.processInfo.systemUptime - started >= maxDrainSeconds { return }
            let bytes = Array((e.line.hasSuffix("\n") ? e.line : e.line + "\n").utf8)
            var offset = firstOffset, interrupts = 0    // resume a budget-yielded entry at its persistent cursor
            var terminal: String?
            while offset < bytes.count {
                let remaining = bytes.count - offset
                let chunk = min(remaining, maxDrainBytes - bytesThisTurn)   // never hand the transport more than the turn's remaining budget (a huge single write cannot blow the hard cap)
                switch transport(Array(bytes[offset..<offset + chunk])) {
                case .success(let n):
                    if n <= 0 { terminal = "write-no-progress@\(offset)" }
                    else if n > chunk { terminal = "write-overrun@\(offset)" }
                    else { offset += n; bytesThisTurn += n; interrupts = 0 }
                case .failure(.interrupted):
                    interrupts += 1
                    if interrupts > maxInterrupts { terminal = "write-interrupted@\(offset)" }
                case .failure(.wouldBlock):
                    terminal = offset > 0 ? "partial-write@\(offset)" : "write-would-block@0"
                case .failure(.peerClosed):
                    terminal = offset > 0 ? "partial-write@\(offset)" : "write-failed"
                }
                if terminal != nil { break }
                if offset < bytes.count, bytesThisTurn >= maxDrainBytes || ProcessInfo.processInfo.systemUptime - started >= maxDrainSeconds {
                    firstOffset = offset                  // hard per-turn budget, checked after EVERY write: yield mid-entry, cursor preserved
                    return
                }
            }
            let gen = generation
            pending.removeFirst()                        // the entry leaves the list BEFORE any callback: no reentrant double-remove
            firstOffset = 0
            if let t = terminal {
                socketDead = true                        // latch BEFORE the callbacks: a reentrant enqueue admits but never drains into the dead fd
                onTerminal?(e, t)
                guard generation == gen else { return }  // a reentrant cancel/setTransport took over the lists
                onDead?()
                guard generation == gen else { return }
                return
            }
            completed += 1
        }
    }
}

// MARK: - ExportStartContract.swift
// Player/ExportStartContract.swift
// The Start-path call root of the E0/E1 readback contract: one function from the PREFLIGHT's colour evidence (the same ExportDecodedSignal the transfer gate judged, whose
// `sourceTag` the preflight set from the same ExportSourceStream tag) to `ExportE1FrameProducers.contract`. The ffprobe transfer is read from `decodedSignal.sourceTag` only;
// there is no second read of the source tag. Owner/renderer facts are parameters the host supplies: nothing here defaults them.
// Uses: ExportE1FrameProducers, ExportColourEvidence, PhotonExportReadbackContract

public enum ExportStartContract {
    /// `evidence` is the preflight's final colour evidence (after `decodedSignal.sourceTag` was set). `hdrSignalPresent` / `edrArm` are the owner's facts, `overlayPolicy` the record's
    /// (required), `outputRaster` the planned raster. `refusal` receives the typed refusal for the HUD/log. No decoded signal or no tag = the contract is nil (fail-closed).
    public static func contract(evidence: ExportColourEvidence,
                                hdrSignalPresent: @escaping () -> Bool, edrArm: @escaping () -> Bool,
                                overlayPolicy: PhotonExportReadbackContract.OverlayPolicy, outputRaster: PhotonExportRaster,
                                refusal: @escaping (PhotonExportReadbackContract.Refusal) -> Void) -> () -> PhotonExportReadbackContract? {
        let signal = evidence.decodedSignal
        return ExportE1FrameProducers.contract(decoded: { signal }, ffprobeTransfer: { signal?.sourceTag },
                                               hdrSignalPresent: hdrSignalPresent, edrArm: edrArm,
                                               overlayPolicy: overlayPolicy, outputRaster: outputRaster, refusal: refusal)
    }
}

// MARK: - ExportSourcePtsPlan.swift
// Player/ExportSourcePtsPlan.swift
// The pts-only frame plan from the SOURCE file's own presentation pts list: gor_export_video_pts (gorencode/include/gor_export.h:114, "Sorted presentation PTS of the first video stream with
// its time base"; already used on the OUTPUT at ExportLibavBackend.swift:543) read once for the exact file identity the job opened. Pure conversion here: ticks -> exact reduced rationals, checked,
// never rounded. The first entry is also the reset anchor, so reset and plan come from ONE read (reset is emitted before the plan freezes, so the start provider keeps this value).
// Caveats stated, not hidden: the list is PACKET pts of the first video stream (not decoded-frame proof; the run's own end/count proofs stay the ground truth), and every packet must carry a pts
// (the C call errors otherwise: that error must reach Start as a typed refusal, no fallback list). The LAST frame has no next pts to span: its duration comes from the
// stream's own end evidence of the SAME read (gor_export_video_pts_ex max_end, the highest packet pts+duration), passed as sourceEndTicks; without it the last entry carries
// no duration (the C finish then fails typed). A read whose end is not past the last presented pts refuses typed, never a guessed final duration.
// Uses: ExportPtsPlanEntry, ExportWireTimeline
// Engine: none

public enum ExportSourcePtsPlanError: Error, Equatable {
    case emptyList
    case timeBaseInvalid
    case timeBaseNumeratorNotOne   // no longer thrown (set tb-any-num, 2026-12-01: every export frame path converts ticks with num/den); kept so existing matches still compile
    case ptsOverflow(index: Int)
    case notStrictlyIncreasing(index: Int)   // the C list is sorted; an equal or lower value is a duplicate pts the plan cannot name twice
    case sourceEndNotAfterLastPts            // the stream end evidence is not past the last presented pts: no real final duration can be stated
}

public struct ExportSourcePtsPlan: Equatable {
    public let entries: [ExportPtsPlanEntry]
    /// The exact first presentation pts (reduced rational): the reset anchor.
    public var anchor: (num: Int64, den: Int64) { (entries[0].ptsNum, entries[0].ptsDen) }

    static func gcd(_ a: Int64, _ b: Int64) -> Int64 {
        var x = a == .min ? Int64.max : abs(a), y = b == .min ? Int64.max : abs(b)
        while y != 0 { (x, y) = (y, x % y) }
        return x == 0 ? 1 : x
    }
    static func rational(_ ticks: Int64, _ tbNum: Int64, _ tbDen: Int64) -> (Int64, Int64)? {
        let (n, o) = ticks.multipliedReportingOverflow(by: tbNum)
        guard !o, n != .min else { return nil }
        let g = gcd(n, tbDen)
        return (n / g, tbDen / g)
    }

    /// - sortedPts: the C list as returned (ticks of the stream time base), strictly increasing.
    /// - startTicks: the video stream's start_pts in the same time base (AVStream.start_pts). Packets BEFORE it are pre-roll that an mp4/mov edit list never presents (6 real files: packets with
    ///   pts >= start_pts equal the decoded frames' pkt_pts exactly; the unfiltered packet list has extra negative entries on edit-list files). nil = no filter (legacy; pre-roll would be planned).
    /// - sourceEndTicks: the video stream's own end from the SAME read (max packet pts+duration, stream time base): the only real evidence for the LAST frame's duration,
    ///   which has no next pts to span. The last entry's duration is end - last pts, exact and overflow-checked, refused typed when the end is not past the last pts.
    ///   nil = the read reported no end evidence: the last entry carries no duration, as before.
    public init(sortedPts allPts: [Int64], tbNum: Int, tbDen: Int, startTicks: Int64? = nil, sourceEndTicks: Int64? = nil) throws {
        let sortedPts = startTicks.map { s in allPts.filter { $0 >= s } } ?? allPts
        guard tbNum > 0, tbDen > 0 else { throw ExportSourcePtsPlanError.timeBaseInvalid }
        // any time base num/den is planned exactly (rational() multiplies by tbNum, then reduces); the old tbNum == 1 guard served the native renderer's RecordedPTS, while the export frame paths (png, libmpv) convert ticks with num/den themselves (ExportLibmpvRenderSource.seconds). Owner run 2026-12-01 16:1x: an AVI at 1001/30000 (29.97 fps) was refused here.
        guard !sortedPts.isEmpty else { throw ExportSourcePtsPlanError.emptyList }
        var out: [ExportPtsPlanEntry] = []
        out.reserveCapacity(sortedPts.count)
        for (i, t) in sortedPts.enumerated() {
            if i > 0 { guard t > sortedPts[i - 1] else { throw ExportSourcePtsPlanError.notStrictlyIncreasing(index: i) } }
            guard let (pn, pd) = Self.rational(t, Int64(tbNum), Int64(tbDen)) else { throw ExportSourcePtsPlanError.ptsOverflow(index: i) }
            var dn: Int64? = nil, dd: Int64? = nil
            if i + 1 < sortedPts.count {   // exact span to the next presented frame
                let (diff, o) = sortedPts[i + 1].subtractingReportingOverflow(t)
                guard !o, let (a, b) = Self.rational(diff, Int64(tbNum), Int64(tbDen)) else { throw ExportSourcePtsPlanError.ptsOverflow(index: i) }
                dn = a; dd = b
            } else if let end = sourceEndTicks {   // the last frame's span from the source stream's own end evidence (never a guessed one)
                let (diff, o) = end.subtractingReportingOverflow(t)
                guard !o, diff > 0, let (a, b) = Self.rational(diff, Int64(tbNum), Int64(tbDen)) else { throw ExportSourcePtsPlanError.sourceEndNotAfterLastPts }
                dn = a; dd = b
            }
            out.append(ExportPtsPlanEntry(ptsNum: pn, ptsDen: pd, durationNum: dn, durationDen: dd))
        }
        self.entries = out
    }

    /// Acting-architect ruling OW-11 (2026-12-06 20:40): the entries as given, no reduction and no ordering check. For tests that must feed a plan the
    /// tick init refuses (odd or non-increasing entries) to the consumers; production builds plans through init(sortedPts:...).
    init(entries: [ExportPtsPlanEntry]) { self.entries = entries }

    public static func == (a: ExportSourcePtsPlan, b: ExportSourcePtsPlan) -> Bool { a.entries == b.entries }

    /// The wire timeline anchored at the first presentation pts (lead 0 by default), so the first request sits exactly on the reset clock; the film clock is stated by the caller.
    public func wireTimeline(clock: ExportFilmClock, resetLeadUs: Int64 = 0, maxStepUs: Int64 = 1_000_000) throws -> ExportWireTimeline {
        try ExportWireTimeline(clock: clock, anchorPtsNum: entries[0].ptsNum, anchorPtsDen: entries[0].ptsDen, resetLeadUs: resetLeadUs, maxStepUs: maxStepUs)
    }
}
