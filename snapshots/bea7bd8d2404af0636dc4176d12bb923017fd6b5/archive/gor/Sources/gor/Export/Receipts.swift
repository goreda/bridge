// Export/Receipts.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportSealQuery.swift, ExportSealQueryClient.swift, ExportRunLease.swift, ExportLeasePixelSource.swift, ExportPresentReceipt.swift, ExportRendererReadbackAdapter.swift, ExportFrameChannelFactory.swift, ExportRunComposition.swift. 199el item 2 removed ExportE0NativeProbe.swift and ExportRenderObservationBridge (the E0 receipt route: its producer never fired outside the native host).
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
import Dispatch
import GorAVCore

// MARK: - ExportSealQuery.swift
// Player/ExportSealQuery.swift
// Pure host-side pieces of the typed chain-seal re-query: the decoded Lua receipt, the immutable per-request map, the attempt/run-scoped pending registry
// and the proof builder. No socket, no timer, no renderer: the caller (the persistent connection's owner turn) feeds it replies and clocks.
// Uses: ExportEventSource, PhotonExportFrameIdentity, ExportFrameSealProof, ExportRunValidation
// Engine: none

/// What the owner-side chain-seal property says and NOTHING else: user-data/photon/chain-seal = "<epoch>:<wire ordinal>" (photon.lua, single publisher, never cleared).
/// It proves that the four components' ACK set for that (epoch, ordinal) completed on the owner. Run, owner, frame identity and surface are NOT in it.
public struct LuaChainSealReceipt: Equatable {
    public let epoch: Int64
    public let wireOrdinal: Int
    /// Canonical decimal "<epoch>:<ordinal>" only; anything else (empty, signs, spaces, leading zeros, extra parts, non-string) is no receipt.
    public static func decode(_ raw: Any?) -> LuaChainSealReceipt? {
        guard let s = raw as? String else { return nil }
        let parts = s.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let e = canonical(parts[0]), let o = canonical(parts[1]),
              ExportRunValidation.validEpoch(e), let w = Int(exactly: o), ExportWireOrdinal.feed(forWire: w) != nil else { return nil }
        return LuaChainSealReceipt(epoch: e, wireOrdinal: w)
    }
    private static func canonical(_ p: Substring) -> Int64? {
        guard !p.isEmpty, p.allSatisfy({ $0 >= "0" && $0 <= "9" }), p == "0" || p.first != "0", let v = Int64(p) else { return nil }
        return v
    }
}

/// The map frozen when ONE request is prepared: HOST correlation legs (owner/run/attempt/frame identity/original timing). None of these are reported by the scripts.
public struct ExportSealFrozenRequest: Equatable {
    public let owner: ExportEventSource
    public let runId: String
    public let attempt: UInt64
    public let epoch: Int64
    public let wireOrdinal: Int
    public let identity: PhotonExportFrameIdentity
    public let ptsUs: Int64
    public let originUs: Int64
    public init(owner: ExportEventSource, runId: String, attempt: UInt64, epoch: Int64, wireOrdinal: Int, identity: PhotonExportFrameIdentity, ptsUs: Int64, originUs: Int64) {
        self.owner = owner; self.runId = runId; self.attempt = attempt; self.epoch = epoch; self.wireOrdinal = wireOrdinal
        self.identity = identity; self.ptsUs = ptsUs; self.originUs = originUs
    }
    /// Fail-closed validity of the frozen map (the public init validates nothing): a non-empty owner session and run, a non-empty frame session, attempt > 0,
    /// a safe epoch and a legal wire ordinal (the existing validators), and exact wire timing (safe-int pts/origin and a safe-int difference, as the emitter requires).
    public var isValid: Bool {
        guard !owner.session.isEmpty, !runId.isEmpty, !identity.sessionID.isEmpty, attempt > 0,
              ExportRunValidation.validEpoch(epoch), ExportWireOrdinal.feed(forWire: wireOrdinal) != nil else { return false }
        let m = UInt64(ExportRunValidation.safeIntMax)
        guard ptsUs.magnitude <= m, originUs.magnitude <= m else { return false }
        let d = ptsUs.subtractingReportingOverflow(originUs)
        return !d.overflow && d.partialValue.magnitude <= m
    }
}

/// Attempt/run-scoped pending registry (its own table: the opening-scoped generic query table is never reused as run proof). ONE logical request is open at a
/// time (single-flight); each wire poll of it mints a FRESH query id from the injected range (never reused, never wrapped). A reply to any id but the CURRENT
/// poll id answers .unknownRequest: it is dropped and counted and can never end the new poll, so an old duplicate stale/error reply cannot make a later poll
/// terminal and a late reply is never re-labelled onto a new scope. The seal budget starts at register() (the caller registers AFTER the ACK wait) and the
/// boundary is inclusive: now >= deadline is expired, in resolve and expire alike. A non-finite clock or budget fails closed.
public final class ExportSealQueryRegistry {
    public enum Resolution: Equatable {
        case exact(LuaChainSealReceipt)   // closes the logical request: the receipt is consumed exactly once
        case stale                        // property absent, or an OLDER (epoch, ordinal): the poll is spent; the caller asks beginPoll() for a fresh id
        case foreign                      // a NEWER epoch or ordinal than this request: never ours, terminal
        case unreadable                   // failed read or undecodable text: terminal
        case unknownRequest               // not the current poll (closed/expired/invalidated/superseded/never issued): dropped and counted
    }
    public enum Invalidation: Equatable { case cancel, unload, reconnect, loadChanged, epochChanged, timeout }
    private let lock = NSLock()
    private let range: Range<Int>
    private var nextId: Int
    private var logical: (frozen: ExportSealFrozenRequest, deadline: TimeInterval)?
    private var poll: Int?
    private var droppedCount = 0
    private var lastInvalidationValue: Invalidation?
    public init(idRange: Range<Int>) { range = idRange; nextId = idRange.lowerBound }
    /// The request-id block this registry mints from (read-only; lets a sibling id block be checked for disjointness).
    public var idBlock: Range<Int> { range }
    public var dropped: Int { lock.lock(); defer { lock.unlock() }; return droppedCount }
    public var lastInvalidation: Invalidation? { lock.lock(); defer { lock.unlock() }; return lastInvalidationValue }

    /// Opens the logical request. false = refused: one is already open, the frozen map is invalid, or now/budget is not finite or the budget not positive.
    public func register(_ frozen: ExportSealFrozenRequest, now: TimeInterval, budget: TimeInterval) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard logical == nil, frozen.isValid, now.isFinite, budget.isFinite, budget > 0, nextId < range.upperBound else { return false }   // an empty/exhausted id range never opens a request
        let deadline = now + budget
        guard deadline.isFinite, deadline > now else { return false }   // precision can make now + budget == now: such a budget is no budget
        logical = (frozen, deadline); poll = nil
        return true
    }
    public var isOpen: Bool { lock.lock(); defer { lock.unlock() }; return logical != nil }
    /// A fresh query id for ONE wire poll; any earlier poll id is superseded. nil = no open request, expired, or the id range is exhausted.
    public func beginPoll(now: TimeInterval) -> Int? {
        lock.lock(); defer { lock.unlock() }
        guard let l = logical else { return nil }
        guard now.isFinite else { closeLocked(.timeout); return nil }   // an unusable clock is terminal, like in resolve/expire
        if now >= l.deadline { closeLocked(.timeout); return nil }
        guard nextId < range.upperBound else { closeLocked(.timeout); return nil }   // exhausted: terminal, the caller must not retry
        let id = nextId; nextId += 1
        poll = id
        return id
    }
    public var pendingId: Int? { lock.lock(); defer { lock.unlock() }; return poll }
    public func owns(_ id: Int) -> Bool { range.contains(id) }
    public func resolve(id: Int, ok: Bool, data: Any?, now: TimeInterval) -> Resolution {
        lock.lock(); defer { lock.unlock() }
        guard let l = logical else { droppedCount += 1; return .unknownRequest }
        guard now.isFinite else { closeLocked(.timeout); droppedCount += 1; return .unknownRequest }   // an unusable clock fails closed
        guard poll == id else { droppedCount += 1; return .unknownRequest }                             // superseded / old / foreign id: never terminal
        if now >= l.deadline { closeLocked(.timeout); droppedCount += 1; return .unknownRequest }       // a late exact reply never authorizes
        guard ok else { logical = nil; poll = nil; return .unreadable }
        if data == nil || (data as? String)?.isEmpty == true || data is NSNull { poll = nil; return .stale }
        guard let r = LuaChainSealReceipt.decode(data) else { logical = nil; poll = nil; return .unreadable }
        if r.epoch < l.frozen.epoch || (r.epoch == l.frozen.epoch && r.wireOrdinal < l.frozen.wireOrdinal) { poll = nil; return .stale }
        if r.epoch > l.frozen.epoch || r.wireOrdinal > l.frozen.wireOrdinal { logical = nil; poll = nil; return .foreign }
        logical = nil; poll = nil
        return .exact(r)
    }
    private func closeLocked(_ why: Invalidation) { lastInvalidationValue = why; logical = nil; poll = nil }
    /// Closes the logical request and its poll. Returns whether one was open.
    @discardableResult
    public func invalidate(_ why: Invalidation) -> Bool {
        lock.lock(); defer { lock.unlock() }
        let had = logical != nil; closeLocked(why)
        return had
    }
    /// Expires an open request whose budget ran out (inclusive boundary); a non-finite clock expires it too.
    @discardableResult
    public func expire(now: TimeInterval) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let l = logical else { return false }
        guard now.isFinite, now >= l.deadline else { if !now.isFinite { closeLocked(.timeout); return true }; return false }
        closeLocked(.timeout)
        return true
    }
}

public enum ExportSealProofBuilder {
    /// The typed proof, only when EVERY leg is shown: the frozen map is valid; the receipt is exactly the frozen (epoch, ordinal); the owner/run are still the frozen
    /// ones; the chain is known clean (unknown or dirty = no proof); and the renderer ledger confirms that this identity is the surface of THIS request. The ledger
    /// closure receives the WHOLE frozen map (attempt, run, owner, identity, epoch, ordinal and the original pts/origin), so what it must verify is explicit.
    /// Whether a real ledger can show that is NOT_RUN here; anything not shown = nil (the caller stays fail-closed). Owner/run/identity in the proof are host
    /// correlation legs copied from the frozen map, never script-reported.
    public static func proof(receipt: LuaChainSealReceipt, frozen: ExportSealFrozenRequest,
                             currentOwner: ExportEventSource?, currentRunId: String?, chainDirty: Bool?,
                             ledgerConfirms: (_ request: ExportSealFrozenRequest) -> Bool) -> ExportFrameSealProof? {
        guard frozen.isValid else { return nil }
        guard receipt.epoch == frozen.epoch, receipt.wireOrdinal == frozen.wireOrdinal else { return nil }
        guard let o = currentOwner, o.session == frozen.owner.session, o.opening == frozen.owner.opening, o.connectionEpoch == frozen.owner.connectionEpoch else { return nil }
        guard currentRunId == frozen.runId else { return nil }
        guard chainDirty == false else { return nil }
        guard ledgerConfirms(frozen) else { return nil }
        return ExportFrameSealProof(sealed: true, owner: frozen.owner, runId: frozen.runId, epoch: frozen.epoch, wireOrdinal: frozen.wireOrdinal, identity: frozen.identity)
    }
}

// MARK: - ExportSealQueryClient.swift
// Player/ExportSealQueryClient.swift
// The blocking re-query closure the frame channel calls (off the owner queue), built on the seal registry: it polls the owner-side chain-seal property through an
// injected tagged-get enqueue, waits for the matching reply, and only then builds the typed proof from the per-request frozen map. Nothing here touches a socket.
// Uses: ExportSealQueryRegistry, ExportSealProofBuilder, ExportFrameSealProof
// Engine: none

/// Contract with the caller (the composition):
/// - ONE lock (`lock`) guards the map, its generation, the reply slot and the wake semaphore; the registry's own lock is only ever taken INSIDE it (never the reverse).
///   Every map change (noteFrozen/invalidate) bumps the generation in the same transaction that closes the registry and signals the published semaphore. A requery() worker
///   claims the generation at register time and re-checks it, under the lock, before every state step: an OLD worker (older generation) never touches the registry again
///   and ends with no proof, so it can never close or alter a newer run's query. Residual (named, not hidden): after the last generation check a worker may still hand
///   ONE poll line to the outbox; its reply is dropped by the closed registry and the typed purge removes it on invalidation.
/// - requery() runs OFF the owner queue (the frame channel runs it on a utility queue under its own sealTimeout); it never sleeps or waits on the owner queue.
/// - handleReply() is called on the owner queue by the connection for a reply whose request id is in this client's range, and only stores/signals.
/// - Terminal invalidation is the caller's duty: cancel/unload/reconnect/load change/epoch change MUST call invalidate(_:). Every requery() path that ends without a
///   proof closes the registry itself (timeout, refused enqueue, exhausted ids, foreign/unreadable receipt), so no retry loop outlives the budget: the loop is
///   bounded by the registry deadline and by the id range, and each pass either gets a fresh id or ends.
/// - The proof builder may be called again for the same receipt; exactly-once authorization is the registry's consumption (one .exact per request) PLUS the real
///   authorization ledger (frameAttempts removal in the lease source). This type alone does not prove exactly-once.
public final class ExportSealQueryClient {
    private let registry: ExportSealQueryRegistry
    private let enqueuePoll: (_ queryId: Int, _ request: ExportSealFrozenRequest) -> Bool
    private let now: () -> TimeInterval
    private let budget: TimeInterval
    private let pollInterval: TimeInterval
    private let currentOwner: () -> ExportEventSource?
    private let currentRunId: () -> String?
    private let chainDirty: () -> Bool?
    private let ledgerConfirms: (ExportSealFrozenRequest) -> Bool
    /// LIVE chain-dirty read (optional, both or neither): ONE tagged get_property of user-data/photon/chain-dirty, taken AFTER the exact seal receipt, with a fresh id from its OWN
    /// block (never the seal registry's ids). Only the exact string "no" is clean; "yes", an absent/unavailable property, an error or any other text is unknown = no proof.
    /// It shows the chain is clean NOW (after the seal), not that it was clean at the seal instant: a dirty latch set between seal and read only makes the proof refuse.
    private let dirtyRange: Range<Int>?
    private let enqueueDirtyPoll: ((_ queryId: Int, _ request: ExportSealFrozenRequest) -> Bool)?
    private var dirtyNext: Int
    private var dirtyPending: Int?
    private var dirtyReply: (id: Int, clean: Bool?)?
    private var dirtyDeadline: TimeInterval = 0   // the seal query's TOTAL deadline (t0 + budget), never a fresh budget
    /// A dirty block must not overlap the seal registry's id block (replies are routed by id): refused with a precondition, never silently accepted.
    /// Both dirty parameters or neither (neither = the old chainDirty closure path). Exactly one is a wiring bug: refused, never silently downgraded to the old path.
    static func dirtyConfigIsConsistent(hasRange: Bool, hasEnqueue: Bool) -> Bool { hasRange == hasEnqueue }
    static func dirtyBlockIsDisjoint(_ dirty: Range<Int>, from seal: Range<Int>) -> Bool { !dirty.overlaps(seal) }
    private let lock = NSLock()
    private var generation: UInt64 = 0
    private var frozen: ExportSealFrozenRequest?
    /// ONE requery claim per generation (terminal latch): set at the first claim, reset only by noteFrozen/invalidate. A second call for the same map ends at once with no
    /// register, no budget and no enqueue, whether the first ended in a proof, a timeout or any refusal.
    private var claimed = false
    private var reply: (id: Int, resolution: ExportSealQueryRegistry.Resolution)?
    private var wake = DispatchSemaphore(value: 0)
    /// Deterministic race hooks (tests only; nil in product). Each runs OUTSIDE the lock at the named point of requery().
    var testHookAfterDirtyPublish: (() -> Void)?     // after the dirty id + semaphore publication, before the dirty enqueue
    var testHookBeforeDirtyConsume: (() -> Void)?    // after a valid first reply was accepted and the wait returned, before the consume-side deadline/clock check
    var testHookAfterClaim: (() -> Void)?            // after register+claim, before the first beginPoll
    var testHookAfterPublish: (() -> Void)?          // after beginPoll + semaphore publication, before the enqueue
    var testHookBeforeTimeoutHandling: (() -> Void)? // after the wait ended, before the post-wait generation check
    var queryOpen: Bool { registry.isOpen }

    /// chainDirty and ledgerConfirms default to FAIL-CLOSED (unknown / not shown): until the real dirty read and the renderer-ledger proof are wired, no proof is produced.
    public init(registry: ExportSealQueryRegistry, budget: TimeInterval, pollInterval: TimeInterval = 0.02, now: @escaping () -> TimeInterval,
                enqueuePoll: @escaping (_ queryId: Int, _ request: ExportSealFrozenRequest) -> Bool,
                currentOwner: @escaping () -> ExportEventSource?, currentRunId: @escaping () -> String?,
                chainDirty: @escaping () -> Bool? = { nil }, ledgerConfirms: @escaping (ExportSealFrozenRequest) -> Bool = { _ in false },
                dirtyIdRange: Range<Int>? = nil, enqueueDirtyPoll: ((_ queryId: Int, _ request: ExportSealFrozenRequest) -> Bool)? = nil) {
        precondition(Self.dirtyConfigIsConsistent(hasRange: dirtyIdRange != nil, hasEnqueue: enqueueDirtyPoll != nil), "dirtyIdRange and enqueueDirtyPoll must be given together or not at all")
        let live = dirtyIdRange != nil && enqueueDirtyPoll != nil
        if let d = dirtyIdRange { precondition(Self.dirtyBlockIsDisjoint(d, from: registry.idBlock), "dirtyIdRange overlaps the seal registry's id block") }
        self.dirtyRange = live ? dirtyIdRange : nil; self.enqueueDirtyPoll = live ? enqueueDirtyPoll : nil; self.dirtyNext = dirtyIdRange?.lowerBound ?? 0
        self.registry = registry; self.budget = budget; self.pollInterval = pollInterval; self.now = now; self.enqueuePoll = enqueuePoll
        self.currentOwner = currentOwner; self.currentRunId = currentRunId; self.chainDirty = chainDirty; self.ledgerConfirms = ledgerConfirms
    }

    /// Stores the map of the request just queued (owner-queue transaction; bound to ExportFrameWireChannel.freezeRequest). New generation: any worker of the replaced
    /// map is closed out and woken in the SAME transaction.
    public func noteFrozen(_ f: ExportSealFrozenRequest) {
        lock.lock()
        generation &+= 1
        registry.invalidate(.epochChanged)
        frozen = f; reply = nil; dirtyPending = nil; dirtyReply = nil; claimed = false; let w = wake
        lock.unlock()
        w.signal()
    }
    public func invalidate(_ why: ExportSealQueryRegistry.Invalidation) {
        lock.lock()
        generation &+= 1
        registry.invalidate(why)
        frozen = nil; reply = nil; dirtyPending = nil; dirtyReply = nil; claimed = false; let w = wake
        lock.unlock()
        w.signal()
    }
    /// Owner queue. true = the reply's id belongs to this client (consumed, never forwarded to any other handler).
    public func handleReply(_ obj: [String: Any]) -> Bool {
        guard let id = obj["request_id"] as? Int else { return false }
        if let dr = dirtyRange, dr.contains(id) {
            lock.lock()
            guard dirtyPending == id else { lock.unlock(); return true }   // old/superseded/unrequested/ALREADY-ANSWERED dirty id: consumed and dropped, never wakes
            let t = now()
            guard t.isFinite, t < dirtyDeadline else { dirtyPending = nil; lock.unlock(); return true }   // late or unusable clock: the request is spent, nothing authorizes
            let clean: Bool? = (obj["error"] as? String) == "success" ? ((obj["data"] as? String) == "no" ? true : nil) : nil
            dirtyPending = nil                                              // the FIRST matching reply spends the request: a duplicate (yes then no, or no then yes) is dropped
            dirtyReply = (id, clean); let w = wake
            lock.unlock()
            w.signal()
            return true
        }
        guard registry.owns(id) else { return false }
        let err = obj["error"] as? String
        lock.lock()
        // mpv answers a property nobody has published yet with "property unavailable": that is the not-yet-sealed state (stale), not an unreadable read.
        let r = err == "property unavailable" ? registry.resolve(id: id, ok: true, data: nil, now: now())
                                               : registry.resolve(id: id, ok: err == "success", data: obj["data"], now: now())
        guard r != .unknownRequest else { lock.unlock(); return true }   // old, superseded or late: dropped and counted by the registry, never wakes the waiter
        reply = (id, r); let w = wake
        lock.unlock()
        w.signal()
        return true
    }
    /// The channel's requerySeal closure body.
    public func requery(epoch: Int64, wireOrdinal: Int) -> ExportFrameSealProof? {
        // CLAIM: snapshot the map, register it and take its generation in ONE transaction (a map change cannot slip in between).
        lock.lock()
        guard let f = frozen, f.epoch == epoch, f.wireOrdinal == wireOrdinal else { lock.unlock(); return nil }   // bound to the captured per-request map, never a current snapshot
        guard !claimed else { lock.unlock(); return nil }
        claimed = true
        let t0 = now()
        guard registry.register(f, now: t0, budget: budget) else { lock.unlock(); return nil }
        let gen = generation
        lock.unlock()
        let deadline = t0 + budget
        testHookAfterClaim?()
        /// Ends this worker. Only a worker whose generation is still current may close the registry; an older one leaves it to the newer owner.
        func finish(_ why: ExportSealQueryRegistry.Invalidation?) -> ExportFrameSealProof? {
            lock.lock(); if generation == gen, let why { registry.invalidate(why) }; lock.unlock()
            return nil
        }
        while true {
            // PUBLISH: the poll id, the cleared reply slot and the NEW semaphore become visible in one transaction with the generation check, so an invalidate
            // either lands before (the worker sees the new generation and ends) or after (it signals this very semaphore).
            lock.lock()
            guard generation == gen else { lock.unlock(); return nil }
            guard let id = registry.beginPoll(now: now()) else { registry.invalidate(.timeout); lock.unlock(); return nil }   // expired, exhausted or unusable clock: terminal
            reply = nil; wake = DispatchSemaphore(value: 0); let w = wake
            lock.unlock()
            testHookAfterPublish?()
            lock.lock(); let still = generation == gen; lock.unlock()
            guard still else { return nil }                                   // cancelled in between: the line is never handed to the outbox
            guard enqueuePoll(id, f) else { return finish(.cancel) }          // refused enqueue: terminal, no retry
            let remaining = deadline - now()
            let timedOut = remaining <= 0 || w.wait(timeout: .now() + remaining) == .timedOut
            testHookBeforeTimeoutHandling?()
            lock.lock()
            guard generation == gen else { lock.unlock(); return nil }        // invalidated or replaced while waiting: end without touching the registry
            if timedOut { registry.invalidate(.timeout); lock.unlock(); return nil }
            let got = reply
            lock.unlock()
            guard let got, got.id == id else { lock.lock(); let open = generation == gen && registry.isOpen; lock.unlock(); if open { continue }; return nil }
            switch got.resolution {
            case .exact(let r):
                var dirty: Bool?
                if let enq = enqueueDirtyPoll, let dr = dirtyRange {
                    lock.lock()
                    guard generation == gen, now() < deadline, dirtyNext < dr.upperBound else { lock.unlock(); return nil }   // replaced, out of budget or ids exhausted: no proof
                    let did = dirtyNext; dirtyNext += 1
                    dirtyPending = did; dirtyDeadline = deadline; dirtyReply = nil; wake = DispatchSemaphore(value: 0); let dw = wake
                    lock.unlock()
                    testHookAfterDirtyPublish?()
                    lock.lock(); let dstill = generation == gen; lock.unlock()
                    guard dstill else { return nil }
                    guard enq(did, f) else { lock.lock(); if generation == gen { dirtyPending = nil }; lock.unlock(); return nil }
                    let left = deadline - now()
                    let dTimedOut = !(left > 0) || dw.wait(timeout: .now() + left) == .timedOut
                    testHookBeforeDirtyConsume?()
                    lock.lock()
                    guard generation == gen else { lock.unlock(); return nil }
                    dirtyPending = nil
                    let dr2 = dirtyReply; dirtyReply = nil
                    let tn = now()
                    lock.unlock()
                    guard !dTimedOut, tn.isFinite, tn < deadline, let dr2, dr2.id == did, dr2.clean == true else { return nil }   // timeout, wrong id, yes/unknown: fail closed
                    dirty = false
                } else { dirty = chainDirty() }
                let proof = ExportSealProofBuilder.proof(receipt: r, frozen: f, currentOwner: currentOwner(), currentRunId: currentRunId(), chainDirty: dirty, ledgerConfirms: ledgerConfirms)
                // FINALIZE (this return's linearization point): the outer closures ran unlocked, so the claimed generation is re-checked here; a cancel/replace that landed
                // meanwhile (even from inside a closure) yields no proof.
                lock.lock(); let current = generation == gen; lock.unlock()
                return current ? proof : nil
            case .stale:
                let left = max(0, min(pollInterval, deadline - now()))
                if left > 0 { Thread.sleep(forTimeInterval: left) }                                // utility thread only, never the owner queue
            case .foreign, .unreadable, .unknownRequest:
                return nil
            }
        }
    }
}

