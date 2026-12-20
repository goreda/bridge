// Playback/Engine.swift
// Engine observation: engine-neutral observed player state, live player peer observation and the player-window marker map.
// Uses: Foundation
// Engine: none
import Foundation
import AppKit
import CoreGraphics

// MARK: - EngineObservation.swift

//
//  EngineObservation.swift
//  gor - G4 observation surface (arch-195b, gor side)
//
//  Engine-neutral view of the player properties PPController observes today.
//  The mpv PollEngine keeps its exact tiers and cadence; this file owns:
//    - EngineProperty: the neutral keys and the single-source mpv<->neutral
//      name mapping (no mpv property name literal anywhere upstream),
//    - EngineObservedState: the typed snapshot consumers (G5 control bus,
//      G6 presentation receipt) read instead of raw [String: Any] stores,
//    - EngineObservationTranslator: pure store-snapshot -> state translation,
//    - EngineObservationCenter: the live sink PPController publishes every
//      poll flush into; consumers add observers or poll latest().
//  A future gorav backend publishes the same EngineObservedState and no
//  consumer changes.
//
//  Foundation-only on purpose: the file compiles and is checked on Linux
//  (no AppKit) via g4-observation-tests/main.swift.
//

// MARK: - EngineProperty (neutral keys, single-source mpv mapping)

/// The properties of the G4 observation surface. The Swift case name is the
/// engine-neutral key; the raw value is the mpv property name (the ONLY
/// place mpv names for this surface are written down).
public enum EngineProperty: String, CaseIterable {
    case timePos = "time-pos"
    case duration = "duration"
    case paused = "pause"
    case eofReached = "eof-reached"
    case idleActive = "idle-active"
    case metadata = "metadata"
    case mediaTitle = "media-title"
    case videoDisplayWidth = "video-params/dw"
    case videoDisplayHeight = "video-params/dh"
    case videoStereoMode = "video-params/stereo-in"
    case videoRotation = "video-params/rotate"
    case displayWidth = "dwidth"
    case displayHeight = "dheight"
    case containerFPS = "container-fps"
    case estimatedVideoFPS = "estimated-vf-fps"
    case displayFPS = "display-fps"
    case frameDropCount = "frame-drop-count"
    case decoderFrameDropCount = "decoder-frame-drop-count"
    case hwdecCurrent = "hwdec-current"

    /// mpv-side property name for IPC tables (PollEngine tiers).
    public var mpvName: String { rawValue }
    /// Engine-neutral key (the Swift case name).
    public var neutralName: String { String(describing: self) }
}

// MARK: - EngineObservedState (typed snapshot)

public struct EngineVideoParams: Equatable {
    public var displayWidth: Double?
    public var displayHeight: Double?
    public var stereoMode: String?
    public var rotationDegrees: Double?
    public init(displayWidth: Double? = nil, displayHeight: Double? = nil,
                stereoMode: String? = nil, rotationDegrees: Double? = nil) {
        self.displayWidth = displayWidth
        self.displayHeight = displayHeight
        self.stereoMode = stereoMode
        self.rotationDegrees = rotationDegrees
    }
}

public struct EngineObservedState: Equatable {
    public var timePos: Double?
    public var duration: Double?
    public var paused: Bool?
    public var eofReached: Bool?
    public var idleActive: Bool?
    public var metadata: [String: String]?
    public var mediaTitle: String?
    public var videoParams: EngineVideoParams
    public var displayWidth: Double?
    public var displayHeight: Double?
    public var containerFPS: Double?
    public var estimatedVideoFPS: Double?
    public var displayFPS: Double?
    public var frameDropCount: Int?
    public var decoderFrameDropCount: Int?
    public var hwdecCurrent: String?
    public init() {
        videoParams = EngineVideoParams()
    }
}

// MARK: - EngineObservationTranslator (pure)

