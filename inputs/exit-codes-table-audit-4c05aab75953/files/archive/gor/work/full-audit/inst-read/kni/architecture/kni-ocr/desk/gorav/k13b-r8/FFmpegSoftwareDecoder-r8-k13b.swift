// AUTHORED_R4 replacement, r5 source revision (2026-10-16, ZDYM provider/build lane).
// NOT the pinned r1 member (pin 17071B/8d1921fd...); byte identity is not claimed.
// Role per DECODER-ONLY-TARGET-WIRING-r1: local software demux/decode adapter.
// Provider lock (P1): FFmpeg 8.0.1 @ 894da5ca, private-prefix headers/libs only.
// NOT_RUN: no compile/importer/native acceptance has run. FIXTURE-SPEC.json binds
// each finding (team2 D01-D16 + architect r4 REVISE points) to a NOT_RUN fixture.
// Header ABI (AVFrame/AVPacket field layout incl. key_frame, AVPixFmtDescriptor
// fields) is pinned by the P1 provider header set and remains UNVERIFIED here.
//
// Threading honesty: nativeQueue is a serial DispatchQueue - NOT a pinned host
// thread and NOT G1 host-thread proof. It provides turn-serialization only.
import Foundation
import CFFmpeg
import GorAVCore
import GorAVNativeProbeKit

/// Software-only local video decoder over the locked FFmpeg provider.
/// Decoder-only: no presentation, no GPU, no queue.
///
/// SESSION/OWNERSHIP MODEL (r5): ONE serialized owner turn (nativeQueue.sync)
/// contains every session/generation decision AND every native call. Lifecycle
/// state (currentSid, terminated, handle counter, retained frames, pending packet)
/// is read and mutated ONLY inside that turn - there is no pre-check outside the
/// queue. Open is one atomic queue turn (decision + setup), so a close queued
/// behind it can never interleave with opening: close either runs after open
/// committed (and closes the live session) or after open failed (and no-ops on
/// the nil session). Foreign session ids never touch native state.
///
/// Interrupt: AVIOInterruptCB with STABLE allocated storage (allocated before
/// open_input, torn down on close/deinit/failure). open_input itself is NOT
/// interruptible - stated, not hidden. Capability .ioOnly: aborts blocking
/// demux/AVIO reads that poll the callback; does NOT interrupt a stuck decode.
public final class FFmpegSoftwareDecoder: LocalVideoDecoder, @unchecked Sendable {
    public enum OpenError: Error, Equatable, Sendable {
        case rejected(String)
        case providerFailed(code: Int)
        case sessionBusy
    }
    public var interruptCapability: InterruptCapability { .ioOnly }

    private enum Pipeline: Equatable { case reading, flushing, drained }
    private enum NativeError: Error { case failed(Int, String) }

    public struct CloseReport: Equatable, Sendable {
        public let leakedHandles: [UInt64]
        public let droppedPendingPackets: Int
        public let leaseTableLeaks: [UInt64]
        public let ledgerLeaks: [UInt64]
    }