// MARK: - ExportRunLease.swift
// Player/ExportRunLease.swift
// The queue-owned export run observation box and prepare-to-run transition: source-tagged events in, one immutable snapshot or prepared-run binding out.
// Uses: ExportFileIdentity, ExportAcceptedIdentity, ExportProducerRunContext, PhotonLoadGeneration
// Engine: mpv

/// A separately OPENED path observation (our own open+fstat of the path after the player loaded it). It is NOT the descriptor mpv holds and is never
/// documented as such: a replace between mpv's open and ours is not excluded. The identity the run is bound to is the accepted (session, opening, path).
public struct ExportPathObservation: Equatable {
    public var identity: ExportFileIdentity
    public init(identity: ExportFileIdentity) { self.identity = identity }
}

/// What the player has open and which producer run it was last observed under. An OBSERVATION snapshot, not a commit-owning lease.
/// - pathObservation: nil = unknown (kept open, never filled from a stat of a name).
/// - exportEpoch: the highest valid export epoch observed for this load and run; nil = none observed, never 0.
public struct PlayerCaptureSnapshot: Equatable {
    public var path: String
    public var generation: Int
    public var pathObservation: ExportPathObservation?
    public var accepted: ExportAcceptedIdentity
    public var runId: String?
    public var exportEpoch: Int64?
    public var lookPinSha256: String?
    public init(path: String, generation: Int, pathObservation: ExportPathObservation?, accepted: ExportAcceptedIdentity, runId: String?, exportEpoch: Int64?, lookPinSha256: String?) {
        self.path = path; self.generation = generation; self.pathObservation = pathObservation
        self.accepted = accepted; self.runId = runId; self.exportEpoch = exportEpoch; self.lookPinSha256 = lookPinSha256
    }
    /// The preflight/observation context. nil when run id or look pin is missing or invalid. The epoch may be nil and is carried as-is.
    public var runContext: ExportProducerRunContext? {
        guard let r = runId, ExportRunValidation.validRunId(r), let pin = lookPinSha256, ExportRunValidation.validPin(pin) else { return nil }
        if let e = exportEpoch, !ExportRunValidation.validEpoch(e) { return nil }
        return ExportProducerRunContext(identity: accepted, runId: r, exportEpoch: exportEpoch, lookPinSha256: pin)
    }
}

public enum ExportRunValidation {
    /// Existing parsed identity type: the scripts' hex-hex-hex run id, via the host receipt parser.
    public static func validRunId(_ s: String) -> Bool { PhotonLoadGeneration.parse(s + ":0:") != nil }
    /// A sha256 look pin: 64 lowercase hex.
    public static func validPin(_ s: String) -> Bool { s.utf8.count == 64 && s.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 97 && $0 <= 102) } }
    public static let safeIntMax: Int64 = 9_007_199_254_740_991
    /// photon-common.lua reset parser: epoch > 0 and a safe integer (|v| <= 2^53-1).
    public static func validEpoch(_ e: Int64) -> Bool { e >= 1 && e <= safeIntMax }
}

/// The source a non-load event arrived under, captured by the CALLER when the message was read on the connection queue (never stamped from "whatever is
/// current" at callback time, which would turn an unlabelled wire message into a fake origin). The box only COMPARES it with the owner's load.
/// runId nil = the wire message carries none (ready/ack/fail/reset): it is tied to the pending request of the verified connection, never to an invented sender run id.
public struct ExportEventSource: Equatable {
    public var session: String
    public var opening: UInt64
    public var connectionEpoch: UInt64
    public var runId: String?
    public init(session: String, opening: UInt64, connectionEpoch: UInt64, runId: String?) { self.session = session; self.opening = opening; self.connectionEpoch = connectionEpoch; self.runId = runId }
}

public enum ExportRunEvent: Equatable {
    case fileLoaded(path: String, generation: Int, connectionEpoch: UInt64, pathObservation: ExportPathObservation?, accepted: ExportAcceptedIdentity, receiptRunId: String?)
    case runIdObserved(String, source: ExportEventSource)
    case lookPin(String, source: ExportEventSource)
    /// photon-export-reset: only establishes/advances the observed epoch and invalidates. It NEVER completes a prepare.
    case resetObserved(Int64, source: ExportEventSource)
    /// photon-export-ready <epoch> <script> (OUT, per reset). Only the exact pending epoch, from a required script, counts. photon-export-ack <epoch> <ordinal> <script> is per-request settlement, a different step this box does not model: it never prepares.
    case ready(epoch: Int64, script: String, source: ExportEventSource)
    /// photon-export-fail: fails a pending prepare for that exact epoch, invalidates a prepared run of that epoch. Never prepares.
    case exportFail(epoch: Int64, ordinal: Int64, script: String, source: ExportEventSource)
    case unloaded
}

public enum ExportRunApplyResult: Equatable {
    case applied
    case unchanged
    case rejected(ExportRunRejection)
}
public enum ExportRunRejection: Equatable {
    case noLoad, sessionMismatch, openingMismatch, connectionMismatch, runIdMismatch, invalidRunId, invalidPin, invalidEpoch, invalidScript
}

/// An observation context plus the box's change serial at the time it was read. beginPrepare accepts it only while nothing has changed since: an
/// invalidated prepare needs a NEW preflight, never the same old context accepted again because the fields happen to be equal.
public struct ExportPreflight: Equatable {
    public let context: ExportProducerRunContext
    public let serial: UInt64
    fileprivate init(context: ExportProducerRunContext, serial: UInt64) { self.context = context; self.serial = serial }
}

public enum ExportPrepareRefusal: Equatable {
    case noObservation, stalePreflight, invalidEpoch, notStrictlyNewer, alreadyPending, noRequiredScripts
}
public enum ExportPrepareFailure: Equatable {
    case unexpectedEpoch, changedDuringPrepare, scriptFailed(String), invalidated
}
public enum ExportPrepareState: Equatable {
    case idle
    case pending(requestedEpoch: Int64, awaiting: Set<String>)
    case prepared(ExportPreparedRun)
    case failed(ExportPrepareFailure)   // a fresh preflight and request are required
}

/// The separate immutable bound-run value: the untouched preflight context plus the run's own context at the exact requested epoch.
public struct ExportPreparedRun: Equatable {
    public let capture: ExportProducerRunContext
    public let run: ExportProducerRunContext
}

public final class ExportRunLeaseBox {
    private struct Pending { var requested: Int64; var required: Set<String>; var ready: Set<String>; var preflight: ExportProducerRunContext; var origin: ExportEventSource; var issued = false }
    private let lock = NSLock()
    private var snapshot: PlayerCaptureSnapshot?
    private var connectionEpoch: UInt64 = 0
    private var pending: Pending?
    private var state: ExportPrepareState = .idle
    private var serial: UInt64 = 0
    /// The highest epoch ever requested or observed in this process, kept across load/unload/restart. Every new request must exceed it, so an epoch number is never
    /// reused for a different request and a late reply from an older load can never match a newer pending request. (The wire carries no run id/nonce.)
    private var epochFloor: Int64 = 0
    /// Signalled (outside the lock) after any change of the prepare state: lets a waiter block on a condition instead of polling.
    public var onPrepareStateChange: (() -> Void)?
    public init() {}

    /// Connection queue only. Arrival order is never trusted: an event must match the owner's session/opening/connection (and run id when it carries one).
    @discardableResult
    public func apply(_ event: ExportRunEvent) -> ExportRunApplyResult {
        lock.lock()
        let before = state
        let r = reduce(event)
        if r == .applied { serial &+= 1 }
        let changed = state != before; let cb = onPrepareStateChange
        lock.unlock()
        if changed { cb?() }
        return r
    }

    private func reduce(_ event: ExportRunEvent) -> ExportRunApplyResult {
        switch event {
        case .fileLoaded(let path, let gen, let conn, let obs, let accepted, let receiptRun):
            let run = receiptRun.flatMap { ExportRunValidation.validRunId($0) ? $0 : nil }
            snapshot = PlayerCaptureSnapshot(path: path, generation: gen, pathObservation: obs, accepted: accepted, runId: run, exportEpoch: nil, lookPinSha256: nil)
            connectionEpoch = conn; invalidate(); return .applied
        case .unloaded:
            snapshot = nil; invalidate(); return .applied
        case .runIdObserved(let id, let src):
            guard var s = snapshot else { return .rejected(.noLoad) }
            if let r = checkSource(src, s, strictRun: false, allowRunNil: true) { return .rejected(r) }
            guard ExportRunValidation.validRunId(id) else { return .rejected(.invalidRunId) }
            if s.runId == id { return .unchanged }
            s.runId = id; s.exportEpoch = nil; s.lookPinSha256 = nil; snapshot = s
            invalidate(); return .applied
        case .lookPin(let pin, let src):
            guard var s = snapshot else { return .rejected(.noLoad) }
            if let r = checkSource(src, s, strictRun: true, allowRunNil: false) { return .rejected(r) }
            guard ExportRunValidation.validPin(pin) else { return .rejected(.invalidPin) }
            if s.lookPinSha256 == pin { return .unchanged }
            s.lookPinSha256 = pin; snapshot = s
            invalidate(); return .applied
        case .resetObserved(let e, let src):
            guard var s = snapshot else { return .rejected(.noLoad) }
            if let r = checkSource(src, s, strictRun: false, allowRunNil: true) { return .rejected(r) }
            guard ExportRunValidation.validEpoch(e) else { return .rejected(.invalidEpoch) }
            if let cur = s.exportEpoch, e <= cur { return .unchanged }   // stale/repeated reset (the scripts refuse it too)
            s.exportEpoch = e; snapshot = s; epochFloor = max(epochFloor, e)
            if let p = pending {
                if e != p.requested { state = .failed(.unexpectedEpoch); pending = nil }   // never adopted
                // e == requested: our own reset observed. Still pending: only the required ready/ack can prepare.
            } else if case .prepared = state { state = .failed(.invalidated) }
            return .applied
        case .ready(let e, let script, let src):
            guard var s = snapshot else { return .rejected(.noLoad) }
            if let r = checkSource(src, s, strictRun: false, allowRunNil: true) { return .rejected(r) }
            guard ExportRunValidation.validEpoch(e) else { return .rejected(.invalidEpoch) }
            guard !script.isEmpty else { return .rejected(.invalidScript) }
            recordParticipant(script, epoch: e)   // the script answered at this epoch: participant evidence, whatever the pending match below decides
            guard var p = pending, p.requested == e, p.issued, p.required.contains(script), !p.ready.contains(script) else { return .unchanged }   // stale/other epoch/unrequired/duplicate
            p.ready.insert(script)
            if let cur = s.exportEpoch, cur > e { return .unchanged }
            if s.exportEpoch == nil || s.exportEpoch! < e { s.exportEpoch = e; snapshot = s; epochFloor = max(epochFloor, e) }
            if s.runId != p.preflight.runId || src.connectionEpoch != p.origin.connectionEpoch { state = .failed(.changedDuringPrepare); pending = nil; return .applied }
            if p.ready == p.required, let pin = s.lookPinSha256, pin == p.preflight.lookPinSha256, s.accepted == p.preflight.identity, s.runId == p.preflight.runId {
                state = .prepared(ExportPreparedRun(capture: p.preflight, run: ExportProducerRunContext(identity: s.accepted, runId: p.preflight.runId, exportEpoch: e, lookPinSha256: pin)))
                pending = nil
            } else if p.ready == p.required { state = .failed(.changedDuringPrepare); pending = nil }
            else { pending = p; state = .pending(requestedEpoch: p.requested, awaiting: p.required.subtracting(p.ready)) }
            return .applied
        case .exportFail(let e, let ordinal, let script, let src):
            guard snapshot != nil, let s = snapshot else { return .rejected(.noLoad) }
            if let r = checkSource(src, s, strictRun: false, allowRunNil: true) { return .rejected(r) }
            guard ExportRunValidation.validEpoch(e) else { return .rejected(.invalidEpoch) }
            guard ordinal >= 0, ordinal <= ExportRunValidation.safeIntMax else { return .rejected(.invalidEpoch) }
            guard !script.isEmpty else { return .rejected(.invalidScript) }
            if let p = pending, p.requested == e { pending = nil; state = .failed(.scriptFailed(script)); return .applied }
            if case .prepared(let pr) = state, pr.run.exportEpoch == e { state = .failed(.scriptFailed(script)); return .applied }
            return .unchanged
        }
    }

    /// The current observation context with its change serial, or nil when run id/pin are missing.
    public func preflight() -> ExportPreflight? {
        lock.lock(); defer { lock.unlock() }
        guard let c = snapshot?.runContext else { return nil }
        return ExportPreflight(context: c, serial: serial)
    }

    /// nil = accepted. Request a strictly newer epoch for a FRESH preflight. The caller then asks the producer to reset to exactly `requestedEpoch`;
    /// only ready/ack from EVERY script in `requiredScripts` for exactly that epoch prepares the run. The required set comes from the real protocol's
    /// required-script semantics (the caller supplies it; this type invents no quorum).
    public func beginPrepare(preflight pf: ExportPreflight, requestedEpoch: Int64, requiredScripts: Set<String>, origin: ExportEventSource) -> ExportPrepareRefusal? {
        lock.lock(); defer { lock.unlock() }
        guard let s = snapshot, let cur = s.runContext else { return .noObservation }
        guard pf.serial == serial, pf.context == cur else { return .stalePreflight }
        guard ExportRunValidation.validEpoch(requestedEpoch) else { return .invalidEpoch }
        guard requestedEpoch > max(epochFloor, s.exportEpoch ?? 0) else { return .notStrictlyNewer }
        if let r = checkSource(origin, s, strictRun: false, allowRunNil: true) { _ = r; return .stalePreflight }   // the issuing context must be the owner's current one
        guard !requiredScripts.isEmpty, !requiredScripts.contains("") else { return .noRequiredScripts }
        if pending != nil { return .alreadyPending }
        pending = Pending(requested: requestedEpoch, required: requiredScripts, ready: [], preflight: pf.context, origin: origin)
        epochFloor = max(epochFloor, requestedEpoch)
        state = .pending(requestedEpoch: requestedEpoch, awaiting: requiredScripts)
        serial &+= 1
        return nil
    }

    /// Records, on the owner queue, that the host EMITTED the reset for the pending epoch (not that a hub echo came back: reset is a host-to-script command).
    /// Ready replies count only after this, and only while the box still sits under the origin the request was issued under.
    @discardableResult
    public func markResetIssued(epoch: Int64, source: ExportEventSource) -> ExportRunApplyResult {
        lock.lock(); defer { lock.unlock() }
        guard var s = snapshot, var p = pending else { return .rejected(.noLoad) }
        guard source == p.origin, checkSource(source, s, strictRun: false, allowRunNil: true) == nil else { return .rejected(.connectionMismatch) }
        guard p.requested == epoch, !p.issued else { return .unchanged }
        p.issued = true; pending = p
        if (s.exportEpoch ?? 0) < epoch { s.exportEpoch = epoch; snapshot = s }
        serial &+= 1
        return .applied
    }
    /// What established the cross-lifetime watermark, recorded as typed evidence (observation only; it grants nothing by itself).
    public enum ExportWatermarkBasis: Equatable {
        /// The exclusive issuer observed a session it had never seen. The session id is minted by the host immediately BEFORE the mpv process is launched
        /// (AppDelegate assigns PPController.cropPacketSession, then starts mpv), so a never-seen session comes with freshly loaded scripts: no barrier
        /// participant can hold an epoch from another lifetime. This is the lifecycle-owner source salvaged from the existing controller/player code.
        case freshLifecycle(session: String, opening: UInt64, connectionEpoch: UInt64)
        /// Every required barrier script was OBSERVED accepting an epoch (a validated ready wire event for its exact epoch), so the common floor is fixed
        /// by the participants themselves. A single owner's positive envelope epoch NEVER establishes this alone: it records one participant only. A FAIL
        /// is never participation evidence: a late fail echoes the guilty epoch, not the epoch the script accepted.
        case participantCoverage(floor: Int64)
    }
    private var watermarkBasisValue: ExportWatermarkBasis?
    /// Per-script participation: the highest epoch each script ACCEPTED (a validated ready carries script+epoch; the live envelope read counts as the owner
    /// script's acceptance). Missing participants are never assumed: coverage requires every required script, anything less keeps the watermark refused.
    private var participants: [String: Int64] = [:]
    /// Launch sessions verified by the EXCLUSIVE ISSUER (the host's real launch path: PPController.beginCropReceiverLaunch, called only when AppDelegate
    /// mints a fresh session and starts a new mpv). An observer seeing an unknown session is NOT freshness evidence: a controller attaching to an already
    /// running mpv has not seen its session either. Only a session recorded here may establish the fresh-lifecycle basis, once, at its first load.
    /// SCOPE (session-only voucher): the voucher binds the session STRING only. The process identifier and the launch-monotonic counters are NOT bound
    /// into note/consume: any process presenting the session string consumes the voucher (the session travels via --script-opts-add on the mpv command
    /// line, visible to local processes). That is accepted under the trusted-local threat model; do not read the voucher as pid-bound. The voucher is
    /// launch INTENT recorded before the process starts, not proof of a successful launch: the launch path revokes it on failure (revokeVerifiedLaunch).
    /// At most ONE voucher is outstanding: a new note purges the previous unconsumed voucher (single issuer makes that safe).
    private var verifiedLaunchSessions = Set<String>()
    /// `watermarkKnown` is explicit and starts false; an epoch floor of 0 never means "known". It becomes true only through a typed basis above and is
    /// cleared when a NEW lifetime (a different session) loads: participant coverage and the basis belong to the lifetime that produced them and never
    /// leak into a new process. The historical epoch FLOOR stays monotone across lifetimes (a new request is strictly newer than everything ever seen);
    /// only the authority/basis is lifetime-scoped. Observation only; it grants nothing. A basis is never liveness: a process that dies after its first
    /// load leaves a standing basis until the next lifetime begins.
    public var watermarkKnown: Bool { lock.lock(); defer { lock.unlock() }; return watermarkBasisValue != nil }
    /// The recorded watermark evidence, nil while unknown.
    public func watermarkBasis() -> ExportWatermarkBasis? { lock.lock(); defer { lock.unlock() }; return watermarkBasisValue }
    /// The recorded per-script participation state (script -> highest observed epoch). Missing scripts are absent, never zero-filled.
    public func participantState() -> [String: Int64] { lock.lock(); defer { lock.unlock() }; return participants }
    /// Fresh-lifecycle evidence from the exclusive issuer, with its origin recorded. Called ONLY by the observer after a consumed voucher, on the
    /// session's FIRST load (opening 1). Records the basis; never lowers the floor.
    public func establishFreshLifecycleWatermark(origin: ExportEventSource) {
        lock.lock(); defer { lock.unlock() }
        watermarkBasisValue = .freshLifecycle(session: origin.session, opening: origin.opening, connectionEpoch: origin.connectionEpoch)
    }
    /// The exclusive issuer (real launch path) vouches that this session belongs to a process it is about to launch. Launch time has no
    /// opening/connection yet: the session is recorded here, and the basis is bound to its first load's full origin (session+opening+connectionEpoch)
    /// via consumeVerifiedLaunch. A new vouch replaces any unconsumed earlier one (single issuer: at most one launch can be outstanding).
    public func noteVerifiedLaunch(session: String) {
        lock.lock(); defer { lock.unlock() }
        guard !session.isEmpty else { return }
        verifiedLaunchSessions = [session]
    }
    /// The launch path's failure hook: the process was never started (or died before its first load), so the intent voucher is revoked. Revoking an
    /// already-consumed or foreign session is a no-op.
    public func revokeVerifiedLaunch(session: String) {
        lock.lock(); defer { lock.unlock() }
        verifiedLaunchSessions.remove(session)
    }
    /// A NEW lifetime loaded (a session this box has not seen): participant coverage and the watermark basis of the previous lifetime are dropped —
    /// they were produced by another process and never bind the new one. The historical epoch floor stays monotone (never lowered): basis/authority is
    /// lifetime-scoped, the floor is not. Called by the observer when a session loads that the box is not already tracking; a later ATTACH to the
    /// same still-running session (another observer, a reconnect) is the same lifetime and clears nothing.
    private var lifetimeSession: String?
    public func beginNewLifetime(session: String) {
        lock.lock(); defer { lock.unlock() }
        guard lifetimeSession != session else { return }
        lifetimeSession = session
        participants.removeAll()
        watermarkBasisValue = nil
    }
    /// One-shot: true exactly once for a session the launch owner vouched for. The observer calls this at a load; only a vouched session's FIRST load may
    /// establish the fresh-lifecycle basis (a later attach to the same running process finds the voucher consumed and establishes nothing).
    public func consumeVerifiedLaunch(session: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return verifiedLaunchSessions.remove(session) != nil
    }
    /// Records one participant's answer at an epoch (caller already validated both) and completes the coverage basis when every required script has answered. Caller holds the lock.
    private func recordParticipant(_ script: String, epoch e: Int64) {
        participants[script] = max(participants[script] ?? 0, e)
        if epochFloor < e { epochFloor = e }
        if ExportBarrierScripts.required.allSatisfy({ participants[$0] != nil }) { watermarkBasisValue = .participantCoverage(floor: epochFloor) }
    }
    /// The scripts' own envelope epoch observed live (another controller lifetime, an earlier app run, a script reload) raises the floor so a new request is strictly newer than what the
    /// scripts already hold and records the OWNER script's acceptance at that epoch. Monotone; nil = the scripts report no epoch: ignored (a readable envelope with no epoch neither
    /// proves nor disproves a prior export). A positive owner epoch ALONE is one participant of five: it does NOT establish the common watermark; missing participant states stay refused.
    public func observeLiveEnvelope(epoch e: Int64?) {
        lock.lock(); defer { lock.unlock() }
        guard let e else { return }
        guard ExportRunValidation.validEpoch(e) else { return }
        recordParticipant("photon", epoch: e)
    }
    /// The smallest epoch a NEW request may use: above every epoch ever requested or observed. nil = no load, or exhausted (never wraps; the caller refuses).
    public func nextRequestEpoch() -> Int64? {
        lock.lock(); defer { lock.unlock() }
        guard let s = snapshot else { return nil }
        let base = max(epochFloor, s.exportEpoch ?? 0)
        return base < ExportRunValidation.safeIntMax ? base + 1 : nil
    }
    /// Attempt-scoped invalidation: drops the pending request OR the prepared run that belongs to exactly this epoch, and nothing else (a newer unrelated request or
    /// run is untouched). The epoch stays burned in the floor. Returns whether anything was dropped.
    @discardableResult
    public func abandon(epoch: Int64) -> Bool {
        lock.lock()
        var changed = false
        if let p = pending, p.requested == epoch { pending = nil; state = .failed(.invalidated); changed = true }
        else if case .prepared(let pr) = state, pr.run.exportEpoch == epoch { state = .failed(.invalidated); changed = true }
        if changed { serial &+= 1 }
        let cb = onPrepareStateChange
        lock.unlock()
        if changed { cb?() }
        return changed
    }
    /// The connection epoch the box currently observes (nil: no load).
    public func observedConnectionEpoch() -> UInt64? { lock.lock(); defer { lock.unlock() }; return snapshot == nil ? nil : connectionEpoch }