public enum EngineObservationTranslator {
    /// Raw poll-store snapshot (mpv property names, JSON-decoded values) ->
    /// typed neutral state. A missing, NSNull, or mistyped entry maps to nil,
    /// never to a fabricated default. Values pass through as delivered,
    /// including NaN/inf (mirrors today's store semantics; consumers decide).
    public static func translate(_ results: [String: Any]) -> EngineObservedState {
        func double(_ p: EngineProperty) -> Double? {
            guard let v = results[p.mpvName] else { return nil }
            if let d = v as? Double { return d }
            if let n = v as? NSNumber { return n.doubleValue }
            if let i = v as? Int { return Double(i) }
            return nil
        }
        func bool(_ p: EngineProperty) -> Bool? {
            guard let v = results[p.mpvName] else { return nil }
            if let b = v as? Bool { return b }
            if let n = v as? NSNumber { return n.boolValue }
            return nil
        }
        func int(_ p: EngineProperty) -> Int? {
            guard let v = results[p.mpvName] else { return nil }
            // Exact bridging first: integer NSNumbers land here; a fractional
            // NSNumber fails this cast instead of truncating.
            if let i = v as? Int { return i }
            // Fractional Doubles are rejected, never truncated.
            if let d = v as? Double { return d == d.rounded() ? Int(d) : nil }
            if let n = v as? NSNumber { return n.intValue }
            return nil
        }
        func string(_ p: EngineProperty) -> String? {
            guard let v = results[p.mpvName] else { return nil }
            return v as? String
        }
        var state = EngineObservedState()
        state.timePos = double(.timePos)
        state.duration = double(.duration)
        state.paused = bool(.paused)
        state.eofReached = bool(.eofReached)
        state.idleActive = bool(.idleActive)
        state.mediaTitle = string(.mediaTitle)
        if let m = results[EngineProperty.metadata.mpvName] as? [String: String] {
            state.metadata = m
        } else if let m = results[EngineProperty.metadata.mpvName] as? [String: Any] {
            // Mixed-value dictionaries keep only their string entries.
            var out = [String: String]()
            for (k, v) in m { if let s = v as? String { out[k] = s } }
            state.metadata = out
        }
        state.videoParams = EngineVideoParams(
            displayWidth: double(.videoDisplayWidth),
            displayHeight: double(.videoDisplayHeight),
            stereoMode: string(.videoStereoMode),
            rotationDegrees: double(.videoRotation))
        state.displayWidth = double(.displayWidth)
        state.displayHeight = double(.displayHeight)
        state.containerFPS = double(.containerFPS)
        state.estimatedVideoFPS = double(.estimatedVideoFPS)
        state.displayFPS = double(.displayFPS)
        state.frameDropCount = int(.frameDropCount)
        state.decoderFrameDropCount = int(.decoderFrameDropCount)
        state.hwdecCurrent = string(.hwdecCurrent)
        return state
    }
}

// MARK: - EngineObservationCenter (live sink)

/// The single publication point for the neutral surface. PPController's
/// PollEngine ingests one translated snapshot per flush; G5/G6 consumers
/// either poll latest() or register an observer. Thread-safe; observers are
/// called synchronously on the ingesting queue (the main queue in the
/// shipped wiring) in registration order, after `current` is updated.
public final class EngineObservationCenter {
    public static let shared = EngineObservationCenter()
    public typealias Observer = (EngineObservedState) -> Void

    private let lock = NSLock()
    private var current: EngineObservedState?
    private var observers: [Int: Observer] = [:]
    private var nextToken = 0
    /// Total ingests since process start; checks and future liveness use it.
    public private(set) var ingestedCount: UInt64 = 0

    public init() {}

    public func ingest(_ state: EngineObservedState) {
        lock.lock()
        current = state
        ingestedCount &+= 1
        let snapshot = observers.sorted { $0.key < $1.key }.map { $0.value }
        lock.unlock()
        for observer in snapshot { observer(state) }
    }

    public func latest() -> EngineObservedState? {
        lock.lock()
        defer { lock.unlock() }
        return current
    }

    /// Returns a token for removeObserver(_:).
    @discardableResult
    public func addObserver(_ observer: @escaping Observer) -> Int {
        lock.lock()
        let token = nextToken
        nextToken += 1
        observers[token] = observer
        lock.unlock()
        return token
    }