    // MARK: queue-owned state (nativeQueue only - no access outside a queue turn)
    private let nativeQueue = DispatchQueue(label: "gorav.ffmpeg-software-decoder.native")
    private var currentSid: UInt64?
    private var terminated = false
    private var nextHandle: UInt64 = 0
    private var fmt: UnsafeMutablePointer<AVFormatContext>?
    private var codecCtx: UnsafeMutablePointer<AVCodecContext>?
    private var videoStreamIndex: Int32 = -1
    private var pipeline: Pipeline = .reading
    private var pendingPacket: UnsafeMutablePointer<AVPacket>?
    private var pendingPacketBytes: Int = 0
    private var pendingAdmitted = false
    private var pendingOpened: DecodeEvent?
    /// r6: bounded, allowlisted pixel layout. rowBytes = visible pixel bytes per
    /// row (padding EXCLUDED); rows = plane height; stride = provider linesize.
    private struct PlaneLayout {
        let rowBytes: Int
        let rows: Int
        let stride: Int
        /// Bytes a bounded reader may touch: full strides except the last row,
        /// which contributes only its visible bytes.
        var readableExtent: Int { rows > 0 ? stride * (rows - 1) + rowBytes : 0 }
    }
    private struct RetainedFrame {
        let frame: UnsafeMutablePointer<AVFrame>
        let planes: [PlaneLayout]
    }
    /// Bounded fixture pixel-format allowlist (r6 D06, r7 plane oracle): each
    /// plane carries its OWN (log2 shift w, log2 shift h, pixel step). Luma/plane 0
    /// is never chroma-shifted. Anything not listed, any non-positive stride, or a
    /// stride shorter than the visible row is an HONEST REFUSAL - no fallback.
    private struct PlaneSpec { let sw: Int; let sh: Int; let step: Int }
    private static func planeLayouts(format: AVPixelFormat, width w: Int, height h: Int,
                                     linesizes: [Int]) -> [PlaneLayout]? {
        let table: [(fmt: AVPixelFormat, planes: [PlaneSpec])] = [
            (AV_PIX_FMT_YUV420P, [PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 1, sh: 1, step: 1), PlaneSpec(sw: 1, sh: 1, step: 1)]),
            (AV_PIX_FMT_YUVJ420P, [PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 1, sh: 1, step: 1), PlaneSpec(sw: 1, sh: 1, step: 1)]),
            (AV_PIX_FMT_YUV422P, [PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 1, sh: 0, step: 1), PlaneSpec(sw: 1, sh: 0, step: 1)]),
            (AV_PIX_FMT_YUV444P, [PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 0, sh: 0, step: 1)]),
            (AV_PIX_FMT_NV12, [PlaneSpec(sw: 0, sh: 0, step: 1), PlaneSpec(sw: 1, sh: 1, step: 2)]),
            (AV_PIX_FMT_RGB24, [PlaneSpec(sw: 0, sh: 0, step: 3)]),
        ]
        guard let e = table.first(where: { $0.fmt == format }) else { return nil }
        var out: [PlaneLayout] = []
        for (i, spec) in e.planes.enumerated() {
            let stride = i < linesizes.count ? linesizes[i] : 0
            let visibleW = (w + (1 << spec.sw) - 1) >> spec.sw
            let rowBytes = visibleW * spec.step
            let rows = (h + (1 << spec.sh) - 1) >> spec.sh
            guard stride > 0, stride >= rowBytes, rowBytes > 0, rows > 0 else { return nil }
            out.append(PlaneLayout(rowBytes: rowBytes, rows: rows, stride: stride))
        }
        return out
    }
    private var retainedFrames: [UInt64: RetainedFrame] = [:]
    private var interruptSlotPtr: UnsafeMutablePointer<GorAVInterruptSlot>?
    private var pinnedRoots: [URL] = []  // empty = refuse all opens (r5 D12)
    /// r8 (architect ruling): an epoch is spent the moment its interrupt fence is
    /// exposed and is never reusable by this decoder instance (failed opens
    /// included) - a stale callback or delayed interrupt from a dead attempt can
    /// never match a later session by epoch. Explicit limit: the set grows by one
    /// entry per open attempt, unbounded.
    private var usedEpochs: Set<UInt64> = []
    private var closeReport: CloseReport?

    private let leases = FrameLeaseLedger()
    private let leaseTable = LeaseTable()
    private var feed = PacketFeedMachine(budget: .init(maxPackets: 64, maxBytes: 8 * 1024 * 1024))
    private let interruptSlot = SessionInterruptSlot()

    private final class InterruptBox {
        private let lock = NSLock(); private var flag = false
        func set() { lock.lock(); flag = true; lock.unlock() }
        func reset() { lock.lock(); flag = false; lock.unlock() }
        var isSet: Bool { lock.lock(); defer { lock.unlock() }; return flag }
    }
    private let interruptBox = InterruptBox()

    public init() {}

    /// Read of the last close report; the read itself is a queue turn.
    public var lastCloseReport: CloseReport? { nativeQueue.sync { closeReport } }

    // MARK: - pinned local roots (r5 D12)

    /// Pins the local roots admitted for open. Callable only while idle (no active
    /// session); the decision is a queue turn. Roots are symlink-resolved once here.
    /// Empty roots (the default) refuse every open - there is no implicit "/".
    public func pinLocalRoots(_ roots: [String]) throws {
        try nativeQueue.sync {
            guard currentSid == nil else { throw OpenError.sessionBusy }
            var resolved: [URL] = []
            for r in roots {
                // r6 R5-G: relative root input is refused - a pin must not depend
                // on an ambient cwd.
                guard r.hasPrefix("/") else {
                    throw OpenError.rejected("pinned root is not absolute: \(r)")
                }
                let u = URL(fileURLWithPath: r).resolvingSymlinksInPath().standardizedFileURL
                // AUTHORED NEW K13B (team2 candidate; ruling relayed to team2 via
                // its parent channel 2026-10-17): refuse a pin that RESOLVES
                // to the filesystem root - vacuous containment. Post-resolution
                // placement also covers "//", "/." and symlink-to-root aliases
                // a raw-string check would miss.
                guard u.path != "/" else {
                    throw OpenError.rejected("pinned root resolves to '/': vacuous containment refused (K13B)")
                }
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: u.path, isDirectory: &isDir), isDir.boolValue else {
                    throw OpenError.rejected("pinned root not an existing directory: \(r)")
                }
                resolved.append(u)
            }
            pinnedRoots = resolved
        }
    }

    // MARK: - open (one atomic queue turn: gate + admission + setup + commit)

    /// Two-stage admission (r5 D12):
    /// Stage 1 (pre-open): kind, scheme rejection, symlink/..-resolved containment
    ///   inside the pinned local roots. The RESOLVED path string is what reaches
    ///   avformat_open_input, so check and use cannot diverge on resolution.
    ///   Residual: a symlink swap between resolution and provider open (TOCTOU) is
    ///   not closed at source level; the pinned-fixture FD-consumption contract for
    ///   native acceptance is tracked OPEN in FIXTURE-SPEC.json.
    /// Stage 2 (post-open, pre-decode): container right after open_input; codec and
    ///   stream inventory after find_stream_info, before any decode read.
    public func open(source: SourceDescriptor, session: SessionID) async throws {
        let sid = session.epoch
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            nativeQueue.sync {
                // r6: attempt-local slot, visible to failure teardown; stays nil
                // for rejections that precede allocation (no teardown of anything).
                var attemptSlotForTeardown: UnsafeMutablePointer<GorAVInterruptSlot>?
                // r7: the fence clear in the catch paths may only run if THIS
                // attempt installed it. A rejection before install (e.g. sessionBusy)
                // must not touch another session's live interrupt route.
                var attemptFenceInstalled = false
                do {
                    // Session/generation gate INSIDE the queue turn (r5 S1).
                    guard currentSid == nil else { throw OpenError.sessionBusy }
                    guard !usedEpochs.contains(sid) else {
                        throw OpenError.rejected("session epoch already used by this decoder instance")
                    }
                    // r8 (architect ruling): the epoch is spent HERE, at the gate,
                    /// before the interrupt fence is ever exposed. A failed or
                    /// cancelled open therefore consumes the epoch: a same-epoch
                    /// re-open is REFUSED by the guard above, and a delayed
                    /// requestInterrupt for a dead attempt can never match a later
                    /// session. Not left to the caller.
                    guard source.kind == .local else { throw OpenError.rejected("decoder-only probe admits local sources only") }
                    guard !source.id.contains("://") else {
                        throw OpenError.rejected("source id carries a URL scheme; plain local paths only")
                    }
                    guard source.id.hasPrefix("/") else {
                        throw OpenError.rejected("source id is not an absolute local path")
                    }
                    guard !pinnedRoots.isEmpty else {
                        throw OpenError.rejected("no pinned local roots configured; refusing open")
                    }
                    let resolved = URL(fileURLWithPath: source.id).resolvingSymlinksInPath().standardizedFileURL
                    // K13B: root '/' can no longer be pinned (refused at pin
                    // time); the vacuous-'/' disjunct is removed as dead code.
                    guard pinnedRoots.contains(where: {
                        resolved.path == $0.path || resolved.path.hasPrefix($0.path + "/")
                    }) else {
                        throw OpenError.rejected("resolved source path outside pinned local roots")
                    }

                    // Interrupt plumbing BEFORE any blocking provider call (r5 D03,
                    // r6 ownership): the slot is OPEN-ATTEMPT-LOCAL until commit.
                    // A failed attempt tears down only its own local storage and
                    // never touches any state of another (live) session. The
                    // sessionBusy rejection above throws before this point, so the
                    // fence install below can only run when no session is active.
                    interruptBox.reset()
                    usedEpochs.insert(sid) // spent at first fence exposure (r8 ruling)
                    interruptSlot.install(session: sid) { [weak self] in self?.interruptBox.set() }
                    attemptFenceInstalled = true
                    let attemptSlot = UnsafeMutablePointer<GorAVInterruptSlot>.allocate(capacity: 1)
                    attemptSlotForTeardown = attemptSlot
                    attemptSlot.initialize(to: GorAVInterruptSlot(
                        poll: { opaque in
                            guard let opaque = opaque else { return 0 }
                            return Unmanaged<InterruptBox>.fromOpaque(opaque).takeUnretainedValue().isSet ? 1 : 0
                        },
                        opaque: Unmanaged.passUnretained(interruptBox).toOpaque()))

                    var opened: UnsafeMutablePointer<AVFormatContext>? = nil
                    // NOTE: avformat_open_input is NOT interruptible (stated).
                    var rc = resolved.path.withCString { avformat_open_input(&opened, $0, nil, nil) }
                    guard rc == 0, let fmtCtx = opened else { throw NativeError.failed(Int(rc), "avformat_open_input failed") }
                    fmtCtx.pointee.interrupt_callback = AVIOInterruptCB(
                        callback: gorav_avio_interrupt_thunk,
                        opaque: UnsafeMutableRawPointer(attemptSlot))

                    let container = String(cString: fmtCtx.pointee.iformat.pointee.name)
                    guard DemuxerPolicy.admittedContainers.contains(container) else {
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-2, "demux admission rejected: container \(container)")
                    }

                    rc = avformat_find_stream_info(fmtCtx, nil)
                    guard rc >= 0 else {
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        if rc == gorav_av_err_exit() { throw NativeError.failed(Int(rc), "open interrupted") }
                        throw NativeError.failed(Int(rc), "avformat_find_stream_info failed")
                    }

                    var videoCount = 0, audioCount = 0, otherCount = 0
                    var videoIndex: Int32 = -1
                    for i in 0..<Int32(fmtCtx.pointee.nb_streams) {
                        switch fmtCtx.pointee.streams[Int(i)]?.pointee.codecpar?.pointee.codec_type ?? AVMEDIA_TYPE_UNKNOWN {
                        case AVMEDIA_TYPE_VIDEO: videoCount += 1; if videoIndex < 0 { videoIndex = i }
                        case AVMEDIA_TYPE_AUDIO: audioCount += 1
                        default: otherCount += 1
                        }
                    }
                    let codecID = videoIndex >= 0
                        ? (fmtCtx.pointee.streams[Int(videoIndex)]?.pointee.codecpar?.pointee.codec_id ?? AV_CODEC_ID_NONE)
                        : AV_CODEC_ID_NONE
                    let codecName = String(cString: avcodec_get_name(codecID))
                    switch DemuxerPolicy().evaluate(containerName: container, videoCodecName: codecName,
                                                    videoStreamCount: videoCount, audioStreamCount: audioCount,
                                                    otherStreamCount: otherCount) {
                    case .reject(let reason):
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-2, "demux admission rejected: \(reason)")
                    case .admit: break
                    }

                    guard let codec = avcodec_find_decoder(codecID) else {
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-3, "no decoder for \(codecName)")
                    }
                    var localCtx: UnsafeMutablePointer<AVCodecContext>? = avcodec_alloc_context3(codec)
                    guard localCtx != nil else {
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-4, "avcodec_alloc_context3 failed")
                    }
                    guard let params = fmtCtx.pointee.streams[Int(videoIndex)]?.pointee.codecpar,
                          avcodec_parameters_to_context(localCtx, params) >= 0 else {
                        avcodec_free_context(&localCtx)
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-5, "parameters_to_context failed")
                    }
                    // r4 D13: software-only deterministic bound; provider threading
                    // beyond this is unverified and not claimed.
                    localCtx!.pointee.thread_count = 1
                    guard avcodec_open2(localCtx, codec, nil) >= 0 else {
                        avcodec_free_context(&localCtx)
                        var c: UnsafeMutablePointer<AVFormatContext>? = fmtCtx
                        avformat_close_input(&c)
                        throw NativeError.failed(-6, "avcodec_open2 failed")
                    }

                    // Commit (single queue turn, so visible atomically to all callers).
                    feed.reset()
                    self.fmt = fmtCtx
                    self.codecCtx = localCtx
                    self.videoStreamIndex = videoIndex
                    self.pipeline = .reading
                    self.pendingPacket = nil; self.pendingAdmitted = false
                    self.retainedFrames = [:]
                    self.interruptSlotPtr = attemptSlot // commit: attempt storage becomes session-owned
                    attemptSlotForTeardown = nil
                    self.currentSid = sid
                    self.terminated = false
                    self.nextHandle = 0
                    self.pendingOpened = .opened(videoCodec: codecName,
                                                 width: Int(localCtx!.pointee.width),
                                                 height: Int(localCtx!.pointee.height))
                    cont.resume()
                } catch let e as NativeError {
                    // r6: failure teardown is ATTEMPT-LOCAL. The gate at the top
                    // guarantees no session is active here, so clearing the fence
                    // is safe; self.interruptSlotPtr (a previous session's storage)
                    // is never touched by a failed attempt.
                    if attemptFenceInstalled { interruptSlot.clear() }
                    if let slot = attemptSlotForTeardown {
                        slot.deinitialize(count: 1); slot.deallocate()
                    }
                    switch e {
                    case .failed(let code, let summary):
                        if summary.hasPrefix("demux admission rejected") {
                            cont.resume(throwing: OpenError.rejected(summary))
                        } else {
                            cont.resume(throwing: OpenError.providerFailed(code: code))
                        }
                    }
                } catch {
                    if attemptFenceInstalled { interruptSlot.clear() }
                    if let slot = attemptSlotForTeardown {
                        slot.deinitialize(count: 1); slot.deallocate()
                    }
                    cont.resume(throwing: error)
                }
            }
        }
    }

    private func teardownInterruptLocked() {
        interruptSlot.clear()
        if let slot = interruptSlotPtr {
            slot.deinitialize(count: 1)
            slot.deallocate()
            interruptSlotPtr = nil
        }
    }

    // MARK: - nextEvent

    /// nil ONLY after a terminal event ended this session's stream, or for a
    /// session that is not the current one (checked INSIDE the queue turn, r5 S2).
    public func nextEvent(session: SessionID) async -> DecodeEvent? {
        await withCheckedContinuation { cont in
            nativeQueue.sync { cont.resume(returning: pipelineStep(session: session.epoch)) }
        }
    }

    private func pipelineStep(session sid: UInt64) -> DecodeEvent? {
        // Session/generation re-verification inside the owner turn (r5 S2): a stale
        // session can never observe pendingOpened/frames of a later session.
        guard sid == currentSid, !terminated else { return nil }
        if let opened = pendingOpened { pendingOpened = nil; return opened }
        guard let fmt = fmt, let ctx = codecCtx else { return nil }
        if pipeline == .drained { return nil }

        var scratchOpt: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
        guard scratchOpt != nil else { return markTerminal(.failed(code: -10, summary: "av_frame_alloc failed")) }
        defer { av_frame_free(&scratchOpt) }
        let scratch = scratchOpt!

        var iterations = 0
        while iterations < 128 {
            iterations += 1

            let recvRC = avcodec_receive_frame(ctx, scratch)
            if recvRC == 0 {
                guard let kept = av_frame_clone(scratch) else {
                    return markTerminal(.failed(code: -7, summary: "av_frame_clone allocation failed"))
                }
                nextHandle += 1
                let handle = nextHandle
                // r4 D13: geometry sanity bound before delivery.
                guard kept.pointee.width > 0, kept.pointee.height > 0,
                      kept.pointee.width <= 16384, kept.pointee.height <= 16384 else {
                    var bad: UnsafeMutablePointer<AVFrame>? = kept
                    av_frame_free(&bad)
                    return markTerminal(.failed(code: -12, summary: "decoded frame geometry out of bounds"))
                }
                // r6: layout from the bounded fixture allowlist only (alpha,
                // palette and high-bit-depth formats are NOT modeled and are
                // refused); every plane needs a refcounted AVBufferRef whose size
                // covers the readable extent; otherwise honest terminal refusal.
                let linesizes = (0..<8).map { Int(kept.pointee.linesize[$0]) }
                let bufs = [kept.pointee.buf.0, kept.pointee.buf.1, kept.pointee.buf.2, kept.pointee.buf.3,
                            kept.pointee.buf.4, kept.pointee.buf.5, kept.pointee.buf.6, kept.pointee.buf.7]
                let datas = [kept.pointee.data.0, kept.pointee.data.1, kept.pointee.data.2, kept.pointee.data.3,
                             kept.pointee.data.4, kept.pointee.data.5, kept.pointee.data.6, kept.pointee.data.7]
                // r7: every REQUIRED plane needs a non-nil data pointer AND an
                // OWNING buffer whose [data, data+size) range fully contains the
                /// plane's readable span - shared-buffer planar layouts included;
                /// a nil data pointer is a rejection, never a skip.
                func owned(_ i: Int, _ extent: Int) -> Bool {
                    // r8: exact, checked conversions only. A negative or
                    /// non-convertible buffer size, or ANY address arithmetic
                    /// overflow (buffer end or plane end), is an explicit
                    /// rejection - never wrap-tolerant acceptance.
                    guard let d = datas[i], extent >= 0 else { return false }
                    let base = UInt(bitPattern: d)
                    let (dataEnd, o1) = base.addingReportingOverflow(UInt(extent))
                    guard !o1 else { return false }
                    return bufs.contains { b in
                        guard let b = b, let bd = b.pointee.data,
                              let bsize = UInt(exactly: b.pointee.size) else { return false }
                        let lo = UInt(bitPattern: bd)
                        let (bufEnd, o2) = lo.addingReportingOverflow(bsize)
                        guard !o2 else { return false }
                        return base >= lo && dataEnd <= bufEnd
                    }
                }
                guard let layouts = Self.planeLayouts(format: kept.pointee.format,
                                                      width: Int(kept.pointee.width),
                                                      height: Int(kept.pointee.height),
                                                      linesizes: linesizes),
                      layouts.indices.allSatisfy({ owned($0, layouts[$0].readableExtent) }) else {
                    var f: UnsafeMutablePointer<AVFrame>? = kept
                    av_frame_free(&f)
                    return markTerminal(.failed(code: -15, summary: "unsupported or unbounded pixel layout"))
                }
                retainedFrames[handle] = RetainedFrame(frame: kept, planes: layouts)
                leases.allocated(handle, session: sid)
                // LeaseTable acquire result is CHECKED (r5 D14): a collision is an
                // internal invariant failure, surfaced as terminal, never ignored.
                if !leaseTable.acquire(handle: handle, bytes: layouts.reduce(0) { $0 + $1.readableExtent }, owner: .decoder) {
                    var f: UnsafeMutablePointer<AVFrame>? = kept
                    av_frame_free(&f)
                    retainedFrames.removeValue(forKey: handle)
                    leases.released(handle, session: sid)
                    return markTerminal(.failed(code: -13, summary: "lease table acquire collision"))
                }
                let fmtName = av_get_pix_fmt_name(kept.pointee.format).map { String(cString: $0) } ?? "unknown"
                let nf = NativeFrame(session: sid, handle: handle,
                                     pts: kept.pointee.pts == AV_NOPTS_VALUE ? nil : kept.pointee.pts,
                                     duration: kept.pointee.duration,
                                     width: Int(kept.pointee.width), height: Int(kept.pointee.height),
                                     pixelFormatName: fmtName,
                                     isKeyFrame: kept.pointee.key_frame != 0)
                return .frameDecoded(nf)
            }
            if recvRC == gorav_av_err_eof() {
                pipeline = .drained
                feed.consumeEOF()
                return markTerminal(.endOfStream)
            }
            if recvRC != gorav_av_err_eagain() {
                return markTerminal(.failed(code: Int(recvRC), summary: "avcodec_receive_frame failed"))
            }
            if pipeline == .flushing {
                return markTerminal(.failed(code: -8, summary: "flush drain returned EAGAIN"))
            }

            if pendingPacket == nil {
                var newPacket: UnsafeMutablePointer<AVPacket>? = av_packet_alloc()
                guard newPacket != nil else {
                    return markTerminal(.failed(code: -11, summary: "av_packet_alloc failed"))
                }
                let rc = av_read_frame(fmt, newPacket)
                if rc == gorav_av_err_exit() {
                    av_packet_free(&newPacket)
                    return markTerminal(.interrupted(session: sid))
                }
                if rc == gorav_av_err_eof() {
                    av_packet_free(&newPacket)
                    let flushRC = avcodec_send_packet(ctx, nil)
                    pipeline = .flushing
                    _ = feed.feedEOF()
                    if flushRC < 0 && flushRC != gorav_av_err_eof() {
                        return markTerminal(.failed(code: Int(flushRC), summary: "flush send failed"))
                    }
                    continue
                }
                if rc < 0 {
                    av_packet_free(&newPacket)
                    return markTerminal(.failed(code: Int(rc), summary: "av_read_frame failed"))
                }
                guard newPacket!.pointee.stream_index == videoStreamIndex else {
                    av_packet_free(&newPacket)
                    continue
                }
                pendingPacket = newPacket
                pendingPacketBytes = Int(newPacket!.pointee.size)
                pendingAdmitted = feed.feed(bytes: pendingPacketBytes)
                if !pendingAdmitted {
                    // r5 D08: a packet that can NEVER fit the budget is a terminal
                    // admission failure, not an endless saturated hold.
                    if pendingPacketBytes > feed.budgetBytes {
                        return markTerminal(.failed(code: -14, summary: "packet exceeds feed budget"))
                    }
                    return .feedSaturated(pendingPackets: feed.pendingPackets)
                }
            } else if !pendingAdmitted {
                // Held, not yet admitted: retry admission; no new read meanwhile.
                pendingAdmitted = feed.feed(bytes: pendingPacketBytes)
                if !pendingAdmitted {
                    return .feedSaturated(pendingPackets: feed.pendingPackets)
                }
            }

            let sendRC = avcodec_send_packet(ctx, pendingPacket)
            if sendRC == 0 {
                feed.consume(bytes: pendingPacketBytes)
                var sent: UnsafeMutablePointer<AVPacket>? = pendingPacket
                pendingPacket = nil; pendingPacketBytes = 0; pendingAdmitted = false
                av_packet_free(&sent)
                continue
            }
            if sendRC == gorav_av_err_eagain() { continue } // packet stays pending
            return markTerminal(.failed(code: Int(sendRC), summary: "avcodec_send_packet failed"))
        }
        return markTerminal(.failed(code: -9, summary: "pipeline stall guard (128 iterations)"))
    }

    /// Checksum access for the first native acceptance (r6 D06): FNV-1a over
    /// VISIBLE pixel bytes only - row by row, stride-advanced, trailing row
    /// padding never read. Total bytes read are bounded by the sum of plane
    /// readableExtents, itself bounded by the retain-time geometry cap
    /// (16384x16384) and AVBufferRef coverage checks. Session + handle verified
    /// in the queue turn.
    public func frameDigest(handle: UInt64, session: SessionID) async -> String? {
        await withCheckedContinuation { cont in
            nativeQueue.sync {
                guard session.epoch == currentSid, let rec = retainedFrames[handle] else {
                    cont.resume(returning: nil); return
                }
                var hash: UInt64 = 14695981039346656037
                for (p, layout) in rec.planes.enumerated() {
                    guard let base = rec.frame.pointee.data[p] else { continue }
                    var rowPtr = UnsafeRawPointer(base)
                    for _ in 0..<layout.rows {
                        let row = UnsafeRawBufferPointer(start: rowPtr, count: layout.rowBytes)
                        for b in row { hash = (hash ^ UInt64(b)) &* 1099511628211 }
                        rowPtr = rowPtr.advanced(by: layout.stride)
                    }
                }
                cont.resume(returning: String(format: "%016llx", hash))
            }
        }
    }

    private func markTerminal(_ event: DecodeEvent) -> DecodeEvent {
        terminated = true // queue-side only; called exclusively inside a queue turn
        return event
    }

    // MARK: - releaseFrame / interrupt / close

    /// Releases exactly the retained buffer for (session, handle). Session is
    /// verified INSIDE the queue turn (r5 S4): a foreign session id touches no
    /// state at all (r6 R5-F: no ledger mutation either - silent no-op).
    public func releaseFrame(handle: UInt64, session: SessionID) async {
        let sid = session.epoch
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            nativeQueue.sync {
                // r5 S4 / r6 R5-F: foreign/stale session touches NO state - not
                // the native frame, not the lease table, not the ledger - and
                // records NO ledger violation either: a foreign id carries no
                // valid composite key, so pretending to account it would be a
                // false claim. Deliberate silent no-op; close's report is the
                // leak channel. All updates sit inside the same owner turn as the
                // session check, so a stale handle number can never free a new one.
                guard sid == currentSid else { cont.resume(); return }
                if let rec = retainedFrames.removeValue(forKey: handle) {
                    var f: UnsafeMutablePointer<AVFrame>? = rec.frame
                    av_frame_free(&f)
                }
                _ = leaseTable.release(handle: handle)
                leases.released(handle, session: sid)
                cont.resume()
            }
        }
    }

    public func requestInterrupt(session: SessionID) {
        _ = interruptSlot.request(session: session.epoch) // stale sessions fenced no-op
    }

    /// Protocol-intact definitive close (r6 R5-C): signature unchanged from
    /// LocalVideoDecoder; the report route is the separate closeAndReport API.
    public func close(session: SessionID) async {
        _ = await closeAndReport(session: session)
    }

    /// Reporting close. The session match is decided INSIDE the queue turn
    /// (r5 S3): a foreign or already-closed session is a no-op that touches no
    /// native state and emits no report. Leaks and dropped packets reach the
    /// caller here and via lastCloseReport (r5 D14): pending packet counted once
    /// (only when not yet admitted to the feed), feed queue counted once, lease
    /// table and frame-lease ledger entries settled AND cleared (r6 R5-E).
    @discardableResult
    public func closeAndReport(session: SessionID) async -> CloseReport? {
        let sid = session.epoch
        return await withCheckedContinuation { cont in
            nativeQueue.sync {
                guard sid == currentSid else { cont.resume(returning: nil); return }
                let report = nativeTeardownLocked(session: sid)
                closeReport = report
                cont.resume(returning: report)
            }
        }
    }

    /// Queue-turn teardown shared by closeAndReport() and deinit. Frees every
    /// native resource exactly once and settles + clears ALL accounting (feed,
    /// lease table, frame-lease ledger) so a future session starts clean (r6 R5-E).
    private func nativeTeardownLocked(session sid: UInt64) -> CloseReport {
        // r6 ordering: stop NEW interrupt requests, detach the provider callback,
        // close provider contexts (callback storage still ALIVE - the provider may
        // legally consult it during close), then free the slot storage last.
        interruptSlot.clear()
        if fmt != nil { fmt!.pointee.interrupt_callback = AVIOInterruptCB(callback: nil, opaque: nil) }
        if codecCtx != nil { avcodec_free_context(&codecCtx) }
        if fmt != nil { avformat_close_input(&fmt) }
        if let slot = interruptSlotPtr {
            slot.deinitialize(count: 1); slot.deallocate()
            interruptSlotPtr = nil
        }
        var dropped = 0
        if pendingPacket != nil {
            var p: UnsafeMutablePointer<AVPacket>? = pendingPacket
            pendingPacket = nil; pendingPacketBytes = 0
            if !pendingAdmitted { dropped = 1 } // admitted packets are in the feed count
            pendingAdmitted = false
            av_packet_free(&p)
        }
        dropped += feed.close()
        let outstanding = retainedFrames.keys.sorted()
        for (h, rec) in retainedFrames {
            var f: UnsafeMutablePointer<AVFrame>? = rec.frame
            av_frame_free(&f)
            _ = leaseTable.release(handle: h) // table cleared with the buffers
        }
        retainedFrames = [:]
        let tableLeaks = leaseTable.leakedHandles() // residual entries not backed by frames
        leaseTable.removeAll() // settled AND cleared: no stale-handle collision later
        let ledgerLeaks = leases.close(session: sid)
        pipeline = .drained
        terminated = true
        currentSid = nil
        return CloseReport(leakedHandles: outstanding, droppedPendingPackets: dropped,
                           leaseTableLeaks: tableLeaks, ledgerLeaks: ledgerLeaks)
    }

    /// r4 D11 fallback for an abandoned decoder. Deadlock-safe: a running queue
    /// block holds a strong reference, so deinit runs only while the queue is idle.
    deinit {
        nativeQueue.sync {
            if let sid = currentSid {
                _ = nativeTeardownLocked(session: sid)
            } else if fmt != nil || codecCtx != nil {
                // committed partially outside a session cannot happen (single queue
                // turn), but free defensively without ledger accounting.
                _ = nativeTeardownLocked(session: 0)
            } else {
                teardownInterruptLocked()
            }
        }
    }
}