    public func prepareState() -> ExportPrepareState { lock.lock(); defer { lock.unlock() }; return state }
    public func preparedRun() -> ExportPreparedRun? { lock.lock(); defer { lock.unlock() }; if case .prepared(let p) = state { return p }; return nil }
    public func current() -> PlayerCaptureSnapshot? { lock.lock(); defer { lock.unlock() }; return snapshot }
    /// The observation context. NOT a commit-owning lease and not the run binding.
    public func runContext() -> ExportProducerRunContext? { current()?.runContext }
    /// The run binding for feed/fence/commit comparison: the prepared run's context, or nil (refused). Never the bare observation.
    public func boundRunContext() -> ExportProducerRunContext? { preparedRun()?.run }

    private func invalidate() {
        switch state { case .pending, .prepared: state = .failed(.invalidated); default: break }
        pending = nil
    }
    private func checkSource(_ src: ExportEventSource, _ s: PlayerCaptureSnapshot, strictRun: Bool, allowRunNil: Bool) -> ExportRunRejection? {
        if src.session != s.accepted.session { return .sessionMismatch }
        if src.opening != s.accepted.opening { return .openingMismatch }
        if src.connectionEpoch != connectionEpoch { return .connectionMismatch }
        if strictRun { guard let r = s.runId, src.runId == r else { return .runIdMismatch } }
        else if let sr = src.runId, sr != s.runId { return .runIdMismatch }
        return nil
    }
}

/// The scripts that answer a photon export reset with photon-export-ready: those that call export_join() in photon-common.lua. READY-ONLY: this set gates prepare by ready alone; the per-request
/// photon-export-ack (frame settlement) is deliberately not modelled here and never counts as readiness.
/// Derived from Ops' read of 46017ec7 (owner photon.lua L6897; grain L1320, negativ L1350, chrome L933, sharp L1564; photon-hud does not join). It is a SEPARATE contract from the
/// four-component chain seal (owner excluded) and from the snapshot envelope's requiredScripts, which share names but not meaning. The exact mp.get_script_name() strings
/// are the mpv script names: the shipped code addresses these scripts as photon, photon_grain, photon_negativ, photon_chrome, photon_sharp in script-message-to (MenuActions L500-504,
/// MPVCommand L280), so mpv's name for photon-grain.lua is photon_grain (hyphen to underscore). photon-sharp.lua, photon-chrome.lua, photon-negativ.lua, photon-grain.lua exist in the
/// scripts folder. No loader/config in the sources lists names; the runtime get_script_name() output itself was never observed: UNVERIFIED at runtime.
public enum ExportBarrierScripts {
    public static let required: Set<String> = ["photon", "photon_grain", "photon_negativ", "photon_chrome", "photon_sharp"]
}

// MARK: - ExportLeasePixelSource.swift
// Player/ExportLeasePixelSource.swift: lease pixel source and its readback inner source (merged, pure move)


// MARK: - ExportLeasePixelSource
// Sources/gor/Player/ExportLeasePixelSource.swift
// The first owner-barrier adapter: the producer's pixel-source seam with its epoch legs run as one owner-queue request transaction against the run lease box.
// Uses: PhotonExportPixelSource, ExportRunLeaseBox, ExportWireObserver, ExportBarrierScripts, OwnerQueue, ExportExpectedLegsConsumer, ExportFrameExpectedLegs, ExportReservedFrame, ExportRendererEpochLegs
// Engine: mpv

public enum ExportLeaseSourceError: Error, Equatable {
    case noPreflight, runIdMismatch, noOrigin, epochExhausted
    /// No verified live watermark before the first reset: the scripts' current epoch is unknown (envelope unreadable or never read). Nothing is minted or emitted: a timeout after a mint is NOT safe correlation (a late old ready could match the new pending epoch).
    case liveWatermarkUnknown
    case captureNotThePreflight(String)
    case prepareRefused(ExportPrepareRefusal)
    case originNotCurrent
    case invalidatedBeforeEmit
    case resetEmitFailed
    case notPrepared(ExportPrepareFailure?), readyTimeout, readyEpochDiffers(requested: Int64, prepared: Int64)
    case cancelled
    case confirmOnOwnerQueue
    case bindingNotTheLeaseRun
    /// No frame-request channel is wired: per-frame wire authorization is REQUIRED (an unauthorized readback is never a fallback), so the frame path refuses.
    case noFrameChannel
    /// The requested identity is not in the verified binding's frame plan: nothing to authorize, never a latest-surface substitute.
    case frameNotInPlan
    /// The settlement tracker refused the request (another attempt pending, or the epoch/ordinal pair would be reused).
    case frameRequestRefused
    /// The wire request could not be queued; the settlement attempt was abandoned with it.
    case requestEmitFailed
    /// The frame's original timing is not exactly representable as wire pts/origin microseconds (never rounded).
    case timingNotRepresentable
    /// The wire request did not settle as all-scripts-acked for exactly this attempt (typed outcome carried).
    case frameNotSettled(ExportFrameSettlement.Outcome)
    /// ACK IS NOT SETTLEMENT: the post-ACK chain-seal re-query was unreadable or did not answer within its bound. Readback stays refused.
    case chainSealUnknown
    /// The chain-seal proof answered but does not bind this exact owner/run/(epoch, wire ordinal)/frame identity: the scripts moved or the proof is foreign.
    case chainSealMismatch
    /// No frozen frame plan for this binding: the plan is fixed ONCE at framePlan(under:) and acquireFrame never recomputes it.
    case framePlanNotFrozen
    /// Identity-keyed acquisition is not offered above this adapter (option b): the plan is pts-only and the real surface identity is minted by the
    /// renderer at present, then bound through the present receipt. Callers name a plan ordinal, never an identity.
    case identityAcquireUnavailable
    /// The readback receipt does not match the consumed exactly-once authorization (identity legs, run id or epoch): the lease is handed back and refused.
    case frameReceiptMismatch
    /// No present-receipt book could be built for this binding (no floor/session producer wired or it answered nil): the run's present evidence is fail-closed.
    case presentBookUnknown
    /// The renderer's present-record snapshot leg is absent or answered unreadable (sealed/transition/exhausted): never treated as an empty table.
    case presentRecordsUnknown
    /// The present-receipt book refused this request's target (typed reason; the book is unchanged by a refusal). Retriable causes are retried bounded first.
    case presentRefused(ExportPresentRefusal)
    /// The channel demands the renderer's photon snapshot legs on the receipt and they are unknown: the receipt carries none (photonChain false / nil legs) or the host has no expected
    /// producer snapshot to compare with. Unknown is a refusal, never a pass.
    case renderSnapshotUnknown
    /// The consume-once comparison of this frame's own reservation with the receipt's renderer-reported legs refused (typed reason: replay, token/epoch, mint revision, frame identity, surface witness, run, renderer epoch).
    case renderSnapshotRefused(ExportExpectedLegsConsumer.Refusal)
    /// The receipt's sharp or grain target differs from the target the frame's own reservation carried (the consumer does not compare targets).
    case renderTargetMismatch
    /// acquireFrame was called ON the owner queue: its settlement wait / seal query would block the queue that delivers the ACKs it waits for. Refused before anything is queued.
    case frameOnOwnerQueue
}

/// The typed chain-seal proof for ONE settled request. A bare verdict cannot authorize readback: the proof must bind the seal to exactly this owner
/// (session/opening/connection epoch of the original request origin), this run id, this (epoch, wire ordinal) and this frame identity (which carries its
/// surface revision). Every field is validated by the adapter; any mismatch refuses readback. nil from the re-query = unreadable (.chainSealUnknown).
public struct ExportFrameSealProof: Equatable {
    public let sealed: Bool
    public let owner: ExportEventSource
    public let runId: String
    public let epoch: Int64
    public let wireOrdinal: Int
    public let identity: PhotonExportFrameIdentity
    public init(sealed: Bool, owner: ExportEventSource, runId: String, epoch: Int64, wireOrdinal: Int, identity: PhotonExportFrameIdentity) {
        self.sealed = sealed; self.owner = owner; self.runId = runId; self.epoch = epoch; self.wireOrdinal = wireOrdinal; self.identity = identity
    }
}

/// The wired per-frame request channel: the wire emitter, the settlement tracker and the chain-seal re-query, bound as one composition value.
/// Pending-before-enqueue is the frame path's invariant (one owner-queue transaction establishes the settlement attempt BEFORE the request line is queued),
/// all-acked is never settlement (the typed re-query proof authorizes readback), and every wait names its immutable attempt ID.
/// The renderer photon state the host expects for ONE frame, compared with the receipt's photon snapshot legs.
/// - `.exact`: token, epoch and revision all equal.
/// Any receipt field the rule needs that is nil is UNKNOWN (never a pass).
public struct ExportSnapshotExpectation: Equatable {
    public enum Rule: Equatable { case exact }
    public enum Verdict: Equatable { case match, mismatch, unknown }
    public let legs: PhotonExportPhotonSnapshotLegs
    public let rule: Rule
    public init(legs: PhotonExportPhotonSnapshotLegs, rule: Rule) { self.legs = legs; self.rule = rule }
    func verdict(_ render: PhotonExportRenderReceipt) -> Verdict {
        guard render.photonChain, let got = render.photonSnapshotLegs else { return .unknown }
        guard got.token == legs.token, got.epoch == legs.epoch else { return .mismatch }
        switch rule {
        case .exact: return got.revision == legs.revision ? .match : .mismatch
        }
    }
}

/// The wired per-frame request channel: the wire emitter, the settlement tracker and the chain-seal re-query, bound as one composition value.
/// Pending-before-enqueue is the frame path's invariant (one owner-queue transaction establishes the settlement attempt BEFORE the request line is queued),
/// all-acked is never settlement (the typed re-query proof authorizes readback), and every wait names its immutable attempt ID.
public struct ExportFrameWireChannel {
    public var emitter: ExportWireEmitter
    public var settlement: ExportFrameSettlement
    public var requiredScripts: Set<String>
    public var settleTimeout: TimeInterval
    /// Bound on ONE seal re-query: the composition's query may block on the wire; the acquire never waits past this. A timed-out query is .chainSealUnknown.
    public var sealTimeout: TimeInterval
    /// Exact wire pts/origin microseconds for ONE planned frame (the run's ExportWireTimeline, exact-or-nil, never rounded).
    /// nil = not representable: refused before anything is queued.
    public var wireTiming: (_ entry: ExportPtsPlanEntry) -> (ptsUs: Int64, originUs: Int64)?
    /// The renderer's present-record table snapshot (nil = unreadable: sealed/transition/exhausted — never an empty stand-in). Bound to the readback
    /// handle's presentRecords leg. nil leg = the run's present evidence is fail-closed.
    public var presentRecords: (() -> [PhotonPresentedFrameRecord]?)?
    /// Builds the run's present-receipt book for ONE verified binding (run id + epoch from the binding, session/generation/floor from the snapshot taken at
    /// early prepare). nil = the book cannot be named: every frame refuses typed.
    public var makePresentBook: ((ExportPreparedRun) -> ExportPresentReceiptBook?)?
    /// The chain-seal re-query for ONE settled request (epoch, wire ordinal), returning the typed proof. Re-query is the only defined path: there is no
    /// script-ordered seal event. nil = unreadable. The real query rides the persistent connection (composition work, NOT yet wired: the live product keeps
    /// no channel and every acquisition refuses); it is never derived from ACKs, silence or a reconnect.
    public var requerySeal: (_ epoch: Int64, _ wireOrdinal: Int) -> ExportFrameSealProof?
    /// Called after the request settled AND its present receipt bound the renderer-minted identity, with the IMMUTABLE host-side map of this
    /// request (owner origin, run, attempt, epoch, wire ordinal, the REAL frame identity, original timing). The seal query client keeps it: the re-query closure is bound to this
    /// per-request map and is never filled from a global current snapshot. nil = no seal client bound.
    public var freezeRequest: ((ExportSealFrozenRequest) -> Void)?
    /// Called with the prepared run binding immediately before `freezeRequest` (after the present receipt), so a per-run consumer of the seal proof (the ledger leg) knows the run it is judging.
    /// Binding only: it decides nothing. nil = nobody needs the run.
    public var noteRun: ((ExportPreparedRun) -> Void)?
    /// One frame's renderer readback under its OWN next-mint reservation (the renderer owner reserves immediately before the render and the render's mint transaction checks and consumes it). The closure is
    /// the composition's binding of the readback adapter's reserved acquire; the third argument is the retry-deadline probe. nil = no renderer-state witness for this channel: the frame is read through the
    /// inner source exactly as before and no photon snapshot claim is made either way.
    public typealias ReservedAcquire = (_ identity: PhotonExportFrameIdentity, _ binding: ExportPreparedRun, _ withinDeadline: () -> Bool) throws -> ExportReservedFrame?
    public var reservedAcquire: ReservedAcquire?
    /// The run/accepted-load/connection/look/raster/renderer-epoch legs the frame's receipt is judged against, from the host's own state for this binding and request owner (never from the receipt). nil = unknown.
    public typealias EpochLegs = (_ binding: ExportPreparedRun, _ owner: ExportEventSource) -> ExportRendererEpochLegs?
    public var epochLegs: EpochLegs?
    /// One consumer per channel (per run): each frame's expected legs are consumable once, so a replayed reservation is refused across frames.
    public let expectedLegsConsumer = ExportExpectedLegsConsumer()
    public init(emitter: ExportWireEmitter, settlement: ExportFrameSettlement, requiredScripts: Set<String> = ExportBarrierScripts.required, settleTimeout: TimeInterval = 10, sealTimeout: TimeInterval = 2,
                wireTiming: @escaping (_ entry: ExportPtsPlanEntry) -> (ptsUs: Int64, originUs: Int64)?, requerySeal: @escaping (_ epoch: Int64, _ wireOrdinal: Int) -> ExportFrameSealProof?,
                freezeRequest: ((ExportSealFrozenRequest) -> Void)? = nil,
                reservedAcquire: ReservedAcquire? = nil, epochLegs: EpochLegs? = nil,
                presentRecords: (() -> [PhotonPresentedFrameRecord]?)? = nil, makePresentBook: ((ExportPreparedRun) -> ExportPresentReceiptBook?)? = nil) {
        self.freezeRequest = freezeRequest; self.reservedAcquire = reservedAcquire; self.epochLegs = epochLegs
        self.emitter = emitter; self.settlement = settlement; self.requiredScripts = requiredScripts; self.settleTimeout = settleTimeout; self.sealTimeout = sealTimeout
        self.wireTiming = wireTiming; self.requerySeal = requerySeal
        self.presentRecords = presentRecords; self.makePresentBook = makePresentBook
    }
}

/// Why an owned commit did not run its body. When any of these is returned the body was NOT executed.
public enum ExportOwnedCommitRefusal: Error, Equatable {
    case cancelled, notThePreparedRun, noOwnerState, ownerMoved
}


/// Request leg = ONE short transaction on the owner queue (OwnerQueue.sync, reentrancy-safe): origin, preflight, full-capture match, next epoch, beginPrepare, markResetIssued
/// against THAT captured origin (its result is checked) and then the host reset enqueue. markResetIssued is recorded before the enqueue so a reply cannot precede it; if the
/// request was invalidated before the enqueue, nothing is emitted. The emit closure must only ENQUEUE (it runs on the owner queue).
/// Confirm leg = waits on a condition signalled by the box's prepare-state changes, with a monotonic deadline; cancel() wakes it at once. It refuses to run on the owner queue
/// (the replies are delivered there): a runtime refusal, not a comment. Frame legs go to the real source, with the lease run re-checked AFTER the call; a lease taken across a
/// reset is returned through inner.releaseLease and refused. This is an adapter check, not atomic commit ownership. The Photon protocol's releaseLease leg is the return hook.
public final class ExportLeasePixelSource: PhotonExportPixelSource {
    private let box: ExportRunLeaseBox, wire: ExportWireObserver, inner: PhotonExportPixelSource, owner: DispatchQueue
    private let expected: ExportLookCapture
    private let emitReset: (Int64) throws -> Void
    private let required: Set<String>, timeout: TimeInterval
    private let cond = NSCondition()
    private var cancelled = false
    private var attemptConnectionEpoch: UInt64?   // the owner connection epoch the request was issued under (the original request origin)
    private var attemptEpoch: Int64?   // this adapter's own request; every abandon is scoped to it
    /// The wired per-frame request channel, or nil: with no channel every frame acquisition refuses (.noFrameChannel) — an unauthorized readback is never a fallback.
    private let frameChannel: ExportFrameWireChannel?
    /// Frame attempts this adapter began, with the identity/epoch/wire ordinal each was issued for, and the single currently in-flight one (cancel abandons exactly it).
    private var frameAttempts: [ExportFrameAttempt: (identity: PhotonExportFrameIdentity, epoch: Int64, wire: Int)] = [:]
    private var pendingFrameAttempt: ExportFrameAttempt?
    private var authorizedFrame: (attempt: ExportFrameAttempt, identity: PhotonExportFrameIdentity, epoch: Int64)?
    private var planCache: (binding: ExportPreparedRun, entries: [ExportPtsPlanEntry])?
    /// The run's present-receipt book, built once per binding from the channel's producer (lazy: the first frame request of the run, after the reset settled).
    private var presentBook: (binding: ExportPreparedRun, book: ExportPresentReceiptBook)?
    /// In-flight seal re-queries: counted from dispatch until the composition's query closure has ACTUALLY returned (cancel wakes the waiting
    /// acquire promptly, but the query's native indebtedness ends only when the closure returns). releasePending reports this count.
    private var sealQueriesInFlight = 0
    /// The semaphore of the one seal query an acquire can be waiting on; cancel() signals it so the waiter wakes at once (a late completion signal is harmless).
    private var sealWaiter: DispatchSemaphore?
    /// Single-flight claim for the WHOLE acquire (settle + seal query + readback): one frame acquisition at a time, because sealWaiter and
    /// authorizedFrame are single-slot. A concurrent second acquire refuses (.frameRequestRefused) instead of corrupting the in-flight one.
    private var frameAcquireActive = false
    private var boundRunId: String?   // the run this adapter reserved: captured at the request reservation (the reset line is already queued by then),
    // so a cancel before confirm purges it too; nil'ed by the first cancel so the purge hook fires exactly once
    /// framePlan's in-progress claim: the freeze computation runs exactly once; a concurrent caller refuses instead of racing the inner source.
    private var framePlanInFlight = false
    public init(box: ExportRunLeaseBox, wire: ExportWireObserver, inner: PhotonExportPixelSource, ownerQueue: DispatchQueue, capture: ExportLookCapture,
                requiredScripts: Set<String> = ExportBarrierScripts.required, readyTimeout: TimeInterval = 10,
                queuedRunPurge: ((String) -> Void)? = nil,
                frameChannel: ExportFrameWireChannel? = nil,
                emitReset: @escaping (Int64) throws -> Void) {
        self.box = box; self.wire = wire; self.inner = inner; self.owner = ownerQueue; self.expected = capture; self.required = requiredScripts
        self.timeout = readyTimeout; self.emitReset = emitReset; self.frameChannel = frameChannel
        self.queuedRunPurge = queuedRunPurge   // composition binding: constructor-time, never assigned after (the var stays for the seam's verbatim tests)
        box.onPrepareStateChange = { [cond] in cond.lock(); cond.broadcast(); cond.unlock() }
    }

    /// Wakes a waiting confirm immediately (producer interrupt/release/teardown). Terminal for this adapter. Also abandons exactly the in-flight frame
    /// attempt (cancel is bound to abandon): a late callback for it can never complete anything. A seal query in flight wakes its WAITER at once;
    /// the query closure itself runs to its own return (its in-flight count ends there, not at the wake).
    /// TEST SEAM / composition hook (internal): the FIRST cancel() calls it once with the run id whose still-queued wire lines must be dropped — the run this adapter reserved
    /// (captured at requestExportEpoch's reservation, before confirm), even when the box no longer has a prepared run. Later cancels are inert: the hook can never fire twice.
    /// Wired by the composition to the outbox's dropExportRun (nothing calls it in product yet).
    var queuedRunPurge: ((String) -> Void)?
    /// TEST SEAM (internal, instrumentation only): runs on the acquiring thread right before the seal query registers its waiter; nil in product.
    var testHookBeforeSealRegistration: (() -> Void)?
    public func cancel() {
        cond.lock()
        if cancelled { cond.unlock(); return }   // first-cancel claim: everything below — the purge hook included — runs exactly once
        cancelled = true
        let e = attemptEpoch; let fa = pendingFrameAttempt; let sw = sealWaiter
        let runId = boundRunId; boundRunId = nil   // hook snapshot + state latch under the lock; the callback fires outside it
        let hook = queuedRunPurge
        cond.broadcast(); cond.unlock()
        sw?.signal()
        if let runId { hook?(runId) }   // drop FIRST, invalidate second: the target run was captured at the request reservation, before any invalidation could nil it
        if let e { box.abandon(epoch: e) }
        if let fa, let ch = frameChannel { ch.settlement.abandonAttempt(fa) }
        inner.cancel()
    }
    private func abandonOwn() { cond.lock(); let e = attemptEpoch; cond.unlock(); if let e { box.abandon(epoch: e) } }
    public func releaseLease(_ lease: PhotonExportLeasedFrame) { inner.releaseLease(lease) }
    public func noteFeedReleased() { inner.noteFeedReleased() }
    public var releasePending: Bool {
        cond.lock(); let inFlight = sealQueriesInFlight > 0; cond.unlock()   // the count is cond-owned: snapshot under the lock, then read the inner source lock-free
        return inFlight || inner.releasePending
    }
    private var isCancelled: Bool { cond.lock(); defer { cond.unlock() }; return cancelled }