    public func removeObserver(_ token: Int) {
        lock.lock()
        observers[token] = nil
        lock.unlock()
    }
}

// MARK: - PlayerPeerObservation.swift

/// Bounded observation of the other live player processes of THIS app, read-only.
///
/// Player-window identity is a process-owned, read-only publication: the owning process alone stamps
/// its player overlay (a borderless window; the title is never shown) with its own getpid() and the
/// window server's real windowNumber (PlayerPeerMarkerMap.marker). A peer counts ONLY when the
/// CGWindowList row's owner pid, the pid embedded in the marker and the kCGWindowNumber all agree,
/// the process resolves to a live same-bundle NSRunningApplication with a launch date, and the
/// converted bounds centre lands on a known NSScreen in this process's screen group. Any other
/// outcome is a typed unknown in the returned Snapshot: observers MUST NOT plan with a partial
/// group - a peer that cannot be resolved is not absent, it is unknown. No other application's
/// window is ever counted as a player, even one carrying a lookalike marker. Peers are read only:
/// no commands, no spawns. The marker is not authentication against a compromised own process.
///
/// If the window server exposes no titles (privacy setting), the player windows of this app read as
/// unpublished: the group reports unknown, tiling stays inactive and reports unavailable via
/// PlayerTilingState.unfinished. No privacy grant is requested and no arbitrary window is used.
enum PlayerPeerObservation {
    /// One verified peer. `size` is the observed player-window size in points.
    struct Observed {
        let pid: Int32
        let launch: Double      // launchDate seconds since 1970; ties break by pid
        let screenID: UInt32
        let size: (width: Double, height: Double)?
    }
    /// A same-bundle process whose membership could NOT be resolved this pass. While any of these
    /// exist the screen-group membership is unknown and placement must be refused, not planned with
    /// the verified subset (an unresolved peer can hold a cell the plan would hand out again).
    enum Refusal {
        case ownBundleUnavailable                    // this process has no bundle id: membership unknowable
        case playerWindowUnpublished(pid: Int32)     // live process, no verified marker window this pass
        case playerWindowAmbiguous(pid: Int32, count: Int)  // several windows claim the player marker
        case noLaunchDate(pid: Int32)                // no stable order: refuse rather than guess
        case ambiguousScreen(pid: Int32)             // bounds convert to no known screen (display transition)
    }
    /// What one observation pass knows about the screen group.
    struct Snapshot {
        let peers: [Observed]
        let unknown: [Refusal]
        /// true only when every live same-bundle process resolved cleanly; false = membership unknown.
        var reliable: Bool { unknown.isEmpty }
    }

    /// The distributed, payload-free recompute hint. UNTRUSTED: any process can post it, so it is
    /// never state - observers only re-read CGWindowList, and hints are rate-coalesced below.
    private static let membershipName = Notification.Name("gor.player-tiling.membership-changed")

    /// Pids whose windows carried an unverifiable gor-player marker in the last observe() pass.
    private(set) static var lastForeignClaims: [Int32] = []

    /// Snapshot reuse for the tiling hotpath: a reliable pass (no unknowns) is reused by later ticks
    /// until a change source fires. observeChanges bumps the generation on every launch, terminate and
    /// membership hint - including hints the 0.2 s coalescer drops - so a peer's landed move or a
    /// process coming or going always forces one fresh enumeration. Unreliable passes are never
    /// cached: a peer still publishing its window must be re-enumerated by every bounded re-check.
    private static var snapshotCache: (ownPID: Int32, ownScreenID: UInt32, generation: UInt64, snapshot: Snapshot)?
    private static var snapshotGeneration: UInt64 = 0

