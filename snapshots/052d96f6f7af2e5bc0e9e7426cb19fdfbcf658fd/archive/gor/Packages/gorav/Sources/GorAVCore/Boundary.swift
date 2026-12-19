import Foundation
import GorAVCAtomics

/// No media bytes, credentials or runtime player are part of this Stage 0 contract.
///
/// IDENTITY AUTHORITY (architect full verdict S4): a SessionID's public
/// init carries NO authority. Production playback identity is issued ONLY
/// by PlaybackIdentityAuthority - one owner-issued opaque identity shared
/// across decoder/audio/display/ledger for a run, with a separate
/// seek/presentation revision. Per-lane minting (String+UInt64 forms,
/// hashes, fixed shell epochs) is a contract violation; explicit-epoch
/// construction remains for TEST FIXTURES ONLY and mints nothing.
public struct SessionID: Hashable, Sendable {
    public let epoch: UInt64
    /// S7: NOT a mint. Production identities come ONLY from
    /// PlaybackIdentityAuthority.issue() (one owner-issued opaque
    /// identity per run). This unchecked constructor exists for
    /// REFUSAL/FOREIGN-SESSION TESTS, which must fabricate arbitrary
    /// unissued ids to prove they are refused; naming it unchecked
    /// keeps forgery out of production call sites by inspection.
    public init(uncheckedEpoch: UInt64) { self.epoch = uncheckedEpoch }
}

/// The single owner of playback identity issuance (S4). Monotonic atomic
/// issuance; wrap is TYPED EXHAUSTION (nil), never a recycled identity.
public final class PlaybackIdentityAuthority: @unchecked Sendable {
    public static let shared = PlaybackIdentityAuthority()
    /// C-owned atomic cell (GorAVCAtomics); failable alloc = typed refusal.
    private let lastIssued: UnsafeMutableRawPointer?
    private init() { lastIssued = gorav_acell_create(0) }
    deinit { if let c = lastIssued { gorav_acell_destroy(c) } }
    /// Issue the next opaque session identity, or nil at typed exhaustion.
    public func issue() -> SessionID? {
        guard let c = lastIssued else { return nil }     // typed cell refusal
        while true {
            let last = gorav_aload(c)
            if last == UInt64.max { return nil }         // typed exhaustion, never wrap
            var e = last
            if gorav_acas(c, &e, last &+ 1) != 0 { return SessionID(uncheckedEpoch: last &+ 1) }
        }
    }
    /// Seek/presentation revision (S4): separate from session identity.
    /// A seek NEVER mints a new session; it bumps the run's revision.
    public final class PresentationRevision: @unchecked Sendable {
        private let cell: UnsafeMutableRawPointer?
        public init() { cell = gorav_acell_create(0) }
        deinit { if let c = cell { gorav_acell_destroy(c) } }
        public var current: UInt64 { guard let c = cell else { return 0 }; return gorav_aload(c) }
        public func bump() -> UInt64 { guard let c = cell else { return 0 }; return gorav_afetch_add(c, 1) &+ 1 }
    }
}

public struct SourceDescriptor: Equatable, Sendable {
    public enum Kind: Equatable, Sendable { case local, remote, webTorrent, iptv, ytdl, archiveOrg }
    public let id: String
    public let kind: Kind
    public let seekable: Bool
    public init(id: String, kind: Kind, seekable: Bool) {
        self.id = id; self.kind = kind; self.seekable = seekable
    }
}

/// Identity of one opened local file, read from that open descriptor (fstat),
/// never from a second open of the path.
public struct SourceOpenIdentity: Equatable, Sendable {
    public let device: UInt64
    public let inode: UInt64
    public let bytes: Int64
    public let mtimeNs: Int64
    public init(device: UInt64, inode: UInt64, bytes: Int64, mtimeNs: Int64) {
        self.device = device; self.inode = inode; self.bytes = bytes; self.mtimeNs = mtimeNs
    }
}

/// Identity of the open object a decoder session is reading, bound to that
/// session and open generation. resolvedPath is descriptive only: the proof is
/// `identity`, read from the descriptor the decoder itself reads through.
public struct SourceOpenReceipt: Equatable, Sendable {
    public let identity: SourceOpenIdentity
    public let session: UInt64
    public let openGeneration: UInt64
    public let resolvedPath: String
    public init(identity: SourceOpenIdentity, session: UInt64, openGeneration: UInt64, resolvedPath: String) {
        self.identity = identity; self.session = session
        self.openGeneration = openGeneration; self.resolvedPath = resolvedPath
    }
}