    public func requestExportEpoch(runId: String) throws -> Int64 {
        if isCancelled { throw ExportLeaseSourceError.cancelled }
        // Cross-lifetime watermark, read OUTSIDE the owner queue and the lock (a live read may be slow): the scripts' envelope epoch right now. Before the first reset of this box a verified live
        // read is REQUIRED: an unreadable envelope refuses issuance (no mint, no emit, no pending run). A readable envelope with NO epoch does not establish "no prior export" either: the incomplete-watermark refusal stays until shared lifecycle evidence exists.
        // Once known it is kept across every load transition; a later unreadable envelope may refuse but never lowers or resets it.
        if let live = try? inner.currentCapture() { box.observeLiveEnvelope(epoch: live.exportEpoch) }
        guard box.watermarkKnown else { throw ExportLeaseSourceError.liveWatermarkUnknown }
        return try OwnerQueue.sync(owner) { () -> Result<Int64, ExportLeaseSourceError> in
            guard let origin = wire.requestOrigin() else { return .failure(.noOrigin) }
            guard let pf = box.preflight() else { return .failure(.noPreflight) }
            let c = pf.context
            guard c.runId == runId, c.runId == expected.loadReceipt.runId else { return .failure(.runIdMismatch) }
            guard c.identity == expected.acceptedIdentity else { return .failure(.captureNotThePreflight("accepted identity")) }
            guard c.lookPinSha256 == expected.look.pinSha256 else { return .failure(.captureNotThePreflight("look pin")) }
            guard c.exportEpoch == expected.exportEpoch else { return .failure(.captureNotThePreflight("captured epoch")) }
            // Reserve + attempt assignment + cancel check + emit are ONE short state transition under `cond` (cancel() serialises on the same lock), re-checked INSIDE the owner
            // transaction: a cancel that landed while this request waited behind the owner queue wins and nothing is reserved or emitted. A cancel after the transition abandons
            // exactly this epoch. The emit closure only enqueues (never blocks), so holding the lock across it is bounded. abandon() runs after the unlock (it signals `cond`).
            var toAbandon: Int64?
            let out: Result<Int64, ExportLeaseSourceError> = {
                cond.lock(); defer { cond.unlock() }
                if cancelled { return .failure(.cancelled) }
                guard let epoch = box.nextRequestEpoch() else { return .failure(.epochExhausted) }
                if let r = box.beginPrepare(preflight: pf, requestedEpoch: epoch, requiredScripts: required, origin: origin) { return .failure(.prepareRefused(r)) }
                attemptEpoch = epoch; attemptConnectionEpoch = origin.connectionEpoch
                boundRunId = runId   // reservation-time capture: the run is known from the validated request (== expected.loadReceipt.runId), so a cancel
                // after the reset emit but BEFORE confirm still purges this run's queued lines
                guard box.markResetIssued(epoch: epoch, source: origin) == .applied else { toAbandon = epoch; return .failure(.originNotCurrent) }
                guard case .pending(let e, _) = box.prepareState(), e == epoch else { return .failure(.invalidatedBeforeEmit) }
                do { try emitReset(epoch) } catch { toAbandon = epoch; return .failure(.resetEmitFailed) }
                return .success(epoch)
            }()
            if let e = toAbandon { box.abandon(epoch: e) }
            return out
        }.get()
    }

    /// Ready-confirm leg: waits for the barrier, then returns the box's VERIFIED prepared run for exactly this
    /// attempt and epoch — the single binding truth the producer consumes. No second binding is ever constructed.
    public func confirmExportReady(runId: String, exportEpoch: Int64) throws -> ExportPreparedRun {
        if OwnerQueue.isOn(owner) { throw ExportLeaseSourceError.confirmOnOwnerQueue }
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        cond.lock(); defer { cond.unlock() }
        while true {
            if cancelled { cond.unlock(); abandonOwn(); cond.lock(); throw ExportLeaseSourceError.cancelled }
            switch box.prepareState() {
            case .prepared(let p):
                guard p.run.runId == runId else { throw ExportLeaseSourceError.runIdMismatch }
                guard p.run.exportEpoch == exportEpoch else { throw ExportLeaseSourceError.readyEpochDiffers(requested: exportEpoch, prepared: p.run.exportEpoch ?? 0) }
                return p
            case .failed(let f): throw ExportLeaseSourceError.notPrepared(f)
            case .idle: throw ExportLeaseSourceError.notPrepared(nil)
            case .pending: break
            }
            let left = deadline - ProcessInfo.processInfo.systemUptime
            if left <= 0 { cond.unlock(); abandonOwn(); cond.lock(); throw ExportLeaseSourceError.readyTimeout }
            _ = cond.wait(until: Date(timeIntervalSinceNow: min(left, 0.25)))   // bounded slices; the broadcast ends it early
        }
    }

    /// THE single producer-start place (off the owner queue): construct the producer on the verified preflight capture, prepare() it, and require the producer's binding to be
    /// exactly the box's prepared run (one shared validated binding, never two independent ones). The makeRGBA64 fence/commit token is `runToken`.
    public func startProducer(contract: PhotonExportReadbackContract, timeBase: ExportTimeBase) throws -> (producer: PhotonExportProducer, binding: ExportPreparedRun) {
        let p = try PhotonExportProducer(preflight: expected, contract: contract, timeBase: timeBase, source: self)
        do {
            let b = try p.prepare()
            guard box.preparedRun() == b else { throw ExportLeaseSourceError.bindingNotTheLeaseRun }
            return (p, b)
        } catch {
            // Any failure after the barrier prepared must not leave a usable prepared run: invalidate ONLY this attempt's epoch (a newer unrelated run is untouched).
            abandonOwn(); throw error
        }
    }
    /// OWNED COMMIT TRANSITION. Runs `body` (the publish) as ONE owner-queue transition: the prepared-run check, the live owner-state check and the body execute without any owner event
    /// (reset, load, unload, reconnect, receipt) being applied in between, because those events are applied on this same queue. `body` returns nothing and is run exactly once or not at all
    /// (a refusal means it did not run).
    /// Excluded while it runs: every owner-queue-delivered change to the accepted load, connection epoch, receipt run and prepared run. NOT excluded: Lua/renderer/mpv state (a reset already
    /// sent to the scripts but not yet delivered to the owner queue can still land after the publish), another process touching the destination, and a cancel() racing the first check.
    /// The connection epoch must equal the one the request was ISSUED under (the original request origin), not only session/opening/path/run: a reconnect since then refuses.
    /// Scope name: this closes HOST-OBSERVED accepted-state changes only. Per-frame authorization is the bound frame path's (attempt-bound request, seal re-query,
    /// identity/run checks in acquireFrame); the exclusive-issuer evidence is the watermark basis recorded in the box (fresh lifecycle from the session-minting owner,
    /// or full participant coverage). What this transition alone still does not close: Lua/renderer/mpv state in flight, as listed above.
    /// Irrevocable point: once `body` starts, a finished publish is not undone by any later owner event; a refusal strictly before it leaves the partial in place.
    /// Contract for `body`: bounded local file work only (a rename and its readback). It must not wait for a reply, call back into the lease or the runner, or block on a lock that code on the owner queue can hold.
    /// In particular nothing that runs on the owner queue may take the runner's commit lock; that constraint is not enforced here and is UNVERIFIED for the real controller.
    public func commitUnderOwner(_ b: ExportPreparedRun, _ body: () -> Void) -> ExportOwnedCommitRefusal? {
        OwnerQueue.sync(owner) { () -> ExportOwnedCommitRefusal? in
            if isCancelled { return .cancelled }
            guard let cur = box.preparedRun(), cur == b else { return .notThePreparedRun }
            guard let o = wire.currentOwner() else { return .noOwnerState }
            cond.lock(); let connEpoch = attemptConnectionEpoch; cond.unlock()
            guard o.session == b.run.identity.session, o.opening == b.run.identity.opening, o.path == b.run.identity.path, o.receiptRunId == b.run.runId, o.connectionEpoch == connEpoch, box.current()?.accepted == b.run.identity else { return .ownerMoved }
            body()
            return nil
        }
    }
    /// The box's validated prepared run for THIS attempt (the single binding truth the producer should consume), nil when none or when it belongs to another attempt.
    public func verifiedPrepared() -> ExportPreparedRun? {
        cond.lock(); let e = attemptEpoch; cond.unlock()
        guard let e, let r = box.preparedRun(), r.run.exportEpoch == e else { return nil }
        return r
    }
    public var runToken: () -> ExportProducerRunContext? { { [box] in box.boundRunContext() } }
    /// The seam's non-blocking live-token read (the box's boundRunContext): the producer's per-frame admission witness.
    public func currentRunContext() -> ExportProducerRunContext? { box.boundRunContext() }

    public func currentCapture() throws -> ExportLookCapture { try inner.currentCapture() }
    /// Returns the run's frame plan AND freezes it for this binding: the FIRST call claims the plan atomically (computed once, validated once);
    /// every later call for the same binding returns that same immutable result without touching the inner source again (a recomputed plan could
    /// rename frames between prepare and acquire). The plan is pts-only (option b): order and exact-rational validity were already enforced by the
    /// inner source (ExportPtsPlanContract + the run's ExportWireTimeline); no identity is ever predicted here. A call for a different binding after
    /// the freeze gets the frozen binding's plan only when it matches; otherwise .framePlanNotFrozen.
    public func framePlan(under b: ExportPreparedRun) throws -> [ExportPtsPlanEntry] {
        try requireLeaseRun(b)
        cond.lock()
        while true {
            if cancelled { cond.unlock(); throw ExportLeaseSourceError.cancelled }   // a wake from cancel() is terminal for a parked waiter, never a re-wait
            if let c = planCache {
                let same = c.binding == b, entries = c.entries
                cond.unlock()
                guard same else { throw ExportLeaseSourceError.framePlanNotFrozen }
                return entries
            }
            if !framePlanInFlight { break }
            if OwnerQueue.isOn(owner) { cond.unlock(); throw ExportLeaseSourceError.framePlanNotFrozen }   // never park the owner queue on a competing computation
            cond.wait()   // the claiming computation is in flight: wait for the frozen plan or the failed claim, never race the inner source
        }
        framePlanInFlight = true
        cond.unlock()
        let plan: [ExportPtsPlanEntry]
        do {
            plan = try inner.framePlan(under: b)
            try requireLeaseRun(b)
        } catch { cond.lock(); framePlanInFlight = false; cond.broadcast(); cond.unlock(); throw error }   // a failed claim releases the in-flight slot
        cond.lock()
        framePlanInFlight = false
        cond.broadcast()
        defer { cond.unlock() }
        if cancelled { throw ExportLeaseSourceError.cancelled }   // cancelled while computing: the plan is never published
        if let c = planCache {   // another caller claimed while this one computed: the claim wins, the recomputation is dropped
            guard c.binding == b else { throw ExportLeaseSourceError.framePlanNotFrozen }
            return c.entries
        }
        planCache = (b, plan)
        return plan
    }
    /// Identity-keyed acquisition is not offered above this adapter (option b): the plan is pts-only and the real surface identity is minted by the
    /// renderer at present. The renderer leg below (inner.acquireFrame) is this adapter's own; callers name a plan ordinal via acquirePlannedFrame.
    public func acquireFrame(_ identity: PhotonExportFrameIdentity, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame? {
        throw ExportLeaseSourceError.identityAcquireUnavailable
    }
    /// The bound frame path. Per frame, in order, each step refusing before the next, every refusal decided BEFORE the owner-queue hop (the acquire never
    /// parks on the owner queue to discover them):
    /// 1. lease-run binding, cancel state, channel presence, the FROZEN plan for exactly this binding, plan membership (ordinal + entry), exact wire timing
    ///    and the request origin;
    /// 2. ONE owner-queue transaction: the settlement attempt (immutable attempt ID) is established BEFORE the wire request is queued (pending-before-enqueue);
    ///    an enqueue refusal abandons exactly that attempt;
    /// 3. the single wait bound to that attempt (off the owner queue);
    /// 4. the PRESENT RECEIPT: the run's book resolves this request's exact target (run/epoch/wire ordinal/exact rational pts) against the renderer's own
    ///    present-record snapshot, minted-identity binding AFTER present (option b — no identity is ever predicted). Present/completion is async (Photon audit),
    ///    so retriable refusals (noPresentedFrame / notCompletedOK / ptsMismatch) are retried within the channel's seal budget; anything final is a typed
    ///    refusal. The frozen request map (freezeRequest, carrying the REAL identity) is stored only now, right before the re-query;
    /// 5. the bounded, typed chain-seal proof validated against the owner origin, the run, the (epoch, wire ordinal) and the receipt's REAL identity
    ///    (ACK IS NOT SETTLEMENT: no valid proof, no readback), then the run re-authorization;
    /// 6. the exactly-once authorization consumed BEFORE readback, the renderer lease, the run re-checked after the inner call, and the readback receipt
    ///    verified against the consumed authorization (identity legs, run id, epoch). A defer clears every attempt/authorization residue on each throw/nil.
    public func acquirePlannedFrame(_ entry: ExportPtsPlanEntry, at feedOrdinal: Int, under b: ExportPreparedRun) throws -> PhotonExportLeasedFrame? {
        if OwnerQueue.isOn(owner) { throw ExportLeaseSourceError.frameOnOwnerQueue }   // the wait/query below would block the queue that delivers its ACKs
        try requireLeaseRun(b)
        guard let ch = frameChannel else { throw ExportLeaseSourceError.noFrameChannel }
        if isCancelled { throw ExportLeaseSourceError.cancelled }
        cond.lock(); let cached = planCache; cond.unlock()
        guard let cached, cached.binding == b else { throw ExportLeaseSourceError.framePlanNotFrozen }
        guard cached.entries.indices.contains(feedOrdinal), cached.entries[feedOrdinal] == entry else { throw ExportLeaseSourceError.frameNotInPlan }
        guard let runEpoch = b.run.exportEpoch else { throw ExportLeaseSourceError.notPrepared(nil) }   // a prepared run always carries its epoch
        guard let t = ch.wireTiming(entry) else { throw ExportLeaseSourceError.timingNotRepresentable }
        guard let origin = wire.requestOrigin() else { throw ExportLeaseSourceError.noOrigin }
        cond.lock()
        guard !frameAcquireActive, sealQueriesInFlight == 0 else { cond.unlock(); throw ExportLeaseSourceError.frameRequestRefused }   // single-flight: one whole acquire at a time, and the slot extends to the native seal-query debt (a timed-out query whose closure still runs still holds it)
        frameAcquireActive = true
        cond.unlock()
        defer { cond.lock(); frameAcquireActive = false; cond.unlock() }
        let wireOrdinal = feedOrdinal + 1
        // ONE owner-queue transaction with NO lock nesting: the settlement tracker has its own lock and the emitter's enqueue contract forbids
        // I/O and synchronous callbacks, so neither is called while this adapter's cond is held. The cancel re-check after registration closes
        // the race with a cancel that landed between begin and registration.
        let attempt: ExportFrameAttempt = try OwnerQueue.sync(owner) { () -> Result<ExportFrameAttempt, ExportLeaseSourceError> in
            do { try requireLeaseRun(b) } catch { return .failure(.bindingNotTheLeaseRun) }
            cond.lock(); let wasCancelled = cancelled; cond.unlock()
            if wasCancelled { return .failure(.cancelled) }
            guard let a = ch.settlement.begin(epoch: runEpoch, wireOrdinal: wireOrdinal, requiredScripts: ch.requiredScripts) else { return .failure(.frameRequestRefused) }
            do { _ = try ch.emitter.request(epoch: runEpoch, feedOrdinal: feedOrdinal, ptsUs: t.ptsUs, originUs: t.originUs) }
            catch { ch.settlement.abandonAttempt(a); return .failure(.requestEmitFailed) }
            cond.lock()
            if cancelled { cond.unlock(); ch.settlement.abandonAttempt(a); return .failure(.cancelled) }
            pendingFrameAttempt = a
            cond.unlock()
            return .success(a)
        }.get()
        defer {   // no throw or nil leaves attempt/authorization residue behind
            cond.lock()
            if pendingFrameAttempt == attempt { pendingFrameAttempt = nil }
            frameAttempts.removeValue(forKey: attempt)
            if authorizedFrame?.attempt == attempt { authorizedFrame = nil }
            cond.unlock()
        }
        let outcome = ch.settlement.wait(for: attempt, timeout: ch.settleTimeout)
        guard outcome == .acked else { throw ExportLeaseSourceError.frameNotSettled(outcome) }
        if isCancelled { throw ExportLeaseSourceError.cancelled }
        // The present receipt: the run's book turns this request's exact target into the renderer-minted identity. The book is built once per binding
        // (lazy, here: after the reset settled and before this run's first present receipt; single-flight makes the slot race-free).
        let book: ExportPresentReceiptBook
        if let pb = presentBook, pb.binding == b { book = pb.book }
        else {
            guard let made = ch.makePresentBook?(b) else { throw ExportLeaseSourceError.presentBookUnknown }
            presentBook = (b, made); book = made
        }
        let target = ExportPresentTarget(runId: b.run.runId, exportEpoch: runEpoch, wireOrdinal: wireOrdinal, ptsNum: entry.ptsNum, ptsDen: entry.ptsDen)
        let receiptDeadline = ProcessInfo.processInfo.systemUptime + ch.sealTimeout
        let receipt: ExportPresentReceipt
        resolveReceipt: while true {
            if isCancelled { throw ExportLeaseSourceError.cancelled }
            guard let records = ch.presentRecords?() else { throw ExportLeaseSourceError.presentRecordsUnknown }
            switch book.receipt(for: target, records: records) {
            case .success(let r): receipt = r; break resolveReceipt
            case .failure(let why):
                switch why {
                case .noPresentedFrame, .notCompletedOK, .ptsMismatch:
                    // Present submit/completion is async (Photon audit): these three can be early reads of a present that lands a moment later
                    // (a live present can also look "fresh" before ours is submitted). The book is unchanged by a refusal, so a bounded retry is
                    // safe; a PERMANENT cause (nil record pts, wrong frame) ends typed when the budget runs out.
                    guard ProcessInfo.processInfo.systemUptime < receiptDeadline else { throw ExportLeaseSourceError.presentRefused(why) }
                    Thread.sleep(forTimeInterval: 0.005)
                default: throw ExportLeaseSourceError.presentRefused(why)
                }
            }
        }
        // The frozen request map is stored ONLY now: it carries the renderer-minted identity the receipt just bound, and the re-query below is bound to it.
        ch.noteRun?(b)
        ch.freezeRequest?(ExportSealFrozenRequest(owner: origin, runId: b.run.runId, attempt: attempt.raw, epoch: runEpoch, wireOrdinal: wireOrdinal, identity: receipt.identity, ptsUs: t.ptsUs, originUs: t.originUs))   // no lock held; the client only stores it
        cond.lock()
        if cancelled { cond.unlock(); throw ExportLeaseSourceError.cancelled }
        frameAttempts[attempt] = (receipt.identity, runEpoch, wireOrdinal)
        cond.unlock()
        guard let proof = runSealQuery(ch, epoch: runEpoch, wire: wireOrdinal) else { if isCancelled { throw ExportLeaseSourceError.cancelled }; throw ExportLeaseSourceError.chainSealUnknown }
        if isCancelled { throw ExportLeaseSourceError.cancelled }   // the seal query is bounded AND cancellable: a cancel landing during it is terminal
        guard proof.sealed, proof.owner == origin, proof.runId == b.run.runId, proof.epoch == runEpoch, proof.wireOrdinal == wireOrdinal, proof.identity == receipt.identity else { throw ExportLeaseSourceError.chainSealMismatch }
        try requireLeaseRun(b)   // run authorization: the bound run must still be the box's prepared run after the wait and the re-query
        // The exactly-once authorization is consumed BEFORE the readback: removing the attempt record licenses this one acquisition, and the receipt is verified against it.
        cond.lock()
        guard let issued = frameAttempts.removeValue(forKey: attempt), issued.identity == receipt.identity, issued.epoch == runEpoch else { cond.unlock(); throw ExportLeaseSourceError.frameRequestRefused }
        authorizedFrame = (attempt, receipt.identity, runEpoch)
        cond.unlock()
        let id = receipt.identity
        // With a reserved acquire wired, the run legs are read BEFORE the render (unknown = refused, nothing minted), and the renderer reserves its next mint right before its own render:
        // the reservation is taken after the seal wait, never at request time, because live presents mint meanwhile. Without it the frame is read through the inner source as before.
        var reserved: ExportReservedFrame?
        var epochLegs: ExportRendererEpochLegs?
        let lease: PhotonExportLeasedFrame?
        if let reserve = ch.reservedAcquire {
            guard let legs = ch.epochLegs?(b, origin) else { throw ExportLeaseSourceError.renderSnapshotUnknown }
            epochLegs = legs
            let deadline = ProcessInfo.processInfo.systemUptime + ch.sealTimeout
            reserved = try reserve(id, b, { ProcessInfo.processInfo.systemUptime < deadline && !self.isCancelled })
            lease = reserved?.frame
        } else {
            lease = try inner.acquireFrame(id, under: b)
        }
        do { try requireLeaseRun(b) } catch { if let lease { inner.releaseLease(lease) }; throw error }
        if isCancelled { if let lease { inner.releaseLease(lease) }; throw ExportLeaseSourceError.cancelled }   // a late readback across a cancel is returned exactly once, never handed out
        if let lease {
            let r = lease.receipt
            guard r.sessionID == receipt.identity.sessionID, r.sessionGeneration == receipt.identity.sessionGeneration, r.sequence == receipt.identity.sequence, r.surfaceRevision == receipt.identity.surfaceRevision,
                  r.runID == b.run.runId, r.exportEpoch == runEpoch else { inner.releaseLease(lease); throw ExportLeaseSourceError.frameReceiptMismatch }
            // Post-readback, BEFORE the lease is handed to the frame feed: this frame's expected legs, built from the reservation its own render consumed (never from the receipt, never a value
            // frozen for another frame), against the receipt's renderer-reported legs, consumed once. Any refusal hands the lease back exactly once.
            if let reserved, let epochLegs {
                let expectedLegs = ExportFrameExpectedLegs.make(reservation: reserved.reservation, identity: id, legs: epochLegs)
                if let refusal = ch.expectedLegsConsumer.consume(expectedLegs, receipt: r) {
                    inner.releaseLease(lease)
                    throw refusal == .snapshotUnknown ? ExportLeaseSourceError.renderSnapshotUnknown : ExportLeaseSourceError.renderSnapshotRefused(refusal)
                }
                // Activation targets: the receipt's sharp/grain targets against the targets the consumed reservation carried. A nil receipt target is unknown, never a pass.
                guard let rs = r.render.sharpTarget, let rg = r.render.grainTarget else { inner.releaseLease(lease); throw ExportLeaseSourceError.renderSnapshotUnknown }
                guard rs == reserved.reservation.sharpTarget, rg == reserved.reservation.grainTarget else { inner.releaseLease(lease); throw ExportLeaseSourceError.renderTargetMismatch }
            }
        }
        return lease
    }
    /// Runs the composition's seal re-query bounded by the channel's sealTimeout on a utility queue: the query may block on the wire; the WAITER
    /// never waits past the bound and cancel() wakes it promptly. The in-flight count is held by the background block until the query closure
    /// actually returns, so releasePending keeps reporting the outstanding query after a wake. Timeout and unreadable both answer nil
    /// (.chainSealUnknown); a late answer is dropped (the re-query is read-only) and its completion still ends the count.
    private func runSealQuery(_ ch: ExportFrameWireChannel, epoch: Int64, wire: Int) -> ExportFrameSealProof? {
        testHookBeforeSealRegistration?()
        let sem = DispatchSemaphore(value: 0)
        let resultBox = NSLock()
        var result: ExportFrameSealProof?
        // ONE cond transaction: the cancelled check, the in-flight count and the waiter registration are atomic — a cancel landing between
        // them can never strand the waiter for the full timeout; a cancelled adapter never starts the query at all.
        cond.lock()
        if cancelled { cond.unlock(); return nil }
        sealQueriesInFlight += 1; sealWaiter = sem
        cond.unlock()
        DispatchQueue.global(qos: .utility).async {
            let p = ch.requerySeal(epoch, wire)
            resultBox.lock(); result = p; resultBox.unlock()
            self.cond.lock(); self.sealQueriesInFlight -= 1; self.cond.unlock()
            sem.signal()
        }
        let timedOut = sem.wait(timeout: .now() + ch.sealTimeout) == .timedOut
        cond.lock(); if sealWaiter === sem { sealWaiter = nil }; cond.unlock()
        if timedOut { return nil }
        resultBox.lock(); defer { resultBox.unlock() }
        return result
    }
    /// Full shared binding validation: the caller's binding must be exactly the box's current prepared run.
    private func requireLeaseRun(_ b: ExportPreparedRun) throws {
        guard let r = box.preparedRun(), r == b else { throw ExportLeaseSourceError.bindingNotTheLeaseRun }
    }
}

// MARK: - ExportReadbackPixelSource
// Player/ExportReadbackPixelSource.swift
// The concrete `inner` PhotonExportPixelSource for ExportLeasePixelSource: the renderer-readback legs (acquireFrame, releaseLease, releasePending) come from
// ExportRendererReadbackAdapter unchanged; currentCapture and framePlan are caller legs (the preflight capture path and the SOURCE-side pts plan); cancel and
// noteFeedReleased are caller hooks run exactly once. Nothing here invents a value: a missing leg is a typed refusal, never a default.
// The plan is pts-only (option b): framePlan returns [ExportPtsPlanEntry], validated here against ExportPtsPlanContract (non-empty, positive denominators,
// strictly increasing exact rationals) AND the run's ExportWireTimeline (Lua bounds: first request not behind the reset clock, steps <= maxStepUs) — the
// timeline leg is the same resolved-timeline box the run's reset line and request wire timing read, so all three agree by construction.
// The epoch/confirm/run-context legs belong to ExportLeasePixelSource (its box and owner barrier); the lease never asks the inner source for them, so here they refuse typed / answer nil.
// The plan-ordinal acquire belongs to the lease too (the present receipt lives there); only the identity-keyed renderer acquire is served here.
// Uses: PhotonExportPixelSource, ExportRendererReadbackAdapter, ExportLookCapture, ExportPreparedRun, ExportPtsPlanEntry, ExportWireTimeline
// Engine: none (renderer-neutral; the Metal side is the adapter's handle)

public enum ExportReadbackSourceError: Error, Equatable {
    /// The lease owns this leg (epoch mint, ready confirm, plan-ordinal acquire); the inner source never answers it.
    case legNotOwned(String)
    /// The attempt was cancelled or the feed released: no further renderer work is started (a frame already leased is still returned through releaseLease).
    case closed
    /// The plan leg returned no frames: the source's presentation pts list must be positive.
    case emptyPlan
    /// An entry's rational pts has a non-positive denominator.
    case planPtsInvalid(index: Int)
    /// Presentation order violated: entry `index` is not strictly after its predecessor.
    case planNotStrictlyIncreasing(index: Int)
    /// The run's wire timeline leg answered with a typed failure: the plan cannot be judged against the reset clock.
    case timelineUnavailable(String)
}

public final class ExportReadbackPixelSource: PhotonExportPixelSource {
    public typealias CaptureLeg = () throws -> ExportLookCapture
    public typealias PlanLeg = (ExportPreparedRun) throws -> [ExportPtsPlanEntry]
    public typealias TimelineLeg = () throws -> ExportWireTimeline