    static func screenID(of screen: NSScreen) -> UInt32 {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32) ?? 0
    }
    static func screen(withID id: UInt32) -> NSScreen? {
        NSScreen.screens.first { screenID(of: $0) == id }
    }

    /// First-party membership entry for THIS process: pid from getpid(), launch date from
    /// NSRunningApplication.current, screen and size supplied by the caller from its own window facts.
    /// No marker proof applies to self - the marker exists so OTHER processes can verify us; a process
    /// knows its own identity directly. A missing launch date means no stable order, so the caller
    /// refuses placement, the same standard a peer without a launch date is held to.
    static func ownPeer(screenID: UInt32, size: (width: Double, height: Double)?) -> Observed? {
        guard let launch = NSRunningApplication.current.launchDate?.timeIntervalSince1970 else { return nil }
        return Observed(pid: getpid(), launch: launch, screenID: screenID, size: size)
    }

    /// One observation pass over this process's screen group (own process excluded). The AppKit facts
    /// (window rows, running processes) are handed to the pure PlayerPeerMarkerMap; this adapter only
    /// adds screen resolution. An own process without a bundle id makes membership unknowable.
    static func observe(ownPID: Int32, ownScreenID: UInt32) -> Snapshot {
        if let c = snapshotCache, c.ownPID == ownPID, c.ownScreenID == ownScreenID, c.generation == snapshotGeneration {
            return c.snapshot
        }
        let snap = observeFresh(ownPID: ownPID, ownScreenID: ownScreenID)
        snapshotCache = snap.reliable ? (ownPID, ownScreenID, snapshotGeneration, snap) : nil
        return snap
    }

    /// One fresh enumeration pass (the pre-cache observe body, unchanged).
    private static func observeFresh(ownPID: Int32, ownScreenID: UInt32) -> Snapshot {
        let rawEntries = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        let entries = rawEntries.compactMap { row -> PlayerPeerMarkerMap.Entry? in
            guard let pid = row[kCGWindowOwnerPID as String] as? Int32 else { return nil }
            let rect = boundsRect(row[kCGWindowBounds as String])
            return PlayerPeerMarkerMap.Entry(ownerPid: pid,
                                             name: row[kCGWindowName as String] as? String,
                                             number: row[kCGWindowNumber as String] as? Int,
                                             width: rect.map { Double($0.width) } ?? 0,
                                             height: rect.map { Double($0.height) } ?? 0)
        }
        var launchDates = [Int32: Double]()
        let candidates = NSWorkspace.shared.runningApplications.compactMap { app -> PlayerPeerMarkerMap.Candidate? in
            guard app.processIdentifier != ownPID, !app.isTerminated else { return nil }
            if let launch = app.launchDate?.timeIntervalSince1970 { launchDates[app.processIdentifier] = launch }
            return PlayerPeerMarkerMap.Candidate(pid: app.processIdentifier,
                                                 bundleIdentifier: app.bundleIdentifier,
                                                 hasLaunchDate: app.launchDate != nil)
        }
        let mapped = PlayerPeerMarkerMap.map(entries: entries, ownBundle: Bundle.main.bundleIdentifier,
                                             candidates: candidates)
        lastForeignClaims = mapped.foreign
        var unknown = [Refusal]()
        for issue in mapped.unknown {
            switch issue {
            case .ownBundleUnavailable: unknown.append(.ownBundleUnavailable)
            case .playerWindowUnpublished(let pid): unknown.append(.playerWindowUnpublished(pid: pid))
            case .playerWindowAmbiguous(let pid, let count): unknown.append(.playerWindowAmbiguous(pid: pid, count: count))
            case .noLaunchDate(let pid): unknown.append(.noLaunchDate(pid: pid))
            }
        }
        var peers = [Observed]()
        for (pid, hit) in mapped.verified {
            guard let launch = launchDates[pid] else {
                unknown.append(.noLaunchDate(pid: pid)); continue   // lost the race: refuse, never guess
            }
            guard let rect = boundsOf(number: hit.number, in: rawEntries) else {
                unknown.append(.playerWindowUnpublished(pid: pid)); continue
            }
            guard let screen = screenContaining(quartzBounds: rect) else {
                unknown.append(.ambiguousScreen(pid: pid)); continue
            }
            let sid = screenID(of: screen)
            guard sid == ownScreenID else { continue }   // a different screen group, not this tiling group
            peers.append(Observed(pid: pid, launch: launch, screenID: sid,
                                  size: (width: Double(rect.width), height: Double(rect.height))))
        }
        peers.sort { $0.launch != $1.launch ? $0.launch < $1.launch : $0.pid < $1.pid }
        return Snapshot(peers: peers, unknown: unknown)
    }

    private static func boundsOf(number: Int, in rows: [[String: Any]]) -> CGRect? {
        for row in rows {
            guard let n = row[kCGWindowNumber as String] as? Int, n == number,
                  let rect = boundsRect(row[kCGWindowBounds as String]) else { continue }
            return rect
        }
        return nil
    }

    /// Window-bounds value from a CGWindowList row (an untyped Any): a CFDictionary only when its
    /// runtime type id says so and the dictionary decodes to a rect; any other type or a failed
    /// decode is nil (the row's size stays unknown / the row is skipped), never a guess.
    private static func boundsRect(_ value: Any?) -> CGRect? {
        guard let value = value else { return nil }
        let object = value as AnyObject
        guard CFGetTypeID(object) == CFDictionaryGetTypeID() else { return nil }
        let dict = unsafeBitCast(object, to: CFDictionary.self)
        var rect = CGRect.zero
        return CGRectMakeWithDictionaryRepresentation(dict, &rect) ? rect : nil
    }

    /// CGWindowList bounds are in global Quartz coordinates (top-left origin); convert to AppKit
    /// coordinates and take the screen holding the window centre. nil = no screen claims it.
    private static func screenContaining(quartzBounds q: CGRect) -> NSScreen? {
        let screens = NSScreen.screens
        guard let primary = screens.first else { return nil }
        let cocoa = CGRect(x: q.minX, y: primary.frame.height - q.maxY,
                           width: q.width, height: q.height)
        let centre = NSPoint(x: cocoa.midX, y: cocoa.midY)
        return screens.first { NSPointInRect(centre, $0.frame) }
    }

    /// Observation-only change sources: this app's processes coming and going, and the untrusted
    /// payload-free recompute hints other processes post after a landed move (rate-coalesced: hints
    /// arriving within 0.2 s of the last accepted hint are dropped; the handler re-reads CGWindowList
    /// either way, so a dropped or forged hint changes nothing). Handler always runs on main.
    /// The returned tokens are block observers: they do NOT unregister on release - teardown must
    /// call removeObserver(_:) on each (applicationWillTerminate does, on both centers).
    static func observeChanges(_ handler: @escaping () -> Void) -> [NSObjectProtocol] {
        let wc = NSWorkspace.shared.notificationCenter
        let dc = DistributedNotificationCenter.default()
        let launch = wc.addObserver(forName: NSWorkspace.didLaunchApplicationNotification,
                                    object: nil, queue: .main) { _ in snapshotGeneration &+= 1; handler() }
        let term = wc.addObserver(forName: NSWorkspace.didTerminateApplicationNotification,
                                  object: nil, queue: .main) { _ in snapshotGeneration &+= 1; handler() }
        var lastHint = 0.0
        let membership = dc.addObserver(forName: membershipName, object: nil, queue: .main) { _ in
            snapshotGeneration &+= 1   // every hint invalidates, even one the coalescer drops
            let now = ProcessInfo.processInfo.systemUptime
            guard now - lastHint >= 0.2 else { return }   // rate-coalesced untrusted hint
            lastHint = now
            handler()
        }
        return [launch, term, membership]
    }

    /// Ask every process (including this one) to recompute from what it observes. Payload-free and
    /// untrusted by design: receivers only re-read CGWindowList, this message carries no state.
    static func postMembershipChanged() {
        DistributedNotificationCenter.default().postNotificationName(membershipName, object: nil,
                                                                     deliverImmediately: true)
    }
}