// Free-function shims: LocalFileOpenHandle has members named read/close, which
// would shadow the system calls inside the class.
private func sysRead(_ fd: Int32, _ buffer: UnsafeMutableRawPointer, _ count: Int) -> Int { read(fd, buffer, count) }
private func sysClose(_ fd: Int32) -> Int32 { close(fd) }

/// Gate 1 intake receipt (ops, 2026-12-12): print-only instrumentation, off unless
/// a run arms it. Identities come from fstat on the descriptor, never from a path.
public enum Gate1Intake {
    public struct Ident: Hashable, Sendable {
        public let dev: UInt64
        public let ino: UInt64
        public init(dev: UInt64, ino: UInt64) { self.dev = dev; self.ino = ino }
    }
    private static let lock = NSLock()
    private static var intake: Ident? = nil
    private static var releases: [Ident: Int] = [:]
    private static var opened: [Ident] = []

    /// Arm with the intake directory descriptor. nil when the fd is not a directory.
    public static func arm(intakeFD: Int32) -> Ident? {
        var st = stat()
        guard fstat(intakeFD, &st) == 0, (st.st_mode & S_IFMT) == S_IFDIR else { return nil }
        let id = Ident(dev: UInt64(truncatingIfNeeded: st.st_dev), ino: UInt64(truncatingIfNeeded: st.st_ino))
        lock.lock(); intake = id; releases = [:]; opened = []; lock.unlock()
        return id
    }

    public static var isArmed: Bool { lock.lock(); defer { lock.unlock() }; return intake != nil }

    /// G1-INTAKE: the intake directory identity plus the name used under it.
    public static func emitIntake(name: String) {
        lock.lock(); let i = intake; lock.unlock()
        guard let i else { return }
        print("G1-INTAKE dev=\(i.dev) ino=\(i.ino) name=\(name)")
    }

    static func noteOpen(_ id: SourceOpenIdentity) {
        lock.lock()
        guard let i = intake else { lock.unlock(); return }
        opened.append(Ident(dev: id.device, ino: id.inode))
        lock.unlock()
        print("G1-OPEN dev=\(id.device) ino=\(id.inode) from_dev=\(i.dev) from_ino=\(i.ino)")
    }

    static func noteRelease(_ id: SourceOpenIdentity) {
        lock.lock()
        guard intake != nil else { lock.unlock(); return }
        let k = Ident(dev: id.device, ino: id.inode)
        let n = (releases[k] ?? 0) + 1
        releases[k] = n
        lock.unlock()
        print("G1-RELEASE dev=\(id.device) ino=\(id.inode) releases=\(n)")
    }

    public static func openedIdentities() -> [Ident] { lock.lock(); defer { lock.unlock() }; return opened }

    /// G1-TERMINAL: intake identity and how many distinct identities were opened.
    public static func emitTerminal() {
        lock.lock(); let i = intake; let distinct = Set(opened).count; lock.unlock()
        guard let i else { return }
        print("G1-TERMINAL intake_dev=\(i.dev) intake_ino=\(i.ino) identities=\(distinct)")
    }
}

/// One read-only descriptor, opened once. Reads, seeks and the identity all go
/// through the same descriptor, so the identity is the identity of the bytes read.
/// Not thread-safe by itself: the owner serialises calls.
public final class LocalFileOpenHandle {
    public enum ReadResult: Equatable { case bytes(Int), endOfFile, failure(Int32) }
    private var fd: Int32
    public let identityAtOpen: SourceOpenIdentity