    private let adapter: ExportRendererReadbackAdapter
    private let captureLeg: CaptureLeg
    private let planLeg: PlanLeg
    private let timelineLeg: TimelineLeg
    private let cancelHook: () -> Void
    private let releasedHook: () -> Void
    private let lock = NSLock()
    private var cancelled = false
    private var feedReleased = false

    /// - adapter: the renderer readback adapter (`ExportRendererReadbackAdapter(contract:handle:)` over `GorAVPlayerHost.exportReadbackHandle()`).
    /// - capture: a fresh look capture through the same path the preflight used (carries the real envelope epoch).
    /// - framePlan: the ordered pts-only presentation plan under the verified binding (the source file's own pts list). Validated here, never reordered or repaired.
    /// - wireTimeline: the run's RESOLVED wire timeline (the same value the reset line and the frame-channel wire timing read). Its validate(plan:) is
    ///   the Lua-bounds gate over the whole plan; a throw is mapped to .timelineUnavailable, never swallowed.
    /// - onCancel / onFeedReleased: attempt abandon and terminal teardown request; each runs at most once, outside this source's lock.
    public init(adapter: ExportRendererReadbackAdapter, capture: @escaping CaptureLeg, framePlan: @escaping PlanLeg,
                wireTimeline: @escaping TimelineLeg,
                onCancel: @escaping () -> Void = {}, onFeedReleased: @escaping () -> Void = {}) {
        self.adapter = adapter; self.captureLeg = capture; self.planLeg = framePlan; self.timelineLeg = wireTimeline
        self.cancelHook = onCancel; self.releasedHook = onFeedReleased
    }

    public func requestExportEpoch(runId: String) throws -> Int64 { throw ExportReadbackSourceError.legNotOwned("requestExportEpoch") }
    public func confirmExportReady(runId: String, exportEpoch: Int64) throws -> ExportPreparedRun { throw ExportReadbackSourceError.legNotOwned("confirmExportReady") }
    public func currentRunContext() -> ExportProducerRunContext? { nil }

    public func currentCapture() throws -> ExportLookCapture {
        try requireOpen()
        return try captureLeg()
    }

    public func framePlan(under binding: ExportPreparedRun) throws -> [ExportPtsPlanEntry] {
        try requireOpen()
        let plan = try planLeg(binding)
        try Self.validate(plan)
        do { try timelineLeg().validate(plan: plan) }
        catch let e as ExportReadbackSourceError { throw e }
        catch { throw ExportReadbackSourceError.timelineUnavailable("\(error)") }
        return plan
    }

    /// Non-empty, positive denominators, strictly increasing exact rational pts: ExportPtsPlanContract's rules, mapped
    /// onto this source's typed refusals (never a Double, never a wrapped compare).
    static func validate(_ plan: [ExportPtsPlanEntry]) throws {
        do { try ExportPtsPlanContract.validate(plan) }
        catch let e as ExportPtsPlanError {
            switch e {
            case .emptyPlan: throw ExportReadbackSourceError.emptyPlan
            case .ptsInvalid(let i): throw ExportReadbackSourceError.planPtsInvalid(index: i)
            case .notStrictlyIncreasing(let i): throw ExportReadbackSourceError.planNotStrictlyIncreasing(index: i)
            }
        }
    }