// MARK: - PlayerPeerMarkerMap.swift

/// The player-window marker mapping, pure (Foundation only): no CGWindowList, no NSRunningApplication,
/// no NSScreen. The AppKit adapter (PlayerPeerObservation) gathers the raw facts, hands them here, and
/// only does screen resolution itself - so nil bundle, missing title, duplicate marker and
/// number-mismatch are all verifiable without native APIs.
enum PlayerPeerMarkerMap {
    /// One raw window listing row, as read from CGWindowList by the caller.
    struct Entry {
        let ownerPid: Int32
        let name: String?          // kCGWindowName; nil when the listing exposes no title
        let number: Int?           // kCGWindowNumber; nil when absent
        let width: Double
        let height: Double
    }
    /// What the caller knows about one candidate process (from NSRunningApplication).
    struct Candidate {
        let pid: Int32
        let bundleIdentifier: String?
        let hasLaunchDate: Bool
    }
    enum Issue {
        case ownBundleUnavailable                    // this process has no bundle id: membership unknowable
        case playerWindowUnpublished(pid: Int32)     // live process, no verified marker window this pass
        case playerWindowAmbiguous(pid: Int32, count: Int)  // several windows claim the player marker
        case noLaunchDate(pid: Int32)                // no stable order: refuse rather than guess
    }
    struct Result {
        /// pid -> verified player window (number + size in points).
        var verified = [Int32: (number: Int, width: Double, height: Double)]()
        /// Membership blockers: while any exist, the group is unknown and placement must be refused.
        var unknown = [Issue]()
        /// Pids whose windows carried an unverifiable marker: diagnostics only, never blocking.
        var foreign = [Int32]()
    }