    public static func identity(ofDescriptor fd: Int32) -> SourceOpenIdentity? {
        var st = stat()
        guard fstat(fd, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG, st.st_size >= 0 else { return nil }
        #if canImport(Darwin)
        let sec = Int64(st.st_mtimespec.tv_sec), nsec = Int64(st.st_mtimespec.tv_nsec)
        #else
        let sec = Int64(st.st_mtim.tv_sec), nsec = Int64(st.st_mtim.tv_nsec)
        #endif
        let (secNs, o1) = sec.multipliedReportingOverflow(by: 1_000_000_000)
        let (mtimeNs, o2) = secNs.addingReportingOverflow(nsec)
        guard !o1, !o2, mtimeNs > 0 else { return nil }
        return SourceOpenIdentity(device: UInt64(truncatingIfNeeded: st.st_dev), inode: UInt64(truncatingIfNeeded: st.st_ino),
                                  bytes: Int64(st.st_size), mtimeNs: mtimeNs)
    }

    /// nil when the path is not a regular file or cannot be opened for reading.
    public init?(path: String) {
        let opened = open(path, O_RDONLY | O_CLOEXEC)
        guard opened >= 0 else { return nil }
        guard let id = LocalFileOpenHandle.identity(ofDescriptor: opened) else { _ = sysClose(opened); return nil }
        fd = opened
        identityAtOpen = id
        Gate1Intake.noteOpen(id)
    }
    /// Gate 1 audio card: open a name relative to an already-open directory
    /// descriptor, so the intake FD names the object and the identity is read
    /// from the descriptor the demuxer reads through, never from a second open
    /// of the path.
    public init?(directoryFD: Int32, name: String) {
        guard directoryFD >= 0, !name.isEmpty, !name.hasPrefix("/") else { return nil }
        let opened = openat(directoryFD, name, O_RDONLY | O_CLOEXEC)
        guard opened >= 0 else { return nil }
        guard let id = LocalFileOpenHandle.identity(ofDescriptor: opened) else { _ = sysClose(opened); return nil }
        fd = opened
        identityAtOpen = id
        Gate1Intake.noteOpen(id)
    }
    deinit { close() }

    public var isOpen: Bool { fd >= 0 }

    /// Identity of the descriptor now. Differs from identityAtOpen when the open
    /// object was modified in place; nil when closed.
    public func currentIdentity() -> SourceOpenIdentity? {
        fd >= 0 ? LocalFileOpenHandle.identity(ofDescriptor: fd) : nil
    }

    public func read(into buffer: UnsafeMutableRawPointer, count: Int) -> ReadResult {
        guard fd >= 0, count > 0 else { return .failure(EBADF) }
        while true {
            let n = sysRead(fd, buffer, count)
            if n > 0 { return .bytes(n) }
            if n == 0 { return .endOfFile }
            if errno == EINTR { continue }
            return .failure(errno)
        }
    }

    /// SEEK_SET / SEEK_CUR / SEEK_END only; nil on any failure.
    public func seek(offset: Int64, whence: Int32) -> Int64? {
        guard fd >= 0, whence == SEEK_SET || whence == SEEK_CUR || whence == SEEK_END else { return nil }
        let r = lseek(fd, off_t(offset), whence)
        return r < 0 ? nil : Int64(r)
    }

    public func close() {
        guard fd >= 0 else { return }
        let old = fd
        fd = -1
        if Gate1Intake.isArmed, let id = LocalFileOpenHandle.identity(ofDescriptor: old) {
            Gate1Intake.noteRelease(id)
        }
        _ = sysClose(old)
    }
}

public enum StopReason: Equatable, Sendable { case user, replaced, endOfFile, failure }
public enum Lifecycle: Equatable, Sendable {
    case idle, opening, ready, playing, paused, buffering, ended(StopReason), failed
}
public struct SessionSnapshot: Equatable, Sendable {
    public let id: SessionID
    public let source: SourceDescriptor
    public let lifecycle: Lifecycle
    public init(id: SessionID, source: SourceDescriptor, lifecycle: Lifecycle) {
        self.id = id; self.source = source; self.lifecycle = lifecycle
    }
}

/// A backend can be an mpv adapter first. Native demux/decode and render backends
/// are later implementations, not capabilities asserted by this interface.
public protocol PlaybackBackend: AnyObject {
    func open(_ source: SourceDescriptor, session: SessionID) async throws
    func stop(session: SessionID, reason: StopReason) async
    func seek(seconds: Double, session: SessionID, requestID: UInt64) async throws
    func snapshot(session: SessionID) async -> SessionSnapshot?
}

/// Pure epoch gate for callbacks from async backends. Source/event correlation
/// remains backend-specific and must not be inferred from arrival order alone.
public struct SessionGate: Sendable {
    public private(set) var active: SessionID?
    public init() {}
    /// S7: the gate CONSUMES an owner-issued identity; it never mints
    /// one (PlaybackIdentityAuthority is the single issuance owner).
    @discardableResult public mutating func begin(_ id: SessionID) -> SessionID {
        active = id
        return id
    }
    public mutating func stop() { active = nil }
    public func accepts(_ id: SessionID) -> Bool { active == id }
}
