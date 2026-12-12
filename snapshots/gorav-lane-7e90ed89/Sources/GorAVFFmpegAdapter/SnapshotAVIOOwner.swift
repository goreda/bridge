// AUTHORED NEW, SOURCE ONLY / NOT_RUN. Owns custom IO, not AVFormatContext.
import Foundation
import CFFmpeg
import GorAVCore

/// Custom IO owned by one decoder session; closed only after the format stopped using it.
protocol CustomIOOwner: AnyObject {
    var io: UnsafeMutablePointer<AVIOContext>? { get }
    func close()
}

final class SnapshotAVIOOwner: CustomIOOwner {
    private(set) var io: UnsafeMutablePointer<AVIOContext>?
    private var opaque: UnsafeMutableRawPointer?

    init(snapshot: ImmutableInputSnapshot) throws {
        let retained = Unmanaged.passRetained(SnapshotAVIOBox(snapshot: snapshot))
        let pointer = retained.toOpaque()
        guard let allocation = av_malloc(4096) else {
            retained.release()
            throw FFmpegSoftwareDecoder.OpenError.rejected("custom IO buffer allocation failed")
        }
        let buffer = allocation.assumingMemoryBound(to: UInt8.self)
        guard let context = avio_alloc_context(buffer, 4096, 0, pointer,
                                               SnapshotAVIOBridge.read, nil, SnapshotAVIOBridge.seek) else {
            av_free(allocation) // no context took ownership
            retained.release()
            throw FFmpegSoftwareDecoder.OpenError.rejected("custom IO context allocation failed")
        }
        io = context
        opaque = pointer
    }

    // Must run only after the owning format stopped using pb/callbacks.
    // Same serialized native queue as open/nextEvent/close; no host-thread proof.
    func close() {
        gorav_free_custom_avio(&io)
        if let pointer = opaque {
            opaque = nil
            Unmanaged<SnapshotAVIOBox>.fromOpaque(pointer).release()
        }
    }
    deinit { close() }
}

/// Custom IO over one LocalFileOpenHandle. The handle's descriptor is the only
/// way the demuxer reaches the file, so its fstat identity describes the bytes
/// the session reads. Same ownership rules as SnapshotAVIOOwner.
final class LocalFileAVIOOwner: CustomIOOwner {
    private(set) var io: UnsafeMutablePointer<AVIOContext>?
    private var opaque: UnsafeMutableRawPointer?
    let handle: LocalFileOpenHandle
    static let bufferSize: Int32 = 32768

    init(handle: LocalFileOpenHandle) throws {
        self.handle = handle
        let retained = Unmanaged.passRetained(LocalFileAVIOBox(handle: handle))
        let pointer = retained.toOpaque()
        guard let allocation = av_malloc(Int(LocalFileAVIOOwner.bufferSize)) else {
            retained.release()
            throw FFmpegSoftwareDecoder.OpenError.rejected("custom IO buffer allocation failed")
        }
        let buffer = allocation.assumingMemoryBound(to: UInt8.self)
        guard let context = avio_alloc_context(buffer, LocalFileAVIOOwner.bufferSize, 0, pointer,
                                               LocalFileAVIOBridge.read, nil, LocalFileAVIOBridge.seek) else {
            av_free(allocation)
            retained.release()
            throw FFmpegSoftwareDecoder.OpenError.rejected("custom IO context allocation failed")
        }
        io = context
        opaque = pointer
    }

    // Same serialized native queue as open/nextEvent/close. Closes the descriptor
    // after the format stopped using pb.
    func close() {
        gorav_free_custom_avio(&io)
        if let pointer = opaque {
            opaque = nil
            Unmanaged<LocalFileAVIOBox>.fromOpaque(pointer).release()
        }
        handle.close()
    }
    deinit { close() }
}

final class LocalFileAVIOBox {
    let handle: LocalFileOpenHandle
    private let lock = NSLock()
    init(handle: LocalFileOpenHandle) { self.handle = handle }

    func readPacket(_ dst: UnsafeMutablePointer<UInt8>?, _ size: Int32) -> Int32 {
        guard let dst = dst, size > 0 else { return gorav_av_err_einval() }
        lock.lock(); defer { lock.unlock() }
        switch handle.read(into: dst, count: Int(size)) {
        case .bytes(let n): return Int32(n)
        case .endOfFile: return gorav_av_err_eof()
        case .failure(let code): return -code // AVERROR(errno) on POSIX
        }
    }

    func seek(_ off: Int64, _ whence: Int32) -> Int64 {
        lock.lock(); defer { lock.unlock() }
        if whence == AVSEEK_SIZE { return handle.currentIdentity()?.bytes ?? Int64(gorav_av_err_einval()) }
        // FORCE is a hint bit; the position is still set exactly.
        let plain = whence & ~Int32(AVSEEK_FORCE)
        return handle.seek(offset: off, whence: plain) ?? Int64(gorav_av_err_einval())
    }
}

enum LocalFileAVIOBridge {
    static let read: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32 = { opaque, buf, size in
        guard let opaque = opaque else { return gorav_av_err_einval() }
        return Unmanaged<LocalFileAVIOBox>.fromOpaque(opaque).takeUnretainedValue().readPacket(buf, size)
    }
    static let seek: @convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64 = { opaque, off, whence in
        guard let opaque = opaque else { return Int64(gorav_av_err_einval()) }
        return Unmanaged<LocalFileAVIOBox>.fromOpaque(opaque).takeUnretainedValue().seek(off, whence)
    }
}