    /// The process-owned marker, stamped as the (invisible) title of the borderless player overlay by
    /// the owning process alone: the owner-writer marks exactly one window, binding its own
    /// getpid() and the window server's real number. This is NOT authentication against a
    /// compromised own process - it only distinguishes this app's player window from its panels.
    static func marker(pid: Int32, windowNumber: Int) -> String { "gor-player-\(pid)-\(windowNumber)" }

    /// Marker -> window number, only when the embedded pid equals the listing's owner pid and the
    /// embedded number is positive. A marker string alone never proves anything.
    static func parseMarker(_ name: String?, owner: Int32) -> Int? {
        guard let s = name, s.hasPrefix("gor-player-") else { return nil }
        let parts = s.dropFirst("gor-player-".count).split(separator: "-")
        guard parts.count == 2, let pid = Int32(parts[0]), pid == owner,
              let num = Int(parts[1]), num > 0 else { return nil }
        return num
    }

    /// Pure mapping. `ownBundle` nil or empty (an unbundled process) makes membership unknowable:
    /// typed unavailable, never an empty-but-reliable result. `candidates` must list every live
    /// same-bundle process except the caller's own pid; a candidate whose player window does not
    /// verify is unknown, never silently absent. Entries whose marker is unverifiable for their
    /// owner are foreign claims: recorded, never counted, never blocking.
    static func map(entries: [Entry], ownBundle: String?, candidates: [Candidate]) -> Result {
        var result = Result()
        guard let ownBundle, !ownBundle.isEmpty else {
            result.unknown.append(.ownBundleUnavailable)
            return result
        }
        var markerHits = [Int32: [(number: Int, width: Double, height: Double)]]()
        var foreignClaims = Set<Int32>()
        for entry in entries {
            if let num = parseMarker(entry.name, owner: entry.ownerPid) {
                guard let listed = entry.number, listed == num, entry.width >= 1, entry.height >= 1
                else { continue }   // marker and window-server number disagree, or no real bounds
                markerHits[entry.ownerPid, default: []].append((num, entry.width, entry.height))
            } else if let s = entry.name, s.hasPrefix("gor-player-") {
                foreignClaims.insert(entry.ownerPid)
            }
        }
        result.foreign = foreignClaims.filter { markerHits[$0] == nil }.sorted()
        for candidate in candidates {
            guard candidate.bundleIdentifier == ownBundle else { continue }   // not this app: never counted
            let pid = candidate.pid
            let hits = markerHits[pid] ?? []
            let numbers = Set(hits.map { $0.number })
            guard numbers.count <= 1 else {
                result.unknown.append(.playerWindowAmbiguous(pid: pid, count: numbers.count)); continue
            }
            guard let hit = hits.last else {
                result.unknown.append(.playerWindowUnpublished(pid: pid)); continue
            }
            guard candidate.hasLaunchDate else {
                result.unknown.append(.noLaunchDate(pid: pid)); continue
            }
            result.verified[pid] = hit
        }
        return result
    }
}