    /// The plan-ordinal acquire is the lease's leg (the present receipt lives there); the inner source never answers it.
    public func acquirePlannedFrame(_ entry: ExportPtsPlanEntry, at ordinal: Int, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame? {
        throw ExportReadbackSourceError.legNotOwned("acquirePlannedFrame")
    }

    public func acquireFrame(_ identity: PhotonExportFrameIdentity, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame? {
        try requireOpen()
        return try adapter.acquireFrame(identity, under: binding)
    }

    /// Always forwarded, also after cancel/release: the close-once return of a frame already leased is never gated.
    public func releaseLease(_ lease: PhotonExportLeasedFrame) { adapter.releaseLease(lease) }

    /// The renderer's own outstanding native borrows, never masked by cancel/release.
    public var releasePending: Bool { adapter.releasePending }

    public func cancel() {
        lock.lock(); let first = !cancelled; cancelled = true; lock.unlock()
        if first { cancelHook() }
    }

    public func noteFeedReleased() {
        lock.lock(); let first = !feedReleased; feedReleased = true; lock.unlock()
        if first { releasedHook() }
    }

    private func requireOpen() throws {
        lock.lock(); let closed = cancelled || feedReleased; lock.unlock()
        if closed { throw ExportReadbackSourceError.closed }
    }
}

// MARK: - ExportPresentReceipt.swift
// Player/ExportPresentReceipt.swift
// Host-side pieces for binding an export request to the frame the renderer REALLY presented (design relayed by Main: bind after present, option b; the file itself carries no authority): the plan carries only exact rational pts; the surface
// identity is minted by the renderer at present, read back from the renderer's own present-record table, compared with the request's exact target, and consumed once.
//  - ExportPtsPlanEntry / ExportPtsPlanContract: the pts-only plan (no identity) and its order checks.
//  - ExportPresentReceiptBook: per run/epoch, turns (target, renderer records snapshot) into a receipt naming the real identity, or a typed refusal. No identity is ever predicted.
//  - ExportWireTimeline: the microsecond wire legs (reset/request) from exact rationals; checked, never rounded, never defaulted. The wire field is a command; equality of the
//    exact rational stays the proof (PhotonPresentedRecordQuery.confirm is unchanged and still decides the ledger confirm).
// Needs from the tree (not defined here): a snapshot of the renderer's PhotonPresentedFrameRecord table through the readback handle (see the delivery note).
// Uses: PhotonPresentedFrameRecord, PhotonExportFrameIdentity
// Engine: none

// MARK: pts-only plan

public struct ExportPtsPlanEntry: Equatable, Sendable {
    public let ptsNum: Int64, ptsDen: Int64
    public let durationNum: Int64?, durationDen: Int64?
    public init(ptsNum: Int64, ptsDen: Int64, durationNum: Int64? = nil, durationDen: Int64? = nil) {
        self.ptsNum = ptsNum; self.ptsDen = ptsDen; self.durationNum = durationNum; self.durationDen = durationDen
    }
}

public enum ExportPtsPlanError: Error, Equatable {
    case emptyPlan
    case ptsInvalid(index: Int)
    case notStrictlyIncreasing(index: Int)
}

public enum ExportPtsPlanContract {
    /// Non-empty, positive denominators, strictly increasing exact rational pts (cross-multiplied with overflow checks; an overflow is a refusal, never a wrapped compare).
    public static func validate(_ plan: [ExportPtsPlanEntry]) throws {
        guard !plan.isEmpty else { throw ExportPtsPlanError.emptyPlan }
        for (i, e) in plan.enumerated() {
            guard e.ptsDen > 0 else { throw ExportPtsPlanError.ptsInvalid(index: i) }
            if i == 0 { continue }
            let p = plan[i - 1]
            let (l, o1) = p.ptsNum.multipliedReportingOverflow(by: e.ptsDen)
            let (r, o2) = e.ptsNum.multipliedReportingOverflow(by: p.ptsDen)
            guard !o1, !o2, l < r else { throw ExportPtsPlanError.notStrictlyIncreasing(index: i) }
        }
    }
}

// MARK: present receipt

/// One request's fixed target, taken BEFORE the render: the run/epoch/ordinal it belongs to and its exact rational pts.
public struct ExportPresentTarget: Equatable, Sendable {
    public let runId: String
    public let exportEpoch: Int64
    public let wireOrdinal: Int
    public let ptsNum: Int64, ptsDen: Int64
    public init(runId: String, exportEpoch: Int64, wireOrdinal: Int, ptsNum: Int64, ptsDen: Int64) {
        self.runId = runId; self.exportEpoch = exportEpoch; self.wireOrdinal = wireOrdinal; self.ptsNum = ptsNum; self.ptsDen = ptsDen
    }
}

/// The real present, bound to the request that asked for it. `identity` is exactly the renderer's record identity; the rational is the RECORD's, equal to the target's.
public struct ExportPresentReceipt: Equatable, Sendable {
    public let runId: String
    public let exportEpoch: Int64
    public let wireOrdinal: Int
    public let identity: PhotonExportFrameIdentity
    public let ptsNum: Int64, ptsDen: Int64
}

public enum ExportPresentRefusal: Error, Equatable {
    case targetInvalid                                   // non-positive denominator
    case foreignRun                                      // the target names another run or epoch than this book
    case ordinalReused(Int)                              // an ordinal at or below the last settled one
    case ordinalSkipped(expected: Int)                   // not the next ordinal
    case wrongSession                                    // records exist but none from the pinned session/generation
    case noPresentedFrame                                // nothing newer than the last settled present
    case ptsMismatch(newestSequence: UInt64)             // newer presents exist, none with the target's exact pts
    case ptsNotComparable                                // the exact compare overflowed: refused, never wrapped
    case ambiguous                                       // more than one distinct identity carries the target pts
    case recordConflict(PhotonExportFrameIdentity)       // one identity recorded with two different pts
    case notCompletedOK(PhotonExportFrameIdentity)       // the matching present did not complete OK
    case receiptReused(PhotonExportFrameIdentity)        // this identity already settled an earlier request
}

public final class ExportPresentReceiptBook {
    public let runId: String
    public let exportEpoch: Int64
    public let sessionID: String
    public let sessionGeneration: UInt64
    private let lock = NSLock()
    private var lastSequence: UInt64
    private var lastOrdinal = 0
    private var consumed = Set<PhotonExportFrameIdentity>()

    /// - session/generation: the renderer session the run exports (from the host's current session); records of any other session or generation are never receipts.
    /// - floorSequence: the renderer's last minted sequence at reset; presents at or below it are not this run's.
    public init(runId: String, exportEpoch: Int64, sessionID: String, sessionGeneration: UInt64, floorSequence: UInt64) {
        self.runId = runId; self.exportEpoch = exportEpoch; self.sessionID = sessionID; self.sessionGeneration = sessionGeneration
        self.lastSequence = floorSequence
    }

    /// Resolve one target against a snapshot of the renderer's present records. A refusal leaves the book unchanged (a retry with a fresher snapshot is allowed); a success settles the
    /// ordinal and the identity for good.
    public func receipt(for target: ExportPresentTarget, records: [PhotonPresentedFrameRecord]) -> Result<ExportPresentReceipt, ExportPresentRefusal> {
        lock.lock(); defer { lock.unlock() }
        guard target.ptsDen > 0 else { return .failure(.targetInvalid) }
        guard target.runId == runId, target.exportEpoch == exportEpoch else { return .failure(.foreignRun) }
        guard target.wireOrdinal > lastOrdinal else { return .failure(.ordinalReused(target.wireOrdinal)) }
        guard target.wireOrdinal == lastOrdinal + 1 else { return .failure(.ordinalSkipped(expected: lastOrdinal + 1)) }
        let pinned = records.filter { $0.identity.sessionID == sessionID && $0.identity.sessionGeneration == sessionGeneration }
        if pinned.isEmpty && !records.isEmpty { return .failure(.wrongSession) }
        func same(_ r: PhotonPresentedFrameRecord) -> Bool? {   // nil = not comparable (overflow); false also for an unrecorded rational
            guard let n = r.ptsNum, let d = r.ptsDen, d > 0 else { return false }
            let (l, o1) = n.multipliedReportingOverflow(by: target.ptsDen)
            let (rr, o2) = target.ptsNum.multipliedReportingOverflow(by: d)
            return o1 || o2 ? nil : l == rr
        }
        var matching: [PhotonPresentedFrameRecord] = []
        for r in pinned {
            guard let s = same(r) else { return .failure(.ptsNotComparable) }
            if s { matching.append(r) }
        }
        if let reused = matching.first(where: { consumed.contains($0.identity) }) { return .failure(.receiptReused(reused.identity)) }
        let fresh = pinned.filter { $0.identity.sequence > lastSequence }
        guard !fresh.isEmpty else { return .failure(.noPresentedFrame) }
        let freshMatching = matching.filter { $0.identity.sequence > lastSequence }
        guard !freshMatching.isEmpty else { return .failure(.ptsMismatch(newestSequence: fresh.map { $0.identity.sequence }.max()!)) }
        let ids = Set(freshMatching.map { $0.identity })
        guard ids.count == 1, let id = ids.first else { return .failure(.ambiguous) }
        // one identity, one rational: any record of this identity that disagrees with the target is a conflict, never resolved by picking one
        for r in pinned where r.identity == id {
            guard let s = same(r) else { return .failure(.ptsNotComparable) }
            if !s { return .failure(.recordConflict(id)) }
        }
        guard freshMatching.contains(where: { $0.submitted && $0.completed && $0.callbackOK && !$0.errored }) else { return .failure(.notCompletedOK(id)) }
        consumed.insert(id); lastSequence = id.sequence; lastOrdinal = target.wireOrdinal
        return .success(ExportPresentReceipt(runId: runId, exportEpoch: exportEpoch, wireOrdinal: target.wireOrdinal, identity: id,
                                             ptsNum: freshMatching[0].ptsNum!, ptsDen: freshMatching[0].ptsDen!))
    }
}

// MARK: wire timeline

/// How live film time relates to container pts. The caller states it from the source contract; nothing here picks one.
public enum ExportFilmClock: Equatable, Sendable {
    /// Film time = pts - the stream's exact start time (a rebased player clock). The origin leg is that start, in whole microseconds.
    case rebasedToStart(num: Int64, den: Int64)
    /// Film time = the container's own pts. The origin leg is 0.
    case absolute
}

public enum ExportWireTimingError: Error, Equatable {
    case denominatorInvalid
    case notWholeMicroseconds          // num/den s is not an integer number of microseconds: refused, never rounded
    case outOfSafeRange                // a leg, or pts - origin, is not an exact JSON-safe integer (|v| <= 2^53 - 1)
    case leadOutOfBounds               // reset must not be ahead of the first request and at most maxStepUs behind it
    case stepOutOfBounds(index: Int)   // consecutive requests must not go backward or exceed maxStepUs
}

public struct ExportWireTimeline: Equatable, Sendable {
    public static let safeMax: Int64 = 9_007_199_254_740_991
    public let originUs: Int64
    public let resetPtsUs: Int64
    public let maxStepUs: Int64

    static func micros(_ num: Int64, _ den: Int64) throws -> Int64 {
        guard den > 0 else { throw ExportWireTimingError.denominatorInvalid }
        // num/den s * 1e6, reduced first so a representable value never overflows the intermediate product. A remainder is rounded to the NEAREST microsecond (half away
        // from zero): owner run 2026-12-01 00:00, AVI source at time base 1/24 (41666.67 us per frame) refused as notWholeMicroseconds. These values only address the mpv
        // scripts (photon-export-req, a microsecond wire); the encoder and the present receipts keep the exact rationals (ExportPtsPlanEntry), never these.
        func gcd(_ a: Int64, _ b: Int64) -> Int64 { var x = a, y = b; while y != 0 { (x, y) = (y, x % y) }; return x }
        let g = gcd(1_000_000, den), d2 = den / g, m = 1_000_000 / g
        let (p, o) = (num / d2).multipliedReportingOverflow(by: m)
        guard !o else { throw ExportWireTimingError.outOfSafeRange }
        let r = num % d2
        if r == 0 { return p }
        let (t, o2) = r.multipliedReportingOverflow(by: m)   // |r| < d2, so |t| < d2 * m = den * 1e6 / g
        guard !o2 else { throw ExportWireTimingError.outOfSafeRange }
        var s = t / d2
        let rem = t % d2
        if 2 * rem.magnitude >= UInt64(d2) { s += t < 0 ? -1 : 1 }
        let (q, o3) = p.addingReportingOverflow(s)
        guard !o3 else { throw ExportWireTimingError.outOfSafeRange }
        return q
    }
    static func safe(_ v: Int64) throws -> Int64 {
        guard v >= -safeMax && v <= safeMax else { throw ExportWireTimingError.outOfSafeRange }
        return v
    }

    /// - clock: the film-time convention (source contract), supplied by the caller.
    /// - anchorPts: where the reset clock sits, as an exact rational: it must be known BEFORE the plan freezes (reset is emitted first), so it is the video stream's exact source start time
    ///   (ExportPacketTimeline.startTimeSeconds, ExportEncodePipeline.swift:197), never a plan entry. `validate(plan:)` then checks the real first request against it when the plan freezes.
    /// - resetLeadUs: how far the reset clock sits behind the anchor (0 = at it); must be within 0...maxStepUs (the script's photon-export-max-step-us, default 1_000_000).
    public init(clock: ExportFilmClock, anchorPtsNum: Int64, anchorPtsDen: Int64, resetLeadUs: Int64 = 0, maxStepUs: Int64 = 1_000_000) throws {
        guard maxStepUs > 0, resetLeadUs >= 0, resetLeadUs <= maxStepUs else { throw ExportWireTimingError.leadOutOfBounds }
        let origin: Int64
        switch clock {
        case .absolute: origin = 0
        case .rebasedToStart(let n, let d): origin = try Self.safe(try Self.micros(n, d))
        }
        let first = try Self.safe(try Self.micros(anchorPtsNum, anchorPtsDen))
        let (reset, o) = first.subtractingReportingOverflow(resetLeadUs)
        guard !o else { throw ExportWireTimingError.outOfSafeRange }
        _ = try Self.safe(reset)
        for v in [first, reset] {   // the Lua side needs pts - origin to stay a safe integer too
            let (rel, ov) = v.subtractingReportingOverflow(origin)
            guard !ov else { throw ExportWireTimingError.outOfSafeRange }
            _ = try Self.safe(rel)
        }
        self.originUs = origin; self.resetPtsUs = reset; self.maxStepUs = maxStepUs
    }

    /// The reset line's legs (ptsUs, originUs).
    public var resetTiming: (ptsUs: Int64, originUs: Int64) { (resetPtsUs, originUs) }

    /// A request's legs: the ABSOLUTE pts in whole microseconds and this epoch's origin.
    public func requestTiming(ptsNum: Int64, ptsDen: Int64) throws -> (ptsUs: Int64, originUs: Int64) {
        let p = try Self.safe(try Self.micros(ptsNum, ptsDen))
        let (rel, o) = p.subtractingReportingOverflow(originUs)
        guard !o else { throw ExportWireTimingError.outOfSafeRange }
        _ = try Self.safe(rel)
        return (p, originUs)
    }

    /// The Lua bounds over a whole plan: the first request not behind the reset clock and at most maxStepUs ahead of it, then each step >= 0 and <= maxStepUs. Run before Start.
    public func validate(plan: [ExportPtsPlanEntry]) throws {
        var prev = resetPtsUs
        for (i, e) in plan.enumerated() {
            let p = try requestTiming(ptsNum: e.ptsNum, ptsDen: e.ptsDen).ptsUs
            let (step, o) = p.subtractingReportingOverflow(prev)
            // i > 0: two planned frames must stay two distinct wire times after the microsecond rounding (a 0 step would name one request twice): refused, never merged.
            guard !o, step >= 0, step <= maxStepUs, i == 0 || step > 0 else { throw ExportWireTimingError.stepOutOfBounds(index: i) }
            prev = p
        }
    }
}

// MARK: - ExportRendererReadbackAdapter.swift
// Sources/gor/Player/ExportRendererReadbackAdapter.swift
// The thin gor-side adapter for the gorav rgba16Unorm renderer readback binding (architect 2026-11-26).
// The renderer module (GorAVMetalPresenter) can never import gor types, so the binding returns GorAVCore's
// renderer-neutral receipt/payload/close token; this adapter is the ONLY mapping of that result onto the
// producer feed lease (PhotonExportLeasedFrame through the PhotonExportPixelSource seam's frame legs):
//   acquireFrame -> the binding call with the bound run's legs; the receipt's run legs must name THIS binding
//     (a mismatch is a typed error and the frame's token is closed at once - never leaked);
//   releaseLease -> the close token routed back to the renderer's close-once hook (success and failure alike,
//     exactly as the producer's close-once contract demands);
//   releasePending -> the renderer's outstanding native borrows (bounded-poll timeouts held for GPU completion).
// The renderer itself is injected as closures, so this file adds no GorAVMetalPresenter dependency to the gor
// target; the engine shell (which owns the MetalRenderer) wires the three closures. The readback refusal surface
// is the adapter's own typed error carrying the contract's Refusal unchanged - never re-labeled.
// Uses: PhotonExportReadbackContract, PhotonExportRunOutcome, ExportPreparedRun, PhotonExportProducerError
// Engine: gorav (renderer binding); this file is the mapping, not the render.

public enum ExportRendererAdapterError: Error, Equatable {
    /// The binding refused the frame on the qualified contract (overlay/alpha/route legs), carried unchanged.
    case readbackRefused(PhotonExportReadbackContract.Refusal)
    /// The frame was not producible for a non-contract reason (sealed/stale/render failure/budget).
    case unavailable(PhotonExportUnavailable)
    /// The bounded poll expired; staging/lease stay held by the renderer until real GPU completion. A retry is a
    /// NEW acquire of the same identity, never an assumption about the pending teardown.
    case teardownPending
    /// The receipt's run legs do not name the binding this acquire ran under (the token was closed, not leaked).
    case receiptRunMismatch
    /// E1 exact legs: no next-mint reservation could be taken (photon off, stale activation, producer not initialized, counter exhausted) or the reserved readback entry is not wired: nothing was rendered.
    case reservationUnavailable
}

/// One E1 frame rendered under its OWN next-mint reservation. The reservation is the one the renderer's mint transaction actually checked and consumed (the retry's, when the first went stale),
/// so the caller derives the expected legs from it - never from the receipt being judged and never from a value frozen for another frame.
public struct ExportReservedFrame {
    public let frame: PhotonExportLeasedFrame
    public let reservation: PhotonExportNextMintReservation
}

public final class ExportRendererReadbackAdapter {
    /// The binding call: (frame identity legs, qualified contract, runId, exportEpoch, single-use
    /// authorization) -> the typed outcome. The authorization is minted by the same ledger that mints the
    /// frame's close token and is consumed exactly once by the run; its run/epoch labels stay caller-claimed.
    public typealias Readback = (PhotonExportFrameIdentity, PhotonExportReadbackContract, String, Int64?,
                                 PhotonExportAuthorization) -> PhotonExportRunOutcome
    /// The renderer's close-once token hook. false (unknown/double close) is counted by the renderer's ledger.
    public typealias CloseToken = (PhotonExportCloseToken) -> Bool
    public typealias ReleasePending = () -> Bool
    /// The ledger's single-use authorization hooks (mint / prompt-release of an unused one).
    public typealias Authorize = (String, Int64?) -> PhotonExportAuthorization?
    public typealias CancelAuthorization = (PhotonExportAuthorization) -> Bool

    private let contract: PhotonExportReadbackContract
    private let readback: Readback
    private let closeToken: CloseToken
    private let pending: ReleasePending
    private let authorizeHook: Authorize
    private let cancelHook: CancelAuthorization
    /// E1 per-frame exact-legs readback entry: the same call as `Readback` plus the next-mint reservation. nil = not wired (the reserved acquire fails closed, `.reservationUnavailable`).
    public typealias ReservedReadback = (PhotonExportFrameIdentity, PhotonExportReadbackContract, String, Int64?,
                                         PhotonExportAuthorization, PhotonExportNextMintReservation) -> PhotonExportRunOutcome
    private let reservedReadback: ReservedReadback?

    public init(contract: PhotonExportReadbackContract, readback: @escaping Readback,
                closeToken: @escaping CloseToken, releasePending: @escaping ReleasePending,
                authorize: @escaping Authorize, cancelAuthorization: @escaping CancelAuthorization,
                reservedReadback: ReservedReadback? = nil) {
        self.reservedReadback = reservedReadback
        self.contract = contract; self.readback = readback
        self.closeToken = closeToken; self.pending = releasePending
        self.authorizeHook = authorize; self.cancelHook = cancelAuthorization
    }

    /// The adapter over the renderer owner's handle (`GorAVPlayerHost.exportReadbackHandle()`): every hook is the handle's own; the plain `readback` stays unwired (nil reserved-less entry is not used by
    /// E1) so only `acquireReservedFrame` can render, always under a next-mint reservation.
    public convenience init(contract: PhotonExportReadbackContract, handle: PhotonExportReadbackHandle) {
        self.init(contract: contract, readback: { _, _, _, _, _ in .unavailable(.unauthorized) },
                  closeToken: handle.closeToken, releasePending: handle.releasePending,
                  authorize: handle.authorize, cancelAuthorization: handle.cancelAuthorization,
                  reservedReadback: handle.readback)
    }
    /// The reservation source for `acquireReservedFrame` when the adapter was built from a handle.
    public static func reserve(_ handle: PhotonExportReadbackHandle) -> () -> PhotonExportNextMintReservation? { handle.reserveNextMint }

    /// Mint one single-use readback authorization for a request under this binding's run legs.
    public func authorize(under binding: ExportPreparedRun) -> PhotonExportAuthorization? {
        authorizeHook(binding.run.runId, binding.run.exportEpoch)
    }
    /// Prompt release of an UNUSED authorization (cancel path). The caller owns the request until the
    /// renderer's native target/borrower completion; cancel settles only the authorization.
    @discardableResult
    public func cancelAuthorization(_ authorization: PhotonExportAuthorization) -> Bool {
        cancelHook(authorization)
    }

    /// The frame leg for a PhotonExportPixelSource implementation: acquire EXACTLY this identity/revision under
    /// this binding. nil = no such surface (the seam's typed frame-missing shape); refusals and unavailability are
    /// thrown typed; teardownPending is thrown, never hidden as a missing frame.
    public func acquireFrame(_ identity: PhotonExportFrameIdentity, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame? {
        // One single-use authorization per acquire (per readback REQUEST), minted by the same ledger that
        // will mint the frame's close token; mint exhaustion is a typed unavailability.
        guard let authorization = authorize(under: binding) else {
            throw ExportRendererAdapterError.unavailable(.tokenLedgerExhausted)
        }
        // Idempotent settle: a consumed ticket's cancel is a no-op, an unused ticket is released - nothing leaks.
        defer { _ = cancelHook(authorization) }
        switch readback(identity, contract, binding.run.runId, binding.run.exportEpoch, authorization) {
        case .ok(let frame):
            guard frame.receipt.runID == binding.run.runId, frame.receipt.exportEpoch == binding.run.exportEpoch else {
                if let t = frame.closeToken { _ = closeToken(t) }
                throw ExportRendererAdapterError.receiptRunMismatch
            }
            return frame
        case .refused(let r): throw ExportRendererAdapterError.readbackRefused(r)
        case .unavailable(.noSuchFrame): return nil
        case .unavailable(let u): throw ExportRendererAdapterError.unavailable(u)
        case .teardownPending: throw ExportRendererAdapterError.teardownPending
        }
    }

    /// E1 per-frame exact legs: reserve (renderer owner, immediately before the render, never at request time: the seal wait can be long and live presents mint meanwhile) -> ONE readback that
    /// check-and-consumes it inside the renderer's mint transaction. Only a pure `revisionMoved` is retried, at most once and only while `withinDeadline()`; each attempt has its own single-use
    /// authorization and its own fresh reservation, and a stale attempt published nothing (no token, no payload, no receipt). A second stale, or any other stale reason (token/epoch/target drift,
    /// exhausted counter), is thrown typed. No pause, no present stop. nil = no such surface (as `acquireFrame`).
    public func acquireReservedFrame(_ identity: PhotonExportFrameIdentity, under binding: ExportPreparedRun,
                                     reserve: () -> PhotonExportNextMintReservation?,
                                     withinDeadline: () -> Bool = { true }) throws -> ExportReservedFrame? {
        guard let reservedReadback else { throw ExportRendererAdapterError.reservationUnavailable }
        var attempt = 0
        while true {
            guard let reservation = reserve() else { throw ExportRendererAdapterError.reservationUnavailable }
            guard let authorization = authorize(under: binding) else { throw ExportRendererAdapterError.unavailable(.tokenLedgerExhausted) }
            let outcome = reservedReadback(identity, contract, binding.run.runId, binding.run.exportEpoch, authorization, reservation)
            _ = cancelHook(authorization)   // idempotent settle: consumed = no-op, unused = released
            switch outcome {
            case .ok(let frame):
                guard frame.receipt.runID == binding.run.runId, frame.receipt.exportEpoch == binding.run.exportEpoch else {
                    if let t = frame.closeToken { _ = closeToken(t) }
                    throw ExportRendererAdapterError.receiptRunMismatch
                }
                return ExportReservedFrame(frame: frame, reservation: reservation)
            case .refused(let r): throw ExportRendererAdapterError.readbackRefused(r)
            case .unavailable(.noSuchFrame): return nil
            case .unavailable(.staleRenderSnapshot(.revisionMoved)) where attempt == 0 && withinDeadline():
                attempt += 1
            case .unavailable(let u): throw ExportRendererAdapterError.unavailable(u)
            case .teardownPending: throw ExportRendererAdapterError.teardownPending
            }
        }
    }

    /// The producer feed lease's close-once return: routes the frame's close token back to the renderer. Frames
    /// without a token (pre-token producers) are simply dropped - ARC owns their payload.
    public func releaseLease(_ lease: PhotonExportLeasedFrame) {
        if let t = lease.closeToken { _ = closeToken(t) }
    }

    /// The renderer's outstanding native borrows (GPU completion holds), aggregated into the feed's
    /// releasePending by the owning source.
    public var releasePending: Bool { pending() }
}

// MARK: - ExportFrameChannelFactory.swift
// Player/ExportFrameChannelFactory.swift: frame-channel factory, host producers, frame settlement (merged, pure move)


// MARK: - ExportFrameChannelFactory
// Player/ExportFrameChannelFactory.swift
// Builds the per-run frame wire channel from the controller legs: the wire emitter bound to the owner-queue line mint, the settlement tracker, one seal registry + seal query
// client (poll and dirty read over tagged get_property lines), and exact-or-nil wire timing. The renderer-side producers (reserved acquire, epoch legs, ledger proof) are
// parameters: nothing here derives them, and every absent one keeps its fail-closed default.
// Uses: ExportControllerLegs, ExportFrameWireChannel, ExportFrameSettlement, ExportSealQueryClient, ExportSealQueryRegistry, ExportWireEmitter
// Engine: none

public final class ExportFrameChannelFactory {
    public static let sealProperty = "user-data/photon/chain-seal"
    public static let dirtyProperty = "user-data/photon/chain-dirty"

    private let runId: () -> String?
    private let settlement: ExportFrameSettlement
    private let timeline: () -> ExportWireTimeline?
    private let sealIdBlock: Range<Int>
    private let dirtyIdBlock: Range<Int>
    private let sealBudget: TimeInterval
    private let now: () -> TimeInterval
    private let requiredScripts: Set<String>
    private let settleTimeout: TimeInterval
    private let sealTimeout: TimeInterval
    private let reservedAcquire: ExportFrameWireChannel.ReservedAcquire?
    private let epochLegs: ExportFrameWireChannel.EpochLegs?
    private let presentRecords: (() -> [PhotonPresentedFrameRecord]?)?
    private let makePresentBook: ((ExportPreparedRun) -> ExportPresentReceiptBook?)?
    private let ledgerConfirmsFor: ((ExportPreparedRun) -> (ExportSealFrozenRequest) -> Bool)?
    private let lock = NSLock()
    private var client: ExportSealQueryClient?
    private var currentLegs: ExportControllerLegs?
    private var currentRun: ExportPreparedRun?

    /// ONE instance per app launch: the seal client and its request ids are created at the first channel and live on, so a request id is never issued twice in a launch
    /// (a late reply of an earlier run can never match a later run's poll). Every later run re-points the client's legs and starts a new frozen generation.
    /// - runId: the accepted load receipt's run id of the run being built (the line mint's run scope); read at each line.
    /// - timeline: the run's RESOLVED wire timeline (nil until the plan read resolves it at backend creation): the reset line and every frame request
    ///   take their legs from this one value, so reset and requests agree by construction. nil answer = timingNotRepresentable, never a default origin.
    /// - sealIdBlock / dirtyIdBlock: disjoint request-id blocks owned by this client (checked by the client's precondition). No default: the connection owns id allocation.
    /// - reservedAcquire / epochLegs: renderer-side producers; nil keeps the channel on the legacy readback with no photon snapshot claim / refuses every frame as unknown.
    /// - ledgerConfirmsFor: builds the renderer-ledger proof for ONE prepared run (the run is bound by the channel at each request, before its seal query). nil, or a request before any run was bound,
    ///   shows nothing: no seal proof is produced until a real producer is supplied.
    public init(runId: @escaping () -> String?, settlement: ExportFrameSettlement, timeline: @escaping () -> ExportWireTimeline?,
                sealIdBlock: Range<Int>, dirtyIdBlock: Range<Int>, sealBudget: TimeInterval = 2, now: @escaping () -> TimeInterval,
                requiredScripts: Set<String> = ExportBarrierScripts.required, settleTimeout: TimeInterval = 10, sealTimeout: TimeInterval = 2,
                reservedAcquire: ExportFrameWireChannel.ReservedAcquire? = nil, epochLegs: ExportFrameWireChannel.EpochLegs? = nil,
                presentRecords: (() -> [PhotonPresentedFrameRecord]?)? = nil,
                makePresentBook: ((ExportPreparedRun) -> ExportPresentReceiptBook?)? = nil,
                ledgerConfirmsFor: ((ExportPreparedRun) -> (ExportSealFrozenRequest) -> Bool)? = nil) {
        self.runId = runId; self.settlement = settlement; self.timeline = timeline; self.sealIdBlock = sealIdBlock; self.dirtyIdBlock = dirtyIdBlock
        self.sealBudget = sealBudget; self.now = now; self.requiredScripts = requiredScripts; self.settleTimeout = settleTimeout; self.sealTimeout = sealTimeout
        self.reservedAcquire = reservedAcquire; self.epochLegs = epochLegs; self.presentRecords = presentRecords; self.makePresentBook = makePresentBook
        self.ledgerConfirmsFor = ledgerConfirmsFor
    }

    /// The `ExportStartInputs.makeFrameChannel` shape. The first call creates the launch's registry and client; every call re-points them at these legs and
    /// closes any query of the previous run. nil = no channel (empty runId or an overlapping/empty id block): the frame wire stays closed.
    public func makeExportFrameChannel(legs: ExportControllerLegs) -> ExportFrameWireChannel? {
        guard let rid = runId(), !rid.isEmpty, !sealIdBlock.isEmpty, !dirtyIdBlock.isEmpty,
              ExportSealQueryClient.dirtyBlockIsDisjoint(dirtyIdBlock, from: sealIdBlock) else { return nil }
        lock.lock()
        currentLegs = legs; currentRun = nil
        let existing = client
        lock.unlock()
        let c = existing ?? makeClient()
        lock.lock(); if client == nil { client = c }; let shared = client!; lock.unlock()
        shared.invalidate(.epochChanged)
        let mint = legs.enqueueLine, wire = legs.wire, runIdNow = runId
        let emitter = ExportWireEmitter(enqueue: { line in
            let owner = wire.currentOwner()
            return mint(line, owner?.session ?? "", owner?.opening ?? 0, runIdNow(), nil)
        })
        let tl = timeline
        var channel = ExportFrameWireChannel.composed(emitter: emitter, settlement: settlement, sealClient: shared, requiredScripts: requiredScripts,
                                               settleTimeout: settleTimeout, sealTimeout: sealTimeout,
                                               wireTiming: { entry in tl().flatMap { try? $0.requestTiming(ptsNum: entry.ptsNum, ptsDen: entry.ptsDen) } },
                                               reservedAcquire: reservedAcquire, epochLegs: epochLegs)
        channel.noteRun = { [weak self] b in self?.bindRun(b) }
        channel.presentRecords = presentRecords
        channel.makePresentBook = makePresentBook
        return channel
    }
    private func bindRun(_ b: ExportPreparedRun) { lock.lock(); currentRun = b; lock.unlock() }
    /// The seal client's ledger leg: false without a bound run or a producer.
    func confirmLedger(_ f: ExportSealFrozenRequest) -> Bool {
        lock.lock(); let b = currentRun; lock.unlock()
        guard let b, let make = ledgerConfirmsFor else { return false }
        return make(b)(f)
    }
    private func legsNow() -> ExportControllerLegs? { lock.lock(); defer { lock.unlock() }; return currentLegs }
    private func makeClient() -> ExportSealQueryClient {
        func poll(_ property: String, _ id: Int, _ f: ExportSealFrozenRequest) -> Bool {
            guard let l = legsNow() else { return false }
            return l.enqueueLine(Self.pollLine(property: property, id: id), f.owner.session, f.owner.opening, f.runId, f.attempt)
        }
        return ExportSealQueryClient(
            registry: ExportSealQueryRegistry(idRange: sealIdBlock), budget: sealBudget, now: now,
            enqueuePoll: { id, f in poll(Self.sealProperty, id, f) },
            currentOwner: { [unowned self] in self.legsNow().flatMap { l in l.ownerQueue.sync { l.wire.requestOrigin() } } },
            currentRunId: { [unowned self] in self.legsNow().flatMap { l in l.ownerQueue.sync { l.wire.currentOwner()?.receiptRunId } } },
            ledgerConfirms: { [unowned self] f in self.confirmLedger(f) },
            dirtyIdRange: dirtyIdBlock, enqueueDirtyPoll: { id, f in poll(Self.dirtyProperty, id, f) })
    }

    /// Owner queue: a reply whose request id belongs to the current client. false = not ours (or no client).
    public func handleReply(_ obj: [String: Any]) -> Bool {
        lock.lock(); let c = client; lock.unlock()
        return c?.handleReply(obj) ?? false
    }
    /// Terminal invalidation (cancel, unload, reconnect, load change, epoch change).
    public func invalidate(_ why: ExportSealQueryRegistry.Invalidation) {
        lock.lock(); let c = client; lock.unlock()
        c?.invalidate(why)
    }

    /// One tagged get_property line (canonical JSON, the property is a fixed constant).
    static func pollLine(property: String, id: Int) -> String {
        "{\"command\":[\"get_property\",\"\(property)\"],\"request_id\":\(id)}"
    }
}

// MARK: - ExportHostProducers
// Player/ExportHostProducers.swift
// The host-side assembly of the E1 frame channel's real producers from the renderer handle and the host's owner reads: the reserved acquire, the epoch legs, the renderer-ledger proof
// for the bound run, the contract closure, and the factory that carries them. Nothing here invents a value: every leg is a caller closure or a
// handle call, and each missing one leaves the fail-closed default (no reservation, no legs, no ledger confirmation, no contract).
// Uses: ExportFrameChannelFactory, ExportE1FrameProducers, ExportLedgerConfirms, ExportRendererReadbackAdapter, PhotonExportMpvLabels
// Engine: MPVCommand (id blocks)

public enum ExportHostProducers {
    /// The contract closure for a job: the decoded mpv colour strings of THIS load, the ffprobe source `color_transfer` tag (it decides; the mpv gamma is only a consistency read), the owner's
    /// HDR/EDR facts and a REQUIRED overlay policy. It is `ExportE1FrameProducers.contract`, unchanged: nil = refused (a nil decoded signal, an unknown or mismatching tag, an HDR/EDR condition or an
    /// unresolved overlay policy), and `refusal` receives the typed reason (a transfer refusal carries both tags) so the host can print it. No value is guessed here.
    public static func contract(decoded: @escaping () -> ExportDecodedSignal?, ffprobeTransfer: @escaping () -> String?,
                                hdrSignalPresent: @escaping () -> Bool, edrArm: @escaping () -> Bool,
                                overlayPolicy: PhotonExportReadbackContract.OverlayPolicy, outputRaster: PhotonExportRaster,
                                refusal: @escaping (PhotonExportReadbackContract.Refusal) -> Void = { _ in }) -> () -> PhotonExportReadbackContract? {
        ExportE1FrameProducers.contract(decoded: decoded, ffprobeTransfer: ffprobeTransfer, hdrSignalPresent: hdrSignalPresent, edrArm: edrArm,
                                        overlayPolicy: overlayPolicy, outputRaster: outputRaster, refusal: refusal)
    }

    /// E1 reserve-and-acquire for the channel: the renderer owner's reservation is taken inside the handle after the seal wait, and the per-call deadline is the channel's.
    public static func reservedAcquire(adapter: ExportRendererReadbackAdapter, handle: PhotonExportReadbackHandle) -> ExportFrameWireChannel.ReservedAcquire {
        { identity, binding, withinDeadline in
            try adapter.acquireReservedFrame(identity, under: binding, reserve: ExportRendererReadbackAdapter.reserve(handle), withinDeadline: withinDeadline)
        }
    }

    /// The epoch legs for one request. `ownerFence` is the owner-queue accepted-load read (session/opening/path/receipt run/connection epoch). The fence must still be the request's origin
    /// (same session, opening and connection epoch); any difference, or an unreadable fence, is unknown (nil), never a repaired value.
    public static func epochLegs(ownerFence: @escaping () -> ExportProbeFence?, raster: PhotonExportRaster) -> ExportFrameWireChannel.EpochLegs {
        { binding, origin in
            guard let fence = ownerFence(), fence.session == origin.session, fence.opening == origin.opening, fence.connectionEpoch == origin.connectionEpoch else { return nil }
            return ExportE1FrameProducers.epochLegs(binding: binding, owner: fence, raster: raster)
        }
    }

    /// The ledger leg for the seal client: built per prepared run by the factory at bind time. Renderer-side confirmation only through the handle's own present record.
    public static func ledgerConfirmsFor(handle: PhotonExportReadbackHandle) -> (ExportPreparedRun) -> (ExportSealFrozenRequest) -> Bool {
        { binding in ExportLedgerConfirms.make(binding: binding, handle: handle) }
    }

    /// The per-launch factory with every producer wired from the handle. One instance per launch (the seal client and its request ids live as long as the factory).
    static func frameChannelFactory(handle: PhotonExportReadbackHandle, adapter: ExportRendererReadbackAdapter,
                                           ownerFence: @escaping () -> ExportProbeFence?, raster: PhotonExportRaster,
                                           runId: @escaping () -> String?, settlement: ExportFrameSettlement,
                                           timeline: @escaping () -> ExportWireTimeline?,
                                           sessionFloor: @escaping () -> PhotonPresentSessionFloor?,
                                           sealIdBlock: Range<Int> = PersistentEventConnection.sealQueryIdRange, dirtyIdBlock: Range<Int> = PersistentEventConnection.sealDirtyQueryIdRange,
                                           now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) -> ExportFrameChannelFactory {
        ExportFrameChannelFactory(runId: runId, settlement: settlement, timeline: timeline, sealIdBlock: sealIdBlock, dirtyIdBlock: dirtyIdBlock, now: now,
                                  reservedAcquire: reservedAcquire(adapter: adapter, handle: handle),
                                  epochLegs: epochLegs(ownerFence: ownerFence, raster: raster),
                                  presentRecords: { handle.presentRecords() },
                                  makePresentBook: { binding in
                                      guard let floor = sessionFloor(), let epoch = binding.run.exportEpoch else { return nil }
                                      return ExportPresentReceiptBook(runId: binding.run.runId, exportEpoch: epoch, sessionID: floor.sessionID,
                                                                      sessionGeneration: floor.sessionGeneration, floorSequence: floor.lastSequence)
                                  },
                                  ledgerConfirmsFor: ledgerConfirmsFor(handle: handle))
    }
}

// MARK: - ExportFrameSettlement
// Player/ExportFrameSettlement.swift
// Tracks the per-script ACK or fail of ONE wire request (epoch, wire ordinal) and waits for the full set under an immutable attempt ID; no chain seal, no readback.
// Uses: ExportWireOrdinal, ExportRunValidation
// Engine: none

/// The immutable identity of ONE begun request. Minted once per begin, monotonically, never reused within this tracker: every waiter is bound to exactly one
/// attempt, and an attempt is consumed by exactly one wait. The wire carries no attempt label, so the tracker's own guarantees are what keep a stale callback
/// from completing a later request: (epoch, wire ordinal) pairs are never reused (begin refuses a pair that is not strictly newer than every begun pair), and
/// a wait that names anything but the CURRENT pending attempt gets .noPending without observing or consuming anything.
public struct ExportFrameAttempt: Equatable, Hashable {
    public let raw: UInt64
    public init(raw: UInt64) { self.raw = raw }
}

/// Per-frame request settlement as the wire reports it: every required script must send photon-export-ack for exactly (epoch, wire ordinal). A fail for the pending request ends it. ACK/fail for any other
/// epoch or ordinal is ignored (counted), never matched by "close enough". Scripts are not ordered with respect to each other. ALL-SCRIPTS-ACKED IS NOT CAPTURE SETTLEMENT: the chain seal and frame identity must
/// still be re-queried and verified before readback (the re-query stage lives in the lease pixel source's frame path; `chainSealVerified` stays unknown here). A reconnect or a new epoch never derives an ACK: the caller abandons the pending request.
public final class ExportFrameSettlement {
    public enum Outcome: Equatable { case acked, failed(script: String), timedOut(missing: Set<String>), abandoned, noPending }
    private let cond = NSCondition()
    private var attemptSerial: UInt64 = 0
    private var pending: (attempt: ExportFrameAttempt, epoch: Int64, wire: Int, required: Set<String>)?
    private var acked: Set<String> = []
    private var failedScript: String?
    private var abandonedFlag = false
    /// Exactly one waiter may observe an attempt: claimed by the first wait that names the current pending attempt, reset by every begin. A second
    /// concurrent waiter for the same attempt gets .noPending and never observes or clears anything.
    private var waiterClaimed = false
    /// The highest (epoch, wire ordinal) ever begun, compared lexicographically: a begun pair is NEVER reused, so a late callback from an older attempt can
    /// never match a later request that happens to carry the same numbers (the lease box's epoch floor is the cross-lifetime authority; this is the tracker's own belt).
    private var highest: (epoch: Int64, wire: Int)?
    public private(set) var ignored = 0
    /// The currently pending attempt, if any. Observation only (composition tag building); never a settlement verdict.
    public var pendingAttempt: ExportFrameAttempt? { cond.lock(); defer { cond.unlock() }; return pending?.attempt }
    /// Whether a request is pending. Observation only.
    public var hasPending: Bool { cond.lock(); defer { cond.unlock() }; return pending != nil }
    /// Whether the pending attempt has been claimed by its (single) waiter. Observation only.
    public var hasWaiter: Bool { cond.lock(); defer { cond.unlock() }; return pending != nil && waiterClaimed }

    public init() {}
    /// TEST SEAM (internal, not public API): seeds the attempt serial so exhaustion is reachable without 2^64 begins.
    init(attemptSerialSeed: UInt64) { attemptSerial = attemptSerialSeed }
    /// TEST SEAMS (internal, test instrumentation only): onWaiterParked runs with the lock held right before a waiter blocks (it must NOT block or take
    /// another lock: it is a callback-under-lock by contract, admission instrumentation only); onWaiterWoke runs UNLOCKED after every wake, before the
    /// waiter re-evaluates (it may block). Neither hook changes settlement state; product behavior is identical with both nil.
    var onWaiterParked: (() -> Void)?
    var onWaiterWoke: (() -> Void)?
    /// Begins one request and returns its immutable attempt ID; nil = refused. A request still pending is replaced only after the caller abandoned it (one outstanding request at a time).
    /// The (epoch, wire ordinal) pair must be strictly newer than every pair ever begun here: reuse is refused, so a stale callback can never complete a recycled request.
    /// The attempt serial refuses exhaustion instead of wrapping: a wrapped serial could collide with a live attempt ID.
    public func begin(epoch: Int64, wireOrdinal: Int, requiredScripts: Set<String>) -> ExportFrameAttempt? {
        cond.lock(); defer { cond.unlock() }
        if pending != nil, abandonedFlag, !waiterClaimed { pending = nil }   // sweep an abandoned request no waiter will ever consume (enqueue-fail path)
        guard pending == nil, ExportRunValidation.validEpoch(epoch), ExportWireOrdinal.feed(forWire: wireOrdinal) != nil, !requiredScripts.isEmpty, !requiredScripts.contains(where: { $0.isEmpty }) else { return nil }
        if let h = highest, (epoch < h.epoch || (epoch == h.epoch && wireOrdinal <= h.wire)) { return nil }
        guard attemptSerial < UInt64.max else { return nil }
        attemptSerial += 1
        let a = ExportFrameAttempt(raw: attemptSerial)
        pending = (a, epoch, wireOrdinal, requiredScripts); acked = []; failedScript = nil; abandonedFlag = false; waiterClaimed = false
        highest = (epoch, wireOrdinal)
        return a
    }
    public func noteAck(epoch: Int64, ordinal: Int, script: String) {
        cond.lock(); defer { cond.unlock() }
        guard let p = pending, p.epoch == epoch, p.wire == ordinal, p.required.contains(script) else { ignored += 1; return }
        acked.insert(script); cond.broadcast()
    }
    public func noteFail(epoch: Int64, ordinal: Int, script: String) {
        cond.lock(); defer { cond.unlock() }
        guard let p = pending, p.epoch == epoch, p.wire == ordinal, p.required.contains(script) else { ignored += 1; return }
        if failedScript == nil { failedScript = script }; cond.broadcast()
    }
    /// Owner purge, reconnect or unload: the pending request is dead and nothing is derived from the silence. A claimed waiter's attempt ends as
    /// .abandoned; an unclaimed pending (nobody will ever wait on it) is dropped at once so it can never linger.
    public func abandon() { cond.lock(); abandonedFlag = true; if waiterClaimed { cond.broadcast() } else { pending = nil }; cond.unlock() }
    /// Attempt-scoped abandon (cancel): kills exactly the named attempt; a newer pending request of another attempt is untouched.
    public func abandonAttempt(_ attempt: ExportFrameAttempt) {
        cond.lock()
        if pending?.attempt == attempt { abandonedFlag = true; if waiterClaimed { cond.broadcast() } else { pending = nil } }
        cond.unlock()
    }
    /// Single-waiter, single-wait acceptance: the waiter must name the CURRENT pending attempt and be its FIRST waiter; the wait consumes the attempt.
    /// A wait naming a stale or foreign attempt, or a second waiter for an already claimed attempt, returns .noPending without observing anything. Every
    /// wake re-validates that the pending entry is still THIS attempt before acting on it: a waiter never observes, consumes or clears another attempt
    /// (cond.wait drops the lock; begin may have installed a newer attempt while this waiter slept). Blocks (bounded, monotonic) until all required scripts
    /// acked, one failed, the request was abandoned, or the deadline passed. Clears the pending request on return.
    public func wait(for attempt: ExportFrameAttempt, timeout: TimeInterval) -> Outcome {
        cond.lock(); defer { cond.unlock() }
        guard let p = pending, p.attempt == attempt, !waiterClaimed else { return .noPending }
        waiterClaimed = true
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        while true {
            guard let cur = pending, cur.attempt == attempt else { return .noPending }
            if let f = failedScript { pending = nil; return .failed(script: f) }
            if abandonedFlag { pending = nil; return .abandoned }
            if acked == cur.required { pending = nil; return .acked }
            let left = deadline - ProcessInfo.processInfo.systemUptime
            if left <= 0 { pending = nil; return .timedOut(missing: cur.required.subtracting(acked)) }
            onWaiterParked?()
            _ = cond.wait(until: Date(timeIntervalSinceNow: min(left, 0.25)))
            if let w = onWaiterWoke { cond.unlock(); w(); cond.lock() }
        }
    }
}

// MARK: - ExportRunComposition.swift

/// As-seen export composition: the ONE constructor that binds a prepared lease run, its owned commit, the
/// owner-queue identity, the run-scoped queued-run purge, and the reset emitter together. The panel/Start
/// wiring is a separate change (not this task); this binds the seam itself over the existing
/// makeRGBA64 constructor, which stays the single real runner construction.
///
/// Invariants bound here:
///  - (a) queuedRunPurge is handed through the source's CONSTRUCTOR, never assigned after.
///  - (b) the runner's owned commit runs the source's commitUnderOwner on the owner queue over the SAME
///    prepared binding the runner's fence verifies.
///  - (d) the owner queue is the caller's engine-sourced instance (MPVCommand.exportOwnerQueue); every
///    owner transaction the composition creates targets that one queue.
///  - reset emitter: carries the RESERVATION run id (capture.loadReceipt.runId). At reset-emit time the
///    prepared run does not exist yet, so an emitter reading preparedRun would mint a nil-run line a
///    run-scoped cancel can never catch (the pre-fix hole).
public enum ExportRunComposition {

    /// Everything a bound run hands back: the source (cancel/commit owner), the prepared producer, the
    /// verified binding, and the constructed runner (capture fence + owned commit included).
    public struct BoundRun {
        /// The readback route's lease source, producer and binding; nil on the render route.
        public let source: ExportLeasePixelSource?
        public let producer: PhotonExportProducer?
        public let binding: ExportPreparedRun?
        public let runner: ExportJobRunner
        /// Idempotent run-side cancel: the lease source's cancel (readback route) or the render feed's interrupt (render route).
        public let cancelRun: () -> Void
        /// The run-side release debt: the lease source's (readback route) or the render feed's closePending (render route: the second mpv process still dying).
        public let releasePendingNow: () -> Bool
        public init(source: ExportLeasePixelSource, producer: PhotonExportProducer, binding: ExportPreparedRun, runner: ExportJobRunner) {
            self.source = source; self.producer = producer; self.binding = binding; self.runner = runner
            self.cancelRun = { source.cancel() }; self.releasePendingNow = { source.releasePending }
        }
        public init(renderRunner runner: ExportJobRunner, cancelRun: @escaping () -> Void, releasePending: @escaping () -> Bool) {
            self.source = nil; self.producer = nil; self.binding = nil; self.runner = runner; self.cancelRun = cancelRun; self.releasePendingNow = releasePending
        }
    }

    public enum Refusal: Error, Equatable {
        case prepare(ExportLeaseSourceError)
        /// The producer's own typed prepare refusal (init/prepare), carried losslessly — never re-labelled.
        case producer(PhotonExportProducerError)
        /// A prepare-phase error that is neither typed case, carried by its description (never a fabricated reason).
        case prepareOther(String)
        case runner(ExportRunUnavailable)
        /// The render route could not build its feed (plan unresolved, identity missing, inexact ticks): the reason is in the export-lifecycle rows.
        case render(String)
    }

    /// Bind a real run: prepare the lease source, then construct the runner over the SAME binding.
    /// - enqueueLine: the Engine-owned line mint (MPVCommand.enqueueExportLine shape): line + owner
    ///   session/opening + run id + attempt, with the tag type never leaving Engine.
    /// - dropRun: the outbox's run-scoped purge (MPVCommand.dropExportRun shape).
    /// - resetTiming: the wire timing legs for the reset line (the run's resolved ExportWireTimeline). nil = the timeline
    ///   was never resolved for this run: the reset emit fails typed, nothing is queued.
    /// - makeFeed: receives the lease source AND the prepared PhotonExportProducer (itself an ExportRGBA64FrameFeed). The product feed is `preparedProducerFeed` (the prepared producer, no second feed);
    ///   a test may build its own. It runs AFTER the source exists, so its run context can read the
    ///   source's live run token; makeRGBA64 checks it against the prepared binding at construction
    ///   (the product ordering is prepare-first, construct-after).
    /// The product `makeFeed`: the prepared producer IS the frame feed (decision: one producer per run, never a second feed over the same source).
    public static let preparedProducerFeed: (ExportLeasePixelSource, PhotonExportProducer) -> ExportRGBA64FrameFeed? = { _, producer in producer }

    /// The render route's bind (199el item 1). No lease source, no export epoch, no wire, no frame channel: the frames come from a second mpv instance, so there is nothing to prepare on the player.
    /// The runner is built over a CAPTURE-ONLY fence (prepared nil): the feed's run context is the capture's own verified context, and the live capture is re-read and compared by the runner
    /// (look pin, run id, identity, raster) before frames and at commit. Named difference from the readback route: currentRunToken answers the capture's own context (no epoch owner exists to
    /// ask), so the non-blocking token check at publish cannot detect a newer epoch by itself; the bounded live-evidence read is what detects a moved look or a reloaded file.
    public static func bindRenderRun(capture: ExportLookCapture, result: ExportPreflightResult, adapter: ExportSnapshotAdapter, backend: ExportRGBA64Backend?,
                                     makeRenderFeed: () -> ExportRGBA64FrameFeed?, fileSystem: ExportFileSystem, admission: ExportAdmission,
                                     requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                                     onBytesWritten: ((Int64) -> Void)? = nil, renderRefusalText: (() -> String?)? = nil) -> Result<BoundRun, Refusal> {
        guard let token = ExportProducerRunContext(capture: capture) else { return .failure(.render("the capture has no verified run context")) }
        guard let feed = makeRenderFeed() else { return .failure(.render(renderRefusalText?() ?? "the render feed could not be built")) }
        let runner = ExportRunConstruction.makeRGBA64(result: result, adapter: adapter, currentRunToken: { token }, prepared: nil, ownedCommit: nil,
                                                      backend: backend, feed: feed, fileSystem: fileSystem, admission: admission,
                                                      requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, copyProofInterrupt: copyProofInterrupt,
                                                      onBytesWritten: onBytesWritten)
        switch runner {
        case .success(let r): return .success(BoundRun(renderRunner: r, cancelRun: { feed.interrupt() }, releasePending: { feed.releasePending }))
        case .failure(let e):
            feed.release()   // never handed off: released here, exactly once (the second mpv instance was not started yet, release is a no-op close)
            return .failure(.runner(e))
        }
    }

    public static func bindRun(box: ExportRunLeaseBox, wire: ExportWireObserver, inner: PhotonExportPixelSource,
                               ownerQueue: DispatchQueue, capture: ExportLookCapture,
                               contract: PhotonExportReadbackContract, timeBase: ExportTimeBase,
                               enqueueLine: @escaping (_ line: String, _ session: String, _ opening: UInt64, _ runId: String?, _ attempt: UInt64?) -> Bool,
                               dropRun: @escaping (String) -> Void,
                               resetTiming: @escaping () -> (ptsUs: Int64, originUs: Int64)?,
                               frameChannel: ExportFrameWireChannel? = nil,
                               result: ExportPreflightResult, adapter: ExportSnapshotAdapter,
                               backend: ExportRGBA64Backend?, makeFeed: (ExportLeasePixelSource, PhotonExportProducer) -> ExportRGBA64FrameFeed?,
                               fileSystem: ExportFileSystem, admission: ExportAdmission,
                               requireVideoEndProof: Bool,
                               copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                               onBytesWritten: ((Int64) -> Void)? = nil) -> Result<BoundRun, Refusal> {
        let emitter = ExportWireEmitter(enqueue: { line in
            let owner = wire.currentOwner()
            return enqueueLine(line, owner?.session ?? "", owner?.opening ?? 0, capture.loadReceipt.runId, nil)
        })
        let source = ExportLeasePixelSource(box: box, wire: wire, inner: inner, ownerQueue: ownerQueue, capture: capture,
                                            queuedRunPurge: dropRun,
                                            frameChannel: frameChannel,
                                            emitReset: { epoch in
                                                // nil = the run's wire timeline was never resolved (the plan read failed before bind):
                                                // typed, never a (0,0) default (W-gdb-199eb-22).
                                                guard let t = resetTiming() else { throw ExportResetTimingError.noTimeline }
                                                try emitter.reset(epoch: epoch, ptsUs: t.ptsUs, originUs: t.originUs)
                                            })
        let prepared: (producer: PhotonExportProducer, binding: ExportPreparedRun)
        do { prepared = try source.startProducer(contract: contract, timeBase: timeBase) }
        catch let e as ExportLeaseSourceError { return .failure(.prepare(e)) }
        catch let e as PhotonExportProducerError { return .failure(.producer(e)) }
        catch { return .failure(.prepareOther("\(error)")) }
        let feed = makeFeed(source, prepared.producer)   // kept local: on a construction refusal it was never handed off and the composition releases it exactly once
        let runner = ExportRunConstruction.makeRGBA64(result: result, adapter: adapter,
                                                      currentRunToken: { source.runToken() },
                                                      prepared: prepared.binding,
                                                      ownedCommit: { body in source.commitUnderOwner(prepared.binding, body) },
                                                      backend: backend, feed: feed,
                                                      fileSystem: fileSystem, admission: admission,
                                                      requireVideoEndProof: requireVideoEndProof,
                                                      copyProof: copyProof, copyProofInterrupt: copyProofInterrupt,
                                                      onBytesWritten: onBytesWritten)
        switch runner {
        case .success(let r): return .success(BoundRun(source: source, producer: prepared.producer, binding: prepared.binding, runner: r))
        case .failure(let e):
            // Refusal cleanup scope — the composition factory owns the outcome of what it created:
            // - the feed was never handed off (makeRGBA64 never releases a borrowed/created feed on refusal): release it here, exactly once.
            // - the source holds a prepared/bound run with its reset line queued: cancel purges both (the constructor-bound
            //   queuedRunPurge drops the run's queued outbox lines; the in-flight attempt is abandoned; the prepared run is invalidated).
            // - the borrowed BACKEND stays the caller's: makeRGBA64 never opened or closed it, and this composition does not take its ownership.
            feed?.release()
            source.cancel()
            return .failure(.runner(e))
        }
    }
}

/// The reset line's timing legs could not be produced: the run's wire timeline was never resolved (the source pts plan
/// read failed before bind). Typed, never a (0,0) default; the lease maps it to .resetEmitFailed.
public enum ExportResetTimingError: Error, Equatable { case noTimeline }

/// The typed Player start operation: the ONE owner of a started export's lifecycle (gate, bind, run, cancel, terminal cleanup). The panel/App only expresses intent
/// (start / cancel) and shows terminal results; it never holds the source, runner, wire or feed. Nothing here is a default-on path: with no plan or no provider
/// nothing is bound.
///
/// Lifecycle (one operation = at most one run in flight; a LATER start is a new run, accepted only once the previous run's teardown debt is settled):
///  - start(): synchronous gate. .alreadyRunning while a start/run is in flight (double click = ONE bind); .tearingDown while the previous run's native close / source release /
///    admission scope is still pending (a terminal UI result is NOT lifecycle freedom); .noPlan / .noProvider bind nothing.
///    The bind itself (source prepare blocks off the owner queue) and the run happen on `background`, never on the caller.
///  - backend ownership: bindRun BORROWS the backend and never closes it on refusal. The operation creates it (`makeBackend`) and closes it EXACTLY ONCE when bind refuses
///    (bindRun created nothing that holds it). When bind succeeds the runner's pipeline owns it (closed by run's own terminal path, or by runner.discard on a cancel before the run);
///    the operation then never closes it. The backend never reaches the App. Its native close may be asynchronous: the operation keeps the object and counts its closePending in the
///    teardown debt on every terminal path.
///  - cancel(): no-op when idle or tearing down (Cancel before Export = nothing). While STARTING it is latched: the bound run is discarded (runner.discard + source.cancel) and run() is
///    never entered. Once RUNNING (including the instant between the phase flip and the run() call) it latches runner.stop(.cancelled) and cancels the source; run() MAY still be entered,
///    and then returns the stopped terminal.
///  - terminal: exactly one callback per accepted start, on `background` (the App binds main delivery). With no teardown pending the phase is already idle when it fires (a reentrant
///    start is accepted); with teardown pending it fires in .tearingDown and the phase turns idle only after the pending debt clears.
///  - the source of a bound run is cancelled exactly once on every terminal path (idempotent first-cancel claim inside the source).
public final class ExportStartOperation {
    public enum Decision: Equatable { case started, alreadyRunning, tearingDown, noPlan, noProvider }
    public enum Terminal: Equatable {
        case refused(ExportRunComposition.Refusal)   // bind refused: nothing left behind, the borrowed backend closed once
        case cancelledBeforeRun                       // cancel landed before the run was entered; the bound run was discarded
        case finished(ExportRunResult)                // the runner's own typed result (published / stopped / failed)
    }
    private enum Phase { case idle, starting, running, tearingDown }
    private let lock = NSLock()
    private var phase = Phase.idle
    private var cancelLatched = false
    private var current: ExportRunComposition.BoundRun?
    private let background: DispatchQueue
    private let makeBackend: () -> ExportRGBA64Backend?
    private let bind: (ExportRGBA64Backend?) -> Result<ExportRunComposition.BoundRun, ExportRunComposition.Refusal>
    private let run: (ExportRunComposition.BoundRun) -> ExportRunResult
    private let teardownPending: (ExportRunComposition.BoundRun) -> Bool
    private let scopeBusy: () -> Bool
    private let pollInterval: TimeInterval
    private let onTerminal: (Terminal) -> Void

    /// `teardownPending` defaults to the source's own release debt (in-flight seal queries + inner native release); `scopeBusy` is the runner's admission scope
    /// (the real caller passes `{ admission.isBusy }`: the runner holds it until its native close settled). No second admission system is created here.
    public init(background: DispatchQueue,
                makeBackend: @escaping () -> ExportRGBA64Backend?,
                bind: @escaping (ExportRGBA64Backend?) -> Result<ExportRunComposition.BoundRun, ExportRunComposition.Refusal>,
                run: @escaping (ExportRunComposition.BoundRun) -> ExportRunResult = { $0.runner.run() },
                teardownPending: @escaping (ExportRunComposition.BoundRun) -> Bool = { $0.releasePendingNow() },
                scopeBusy: @escaping () -> Bool = { false },
                pollInterval: TimeInterval = 0.02,
                onTerminal: @escaping (Terminal) -> Void) {
        self.background = background; self.makeBackend = makeBackend; self.bind = bind; self.run = run
        self.teardownPending = teardownPending; self.scopeBusy = scopeBusy; self.pollInterval = pollInterval; self.onTerminal = onTerminal
    }

    public var isInFlight: Bool { lock.lock(); defer { lock.unlock() }; return phase != .idle }
    /// The typed busy answer for a caller that builds a NEW operation per start: nil only when idle (a fresh start may proceed), else why a start would be refused.
    public var busyDecision: Decision? {
        lock.lock(); defer { lock.unlock() }
        switch phase { case .idle: return nil; case .tearingDown: return .tearingDown; case .starting, .running: return .alreadyRunning }
    }

    /// Stage 1: admission + `.starting` (cancel latch armed, nothing enqueued yet). A cancel from here on is written to the starting latch.
    /// `.started` here means "armed": the caller MUST follow with `launch()` exactly once. fileprivate: only ExportStartCoordinator (and start()) use the two-part surface; outside callers have start/cancel.
    fileprivate func arm(hasPlan: Bool, hasProvider: Bool) -> Decision {
        guard hasPlan else { return .noPlan }
        guard hasProvider else { return .noProvider }
        lock.lock(); defer { lock.unlock() }
        switch phase {
        case .idle: break
        case .tearingDown: return .tearingDown
        case .starting, .running: return .alreadyRunning
        }
        phase = .starting; cancelLatched = false
        return .started
    }
    /// Stage 3: enqueue the bind/run on the background queue (only after the armed latch received any earlier cancel).
    fileprivate func launch() { background.async { [self] in work() } }

    @discardableResult
    public func start(hasPlan: Bool, hasProvider: Bool) -> Decision {
        let d = arm(hasPlan: hasPlan, hasProvider: hasProvider)
        if d == .started { launch() }
        return d
    }

    public func cancel() {
        lock.lock()
        switch phase {
        case .idle, .tearingDown: lock.unlock()
        case .starting: cancelLatched = true; lock.unlock()
        case .running:
            let b = current; lock.unlock()
            b?.runner.stop(.cancelled)
            b?.cancelRun()
        }
    }

    /// Teardown debt, read WITHOUT holding the internal lock (the closures are external code and may read isInFlight): the admission scope, the bound source's release debt, and
    /// the backend this operation created (its own native close may outlive close(); a refusal or a pre-run discard takes no admission, so only this covers it).
    private func pending(_ b: ExportRunComposition.BoundRun?, _ backend: ExportRGBA64Backend?) -> Bool {
        if scopeBusy() { return true }
        if backend?.closePending == true { return true }
        if let b { return teardownPending(b) }
        return false
    }

    /// Terminal delivery + phase release. The phase is published as .tearingDown BEFORE the debt is read (no start can slip in between); the debt is checked outside the lock.
    /// Clear debt: idle first, then the callback (a reentrant start is accepted). Pending debt: the callback fires in .tearingDown and the phase turns idle only after it clears.
    /// `backend` stays strongly held here until the drain ends (a closed-but-pending backend object is not freed under its own native close).
    private func finish(_ t: Terminal, bound b: ExportRunComposition.BoundRun?, backend: ExportRGBA64Backend?) {
        lock.lock(); current = nil; cancelLatched = false; phase = .tearingDown; lock.unlock()
        let debt = pending(b, backend)
        if !debt { lock.lock(); phase = .idle; lock.unlock(); onTerminal(t); withExtendedLifetime(backend) {}; return }
        onTerminal(t)
        while pending(b, backend) { Thread.sleep(forTimeInterval: pollInterval) }
        lock.lock(); phase = .idle; lock.unlock()
        withExtendedLifetime(backend) {}
    }

    private func work() {
        let backend = makeBackend()
        switch bind(backend) {
        case .failure(let r):
            backend?.close()   // bindRun borrowed it and released nothing of it: the operation closes it, once
            finish(.refused(r), bound: nil, backend: backend)
        case .success(let b):
            lock.lock()
            if cancelLatched {
                lock.unlock()
                b.runner.discard(); b.cancelRun()   // discard releases the pipeline, which closes the backend (runner owns it now)
                finish(.cancelledBeforeRun, bound: b, backend: backend)
                return
            }
            current = b; phase = .running
            lock.unlock()
            let result = run(b)
            b.cancelRun()   // terminal cleanup on every path (idempotent first-cancel claim inside the source): purge, abandon, invalidate the prepared run
            finish(.finished(result), bound: b, backend: backend)
        }
    }
}

/// The legs only the Player controller owns (live connection, owner queue, run lease box, wire observer). Raw closures: the Engine tag type never appears here.
public struct ExportControllerLegs {
    public let box: ExportRunLeaseBox
    public let wire: ExportWireObserver
    public let ownerQueue: DispatchQueue
    public let enqueueLine: (_ line: String, _ session: String, _ opening: UInt64, _ runId: String?, _ attempt: UInt64?) -> Bool
    public let dropRun: (String) -> Void
    public init(box: ExportRunLeaseBox, wire: ExportWireObserver, ownerQueue: DispatchQueue,
                enqueueLine: @escaping (String, String, UInt64, String?, UInt64?) -> Bool, dropRun: @escaping (String) -> Void) {
        self.box = box; self.wire = wire; self.ownerQueue = ownerQueue; self.enqueueLine = enqueueLine; self.dropRun = dropRun
    }
}

/// The per-plan products the Picture/COLOUR/PANELS lanes resolve before Start (preflight result, adapter, look capture, readback contract, renderer source, backend provider).
/// `admission` is the ONE admission the runner holds for the run: the same object feeds bindRun and the operation's teardown debt (`scopeBusy`), so the two can never disagree.
public struct ExportStartInputs {
    public let result: ExportPreflightResult
    public let adapter: ExportSnapshotAdapter
    public let capture: ExportLookCapture
    /// The readback route's legs (renderer readback contract + pixel source). nil on the render route, which has no readback leg.
    public let contract: PhotonExportReadbackContract?
    public let inner: PhotonExportPixelSource?
    public let timeBase: ExportTimeBase
    public let makeBackend: () -> ExportRGBA64Backend?
    /// The readback route's feed over the lease source's producer. nil on the render route.
    public let makeFeed: ((ExportLeasePixelSource, PhotonExportProducer) -> ExportRGBA64FrameFeed?)?
    /// The render route (199el item 1): builds the feed of the second mpv instance for THIS run, after makeBackend (the plan is resolved by then). nil = the readback route.
    public let makeRenderFeed: (() -> ExportRGBA64FrameFeed?)?
    public let fileSystem: ExportFileSystem
    public let admission: ExportAdmission
    public let requireVideoEndProof: Bool
    public let copyProof: ((ExportPartialFile) -> String?)?
    public let copyProofInterrupt: (() -> Void)?
    public let resetTiming: () -> (ptsUs: Int64, originUs: Int64)?
    /// Builds the per-frame wire channel for this run from the controller's legs. nil (the default) or a nil result keeps the
    /// frame wire closed: every frame acquisition then refuses with noFrameChannel.
    public let makeFrameChannel: ((ExportControllerLegs) -> ExportFrameWireChannel?)?
    /// Bytes-written reports from the runner's sink (arch-199ek 2b). Observational only; nil (the default) = no
    /// progress consumer and the inputs are unchanged.
    public let onBytesWritten: ((Int64) -> Void)?
    /// The render feed builder's own refusal text (199eo item 5); nil = the generic line.
    public let renderRefusalText: (() -> String?)?
    public init(result: ExportPreflightResult, adapter: ExportSnapshotAdapter, capture: ExportLookCapture, contract: PhotonExportReadbackContract?,
                inner: PhotonExportPixelSource?, timeBase: ExportTimeBase, makeBackend: @escaping () -> ExportRGBA64Backend?,
                makeFeed: ((ExportLeasePixelSource, PhotonExportProducer) -> ExportRGBA64FrameFeed?)?, makeRenderFeed: (() -> ExportRGBA64FrameFeed?)? = nil, fileSystem: ExportFileSystem, admission: ExportAdmission,
                requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                resetTiming: @escaping () -> (ptsUs: Int64, originUs: Int64)?,
                makeFrameChannel: ((ExportControllerLegs) -> ExportFrameWireChannel?)? = nil,
                onBytesWritten: ((Int64) -> Void)? = nil, renderRefusalText: (() -> String?)? = nil) {
        self.renderRefusalText = renderRefusalText
        self.makeFrameChannel = makeFrameChannel; self.onBytesWritten = onBytesWritten
        self.result = result; self.adapter = adapter; self.capture = capture; self.contract = contract; self.inner = inner; self.timeBase = timeBase
        self.makeBackend = makeBackend; self.makeFeed = makeFeed; self.makeRenderFeed = makeRenderFeed; self.fileSystem = fileSystem; self.admission = admission
        self.requireVideoEndProof = requireVideoEndProof; self.copyProof = copyProof; self.copyProofInterrupt = copyProofInterrupt; self.resetTiming = resetTiming
    }
}

extension ExportStartOperation {
    /// The single production assembly (the only place the raw bindRun parts are built): the backend `makeBackend` creates is the SAME object handed to bindRun (and then to the runner's
    /// pipeline), the operation closes it only on a bind refusal, and `scopeBusy` is the real admission. A frame channel is composed here only when the inputs carry a factory and it returns one; otherwise the frame wire stays noChannel (fail-closed),
    /// a bound run on today's evidence still refuses frame acquisition. Nothing starts until a caller calls `start`.
    public static func production(background: DispatchQueue, legs: ExportControllerLegs, inputs i: ExportStartInputs,
                                  onTerminal: @escaping (Terminal) -> Void) -> ExportStartOperation {
        let bind: (ExportRGBA64Backend?) -> Result<ExportRunComposition.BoundRun, ExportRunComposition.Refusal> = { backend in
            if let renderFeed = i.makeRenderFeed {
                return ExportRunComposition.bindRenderRun(capture: i.capture, result: i.result, adapter: i.adapter, backend: backend, makeRenderFeed: renderFeed,
                                                          fileSystem: i.fileSystem, admission: i.admission, requireVideoEndProof: i.requireVideoEndProof,
                                                          copyProof: i.copyProof, copyProofInterrupt: i.copyProofInterrupt, onBytesWritten: i.onBytesWritten, renderRefusalText: i.renderRefusalText)
            }
            guard let inner = i.inner, let contract = i.contract, let makeFeed = i.makeFeed else { return .failure(.render("no render route and no readback leg")) }
            return ExportRunComposition.bindRun(box: legs.box, wire: legs.wire, inner: inner, ownerQueue: legs.ownerQueue, capture: i.capture,
                                         contract: contract, timeBase: i.timeBase, enqueueLine: legs.enqueueLine, dropRun: legs.dropRun,
                                         resetTiming: i.resetTiming, frameChannel: i.makeFrameChannel?(legs), result: i.result, adapter: i.adapter, backend: backend,
                                         makeFeed: makeFeed, fileSystem: i.fileSystem, admission: i.admission,
                                         requireVideoEndProof: i.requireVideoEndProof, copyProof: i.copyProof, copyProofInterrupt: i.copyProofInterrupt,
                                         onBytesWritten: i.onBytesWritten)
        }
        let scopeBusy: () -> Bool = { [admission = i.admission] in admission.isBusy }
        return ExportStartOperation(background: background, makeBackend: i.makeBackend, bind: bind, scopeBusy: scopeBusy, onTerminal: onTerminal)
    }
}

/// Single-flight start coordination for ONE controller (what exportStartFromPanel delegates to; Linux-testable). The internal lock covers ONLY the reservation / publish / cancel latch:
/// NO external code runs under it (provider, build, operation start and the cancelled callback all run outside). A reservation (`preparing`) keeps a concurrent start at .alreadyRunning
/// from the first check until the operation was LAUNCHED. Order after publish (arm → transfer → launch):
///  1. `op.arm`: the operation becomes .starting with its cancel latch armed; nothing is enqueued on the background queue yet;
///  2. transfer: the coordinator's own cancel latch (a cancel that landed before the arm, when op.cancel would have been a no-op on an idle operation) is handed to the armed operation as op.cancel();
///     a cancel arriving after the arm reaches the operation's .starting latch directly (the reservation is still active, so it also sets the coordinator flag);
///  3. `op.launch`: only now is the bind/run enqueued; a latched start discards the bound run and never enters run().
/// Cancel before publish: latched, the prepared inputs/operation are DROPPED (nothing bound, the backend never created), terminal .cancelledBeforeRun. Cancel while running: runner.stop latched; an already-finished run is a no-op.
/// The provider must only prepare plan products: no probe/IO on the main thread.
public final class ExportStartCoordinator {
    private let lock = NSLock()
    private var operation: ExportStartOperation?
    private var preparing = false
    private var cancelDuringPrepare = false
    /// TEST SEAM ONLY: runs outside the lock between the operation's publish and op.start (the window a cancel used to fall through). nil in production.
    private let betweenPublishAndStart: (() -> Void)?
    /// TEST SEAM ONLY: runs outside the lock right after launch (lets a test observe the background having advanced). nil in production.
    private let afterLaunch: (() -> Void)?
    public init(betweenPublishAndStart: (() -> Void)? = nil, afterLaunch: (() -> Void)? = nil) { self.betweenPublishAndStart = betweenPublishAndStart; self.afterLaunch = afterLaunch }

    @discardableResult
    public func start(hasPlan: Bool, prepare: (() -> ExportStartInputs?)?,
                      build: (ExportStartInputs) -> ExportStartOperation,
                      onCancelledWhilePreparing: () -> Void) -> ExportStartOperation.Decision {
        lock.lock()
        if preparing { lock.unlock(); return .alreadyRunning }
        if let busy = operation?.busyDecision { lock.unlock(); return busy }
        guard hasPlan else { lock.unlock(); return .noPlan }
        guard let prepare else { lock.unlock(); return .noProvider }
        preparing = true; cancelDuringPrepare = false
        lock.unlock()
        let inputs = prepare()   // external code, lock NOT held
        lock.lock()
        guard let inputs else { preparing = false; lock.unlock(); return .noProvider }
        if cancelDuringPrepare { preparing = false; cancelDuringPrepare = false; lock.unlock(); onCancelledWhilePreparing(); return .started }
        lock.unlock()
        let op = build(inputs)   // external code, lock NOT held (reservation still active: a concurrent start answers .alreadyRunning, a cancel latches)
        lock.lock()
        if cancelDuringPrepare { preparing = false; cancelDuringPrepare = false; lock.unlock(); onCancelledWhilePreparing(); return .started }   // built but never started: dropped
        operation = op
        lock.unlock()
        betweenPublishAndStart?()
        let d = op.arm(hasPlan: true, hasProvider: true)   // stage 1: operation is .starting, nothing enqueued
        lock.lock()
        let late = cancelDuringPrepare; if d != .started { preparing = false; cancelDuringPrepare = false }
        lock.unlock()
        guard d == .started else { return d }
        if late { op.cancel() }   // stage 2: hand the coordinator's latch to the armed operation (a cancel arriving from now on reaches .starting directly)
        op.launch()               // stage 3: enqueue only after the transfer
        afterLaunch?()
        lock.lock(); preparing = false; cancelDuringPrepare = false; lock.unlock()
        return d
    }

    /// Cancel before Export = nothing; while a start is being prepared/handed off it latches; otherwise it forwards to the operation (starting latch / running stop).
    public func cancel() {
        lock.lock()
        if preparing { cancelDuringPrepare = true }
        let op = operation
        lock.unlock()
        op?.cancel()
    }
}

/// Lock-guarded cell for the controller's start provider (set by the composition root, read by the panel path). Holds only the closure; it never calls it.
public final class ExportStartProviderCell {
    private let lock = NSLock(); private var v: ((ExportPreflightResult) -> ExportStartInputs?)?
    public init() {}
    public var value: ((ExportPreflightResult) -> ExportStartInputs?)? { get { lock.lock(); defer { lock.unlock() }; return v } set { lock.lock(); v = newValue; lock.unlock() } }
}

/// and wraps the answer. Typed unavailable at every missing leg (no epoch, no owner fence, no contract, no identity), and the probe is not called then:
///  - the capture must be verified with an accepted identity, and carry its own export epoch E0 (nil = `.captureEpochUnavailable`, no epoch is invented);
///  - the frame identity is REQUIRED from the caller's owner-fenced provider (no "last uploaded frame" default: uploaded is not presented and not same-job);
///  - the owner fence (accepted-load state) is read by the provider on the owner queue, not here.
public enum ExportFrameExpectedLegs {
    public static func make(reservation: PhotonExportNextMintReservation, identity: PhotonExportFrameIdentity, legs: ExportRendererEpochLegs) -> ExportExpectedRenderLegs {
        ExportExpectedRenderLegs(snapshotLegs: PhotonExportPhotonSnapshotLegs(epoch: reservation.photonEpoch, token: reservation.token, revision: reservation.photonRevisionBeforeMint),
                                 frameIdentity: identity, legs: legs)
    }
}

/// Plain factories for the E1 per-frame channel (the composition root calls them; they construct nothing global and hold no state of their own).
public enum ExportE1FrameProducers {
    /// The E0 `Providers.contract` closure from the decoded mpv colour probe (`ExportDecodedSignal`: video-dec-params primaries/trc/colormatrix, ExportColourEvidence.swift:30), the ffprobe source
    /// `color_transfer` tag (Sources/gor/Stereo/Source.swift:779; it decides, mpv bt.1886 or absent is only consistency) and the owner's facts: HDR/EDR from the caller, overlay policy REQUIRED (no default),
    /// planned raster. nil = refused (unavailable to the bridge, fail-closed); `refusal` receives the typed refusal (transfer refusals use the one HUD wording) so the HUD/log can print it. A nil decoded signal
    /// qualifies nothing (matrix/primaries unresolved).
    public static func contract(decoded: @escaping () -> ExportDecodedSignal?, ffprobeTransfer: @escaping () -> String?,
                                hdrSignalPresent: @escaping () -> Bool, edrArm: @escaping () -> Bool,
                                overlayPolicy: PhotonExportReadbackContract.OverlayPolicy, outputRaster: PhotonExportRaster,
                                refusal: @escaping (PhotonExportReadbackContract.Refusal) -> Void = { _ in }) -> () -> PhotonExportReadbackContract? {
        {
            let d = decoded()
            switch PhotonExportMpvLabels.qualify(matrix: d?.matrix, primaries: d?.primaries, ffprobeTransfer: ffprobeTransfer(), mpvGamma: d?.transfer,
                                                 hdrSignalPresent: hdrSignalPresent(), edrArm: edrArm(), overlayPolicy: overlayPolicy, outputRaster: outputRaster) {
            case .success(let c): return c
            case .failure(let r): refusal(r); return nil
            }
        }
    }

    /// The reserve-and-acquire call of one E1 frame: the closure the frame channel runs AFTER the seal wait. The next-mint reservation is taken by the renderer OWNER, inside the handle:
    /// `handle.reserveNextMint` is `MetalRenderer.frozenPhotonNextMintReservation`, which feeds `PhotonPresenterProducer.reserveNextMint(photonEnabled:activationEpoch:epoch:)` with the renderer's
    /// OWN photonEnabled / activation epoch / epoch under its lock. Those three are renderer-owner state: the host never supplies, caches or compares them, and a host-supplied value would be a
    /// copy of the thing being checked. The returned `ExportReservedFrame.reservation` is the one the render consumed (the retry's, if the first went stale).
    public static func reservedAcquire(adapter: ExportRendererReadbackAdapter, handle: PhotonExportReadbackHandle,
                                       withinDeadline: @escaping () -> Bool) -> (PhotonExportFrameIdentity, ExportPreparedRun) throws -> ExportReservedFrame? {
        { identity, binding in
            try adapter.acquireReservedFrame(identity, under: binding, reserve: ExportRendererReadbackAdapter.reserve(handle), withinDeadline: withinDeadline)
        }
    }

    /// The run/epoch legs of the E1 frames from the prepared run, the owner's accepted-load state and the planned raster. nil = unknown (the frame is refused, no default):
    /// no export epoch on the prepared run, no owner state, the owner no longer reports the run's accepted load (session/opening/path), or the owner's receipt run is not this run's.
    /// `rendererEpoch` is the prepared run's own export epoch (caller-claimed until the owner ACK wiring lands); the connection epoch is the owner's, read by the caller on the owner queue.
    public static func epochLegs(binding b: ExportPreparedRun, owner: ExportProbeFence?, raster: PhotonExportRaster) -> ExportRendererEpochLegs? {
        guard let epoch = b.run.exportEpoch, let owner else { return nil }
        let id = b.run.identity
        guard owner.session == id.session, owner.opening == id.opening, owner.path == id.path, owner.receiptRunId == b.run.runId else { return nil }
        return ExportRendererEpochLegs(runId: b.run.runId, session: id.session, opening: id.opening, path: id.path, connectionEpoch: owner.connectionEpoch,
                                       lookPinSha256: b.run.lookPinSha256, raster: [raster.width, raster.height], rendererEpoch: epoch)
    }
    /// The closure shape for the frame channel: nil when the owner state is unreadable at that moment.
    public static func epochLegs(binding b: ExportPreparedRun, owner: @escaping () -> ExportProbeFence?, raster: PhotonExportRaster) -> () -> ExportRendererEpochLegs? {
        { epochLegs(binding: b, owner: owner(), raster: raster) }
    }
}

/// The host's `ledgerConfirms` producer: (ExportSealFrozenRequest) -> Bool, synchronous, short, for the worker thread (never the owner queue). true only if proven:
///  - HOST-SIDE equalities (not renderer proof; the renderer knows neither run nor epoch nor wire ordinal): the request's run id equals the prepared run's and `frozen.epoch` equals the prepared
///    run's export epoch (the rendererEpoch leg); a prepared run without an export epoch confirms nothing;
///  - RENDERER-SIDE (`handle.confirmPresented`, the renderer's own record table): this exact surface identity (all four fields; the surface revision is not the photon mint revision) has a present
///    command that completed OK there, with ONE recorded exact rational PTS equal to `frozen.ptsUs` (`ptsNum * 1_000_000 == ptsUs * ptsDen`). `originUs` is a separate host leg and is not used.
/// It does NOT bind the wire ordinal to the surface (host-side claim), is not scanout proof, not a seal, and never reads the seal receiver, ACKs, scripts or the host's frozen map. No closure passed in = false.
public enum ExportLedgerConfirms {
    public static func make(binding b: ExportPreparedRun, handle: PhotonExportReadbackHandle) -> (ExportSealFrozenRequest) -> Bool {
        { frozen in
            guard let epoch = b.run.exportEpoch, frozen.epoch == epoch, frozen.runId == b.run.runId else { return false }
            return handle.confirmPresented(frozen.identity, frozen.ptsUs)
        }
    }
}

extension ExportFrameWireChannel {
    /// The composition of one run's frame channel from its real parts: the seal query client supplies both the per-request freeze
    /// (freezeRequest) and the chain-seal re-query (requerySeal), so the re-query is bound to the map frozen inside the request's owner-queue
    /// transaction and never to a current snapshot. The client's own fail-closed defaults apply: until its dirty read and ledger confirmation are
    /// supplied, requery yields no proof. The per-frame reserved acquire and the run's epoch legs are optional and default to none (the
    /// channel then has no renderer-state witness). This composes; it asserts nothing. The caller must call `sealClient.invalidate(_:)` on
    /// cancel, unload, reconnect, load change and epoch change.
    public static func composed(emitter: ExportWireEmitter, settlement: ExportFrameSettlement, sealClient: ExportSealQueryClient,
                                requiredScripts: Set<String> = ExportBarrierScripts.required, settleTimeout: TimeInterval = 10, sealTimeout: TimeInterval = 2,
                                wireTiming: @escaping (_ entry: ExportPtsPlanEntry) -> (ptsUs: Int64, originUs: Int64)?,
                                reservedAcquire: ExportFrameWireChannel.ReservedAcquire? = nil,
                                epochLegs: ExportFrameWireChannel.EpochLegs? = nil) -> ExportFrameWireChannel {
        ExportFrameWireChannel(emitter: emitter, settlement: settlement, requiredScripts: requiredScripts, settleTimeout: settleTimeout, sealTimeout: sealTimeout,
                               wireTiming: wireTiming,
                               requerySeal: { epoch, ordinal in sealClient.requery(epoch: epoch, wireOrdinal: ordinal) },
                               freezeRequest: { frozen in sealClient.noteFrozen(frozen) },
                               reservedAcquire: reservedAcquire, epochLegs: epochLegs)
    }
}
