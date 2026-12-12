// AUTHORED NEW (2026-10-25, L3 formats/hardware-decode lane).
// VideoToolbox hardware-decode session with MEASURED software fallback.
// Every state transition is recorded in the receipt; nothing is inferred from
// the configure line. Off-Darwin builds attach nothing (shim returns -2) and
// the receipt says so.
import Foundation
import CFFmpeg
import GorAVCore
import GorAVE1CopyAudit

public final class L3HardwareSession {
    public var nativeProducer: VTHardwareFrameProducer?
    /// E1 typed attach outcome (reviewable patch, nothing lands without
    /// Assembly): the producer's typed attach fact reaches the receipt
    /// instead of a Bool that mapped every failure to -1. attempted means a
    /// VT attach was REQUESTED on this session; it stays true off-Darwin
    /// (parity with the direct shim path's -2). attachResult: 0 attached,
    /// -1 real device-create failure, -2 unsupported platform. notRequested
    /// records nothing - no fabricated attachment fact, and
    /// policy-not-admitted keeps attempted=false.
    public func noteIndependentAttach(_ outcome: VTHardwareFrameProducer.AttachOutcome) {
        switch outcome {
        case .attached:
            receipt.attempted = true
            receipt.attachResult = 0
            copyAudit.noteHWDecode(active: true)
        case .deviceCreateFailed:
            receipt.attempted = true
            receipt.attachResult = -1
            copyAudit.noteHWDecode(active: false)
        case .unsupportedPlatform:
            receipt.attempted = true
            receipt.attachResult = -2
            copyAudit.noteHWDecode(active: false)
        case .notRequested:
            break
        }
    }

    /// Session-scoped hardware receipt, readable after close for the run report.
    /// Review (sticky-flag critique): activeEver/activeCurrent are separate.
    /// "Ever" is a lifetime fact; "current" is the mode NOW; softwareFallbacks
    /// counts REAL provider reopens, each confirmed by a successful software
    /// open2 - a returned intent is never counted as a clean fallback.
    public struct Receipt: Equatable, Sendable {
        public var attempted = false        // VT attach was requested
        public var attachResult = 0         // 0 attached, -1 real device create failed, -2 unsupported platform
        public var activeEver = false       // VT format negotiated at least once
        public var activeCurrent = false    // VT is the decode mode right now
        public var hardwareFrames = 0       // frames transferred out of VT
        public var transferErrors = 0       // av_hwframe_transfer_data failures
        public var softwareFallbacks = 0    // confirmed software provider reopens
        public var fallbackArmed = false    // session now decodes software after a hw failure
        // P30 (arch-196z E1) zero-copy additions; additive, defaults keep old
        // producers valid. Field semantics are MEASURED: each is incremented
        // at the operation it names, never inferred from the configure line.
        public var vtFramesZeroCopy = 0     // VT frames passed through with NO av_hwframe_transfer_data
        public var cpuFrameCopies = 0       // av_hwframe_transfer_data executions / derived-copy plane copies
        public var cpuYUVtoRGB = 0          // CPU YUV->RGB conversions on the present path
        public var ioSurfaceBackedFrames = 0 // presented frames with CVPixelBufferGetIOSurface != nil
        public var fallbackReason: String? = nil // typed HUD token (GorAVEmbeddedSession.fallbackReason vocabulary); nil on the hardware path

        /// One-line run-report row ops enforces (field order is the
        /// contract). P30 gate on an admitted hwdec file:
        /// hwdec=videotoolbox, cpuCopies=0, cpuYUVtoRGB=0, iosurface>0. A
        /// software file carries its typed reason.
        public func receiptLine() -> String {
            "VTRECEIPT hwdec=\(activeCurrent ? "videotoolbox" : "no") vtZeroCopy=\(vtFramesZeroCopy) cpuCopies=\(cpuFrameCopies) cpuYUVtoRGB=\(cpuYUVtoRGB) iosurface=\(ioSurfaceBackedFrames) fallback=\(fallbackReason ?? "-") hwFrames=\(hardwareFrames) transferErrors=\(transferErrors) swFallbacks=\(softwareFallbacks)"
        }
    }

    /// One-line run-report row ops enforces (field order is the contract).
    public func receiptLine() -> String { receipt.receiptLine() }

    /// v4 adversarial-test hook (module-internal; set only from the decoder's
    /// DEBUG injection entry point): the next processReceivedFrame takes the
    /// REAL hardware-failure branch - the actual reopen path runs, not a stub.
    var forceNextReceiveFailure = false

    /// P30/W2: when armed, pipelineStep runs
    /// processReceivedFrameZeroCopy instead of processReceivedFrame - VT
    /// frames stay GPU-resident for the CVMetalTextureCache present path.
    /// Software frames pass through BOTH variants untouched, so arming is
    /// inert off-Darwin and on software-decoded files.
    /// Current behavior (characterized in l4-hwdecode-tests W2): the arm
    /// test is GORAV_VT_ZEROCOPY != "0" - unset or "1" arms, "0" is the
    /// diagnostic opt-out. The default-ON contract is unresolved policy
    /// debt (b381cd3b, 2026-11-16; no owner decision record found, which
    /// is not proof none existed). GORAV_L3_DISABLE_HW is a separate
    /// admission gate this test does not consult; require-mode gate policy
    /// (shouldArmVTZeroCopy) is unchanged.
    public private(set) var zeroCopyArmed = false
    public func armZeroCopy(environment: [String: String] = ProcessInfo.processInfo.environment) {
        zeroCopyArmed = environment["GORAV_VT_ZEROCOPY"] != "0"
    }

    /// P30/W2 transfer-on-demand: the zero-copy lane's typed fallback. When a
    /// retained VT frame cannot present GPU-resident (unresolved colour, HDR
    /// transfer, full range, untexturable CV format), the derived-copy path
    /// runs the REAL av_hwframe_transfer_data here - counted as a CPU frame
    /// copy - and the returned software frame feeds the existing derived
    /// machinery (consent gate, matrix naming, bounded planes). nil on
    /// allocation or transfer failure (the shim counts the transfer error).
    public func transferToSoftwareCopy(_ frame: UnsafeMutablePointer<AVFrame>) -> UnsafeMutablePointer<AVFrame>? {
        var sw: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
        guard sw != nil else { return nil }
        let rc = gorav_l3_hw_transfer(sw, frame, state)
        if rc < 0 { av_frame_free(&sw); syncReceipt(); return nil }
        // P30/E1: counted at the transfer that performed the copy, in the
        // portable audit that owns this counter (never by a bare += here).
        copyAudit.recordCopy(GORAV_E1_CP_HW_TRANSFER_DERIVED)
        syncReceipt()
        return sw
    }
    /// P30/W2: a CPU frame copy performed by a caller outside this class.
    /// Product caller: the analysis frame tap - FrameTap.swift's
    /// YUV420PixelBufferProducer.makePlanar copies three planes into a
    /// CVPixelBuffer, ShellFrameSource.offerToTap returns that count and calls
    /// this, so the copy lands in the audit as GORAV_E1_CP_EXTERNAL_NOTE.
    /// Counted like any other copy - the E1 gate does not forgive it.
    public func noteCPUFrameCopies(_ n: Int = 1) {
        copyAudit.recordCopy(GORAV_E1_CP_EXTERNAL_NOTE, n)
        syncReceipt()
    }

    private let state: UnsafeMutablePointer<GorAVL3HWState>
    public private(set) var receipt = Receipt()
    /// P30/E1 (lane/gor/e1-native-prep): the portable copy audit is the SINGLE
    /// writer of the receipt's four zero-copy counters (vtFramesZeroCopy,
    /// cpuFrameCopies, cpuYUVtoRGB, ioSurfaceBackedFrames). The counters and
    /// the gate verdict live in C (Sources/GorAVE1CopyAudit) so the same logic
    /// is proved by a Linux fake-frame test without Swift or a Mac.
    public let copyAudit = E1CopyAudit()
    /// One re-arm per session: after the detach there is no hardware left to
    /// fail, so a larger bound was an untrue claim.
    public static let maxSoftwareFallbacks = 1

    public init() {
        state = UnsafeMutablePointer<GorAVL3HWState>.allocate(capacity: 1)
        state.initialize(to: GorAVL3HWState(hw_attempted: 0, hw_active: 0, hw_frames: 0,
                                            hw_transfer_errors: 0, hw_disabled: 0))
    }
    deinit {
        state.deinitialize(count: 1)
        state.deallocate()
    }

    public enum FrameOutcome: Equatable {
        case ok
        case refused(String)
        case hardwareFailed(Int)
    }

    /// Attaches VideoToolbox if policy admits this codec. Returns true when an
    /// attempt was made AND the device context attached; the receipt records
    /// every outcome either way. Call before avcodec_open2.
    @discardableResult
    public func attachIfAdmitted(codecContext: UnsafeMutablePointer<AVCodecContext>,
                                 videoCodecName: String,
                                 environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
        guard AdmissionTable.shouldAttemptHardware(videoCodec: videoCodecName, environment: environment) else {
            receipt.attempted = false
            return false
        }
        let rc = gorav_l3_attach_videotoolbox(codecContext, state)
        receipt.attempted = true
        receipt.attachResult = Int(rc)
        copyAudit.noteHWDecode(active: rc == 0)
        if rc != 0 { noteFallbackReason(rc == -2 ? "vt-unavailable-platform" : "vt-device-attach-failed") }
        syncReceipt()
        return rc == 0
    }

    /// Processes one frame right after avcodec_receive_frame/av_frame_clone:
    /// a hardware frame is transferred to a new software frame (which replaces
    /// `frame`); software frames pass through untouched. On a transfer error
    /// the frame is freed, the error is recorded, and .hardwareFailed is
    /// returned so the caller can arm the software fallback.
    public func processReceivedFrame(_ frame: inout UnsafeMutablePointer<AVFrame>?) -> FrameOutcome {
        if forceNextReceiveFailure {
            forceNextReceiveFailure = false
            if frame != nil { av_frame_free(&frame) }
            receipt.transferErrors += 1
            noteFallbackReason("vt-forced-receive-failure")
            return .hardwareFailed(-1001)
        }
        guard let f = frame else { return .refused("L3: nil frame after clone") }
        syncReceipt()
        guard f.pointee.format == gorav_l3_pixfmt_videotoolbox() else { return .ok }
        var sw: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
        guard sw != nil else {
            av_frame_free(&frame)
            return .refused("L3: software transfer frame allocation failed")
        }
        let rc = gorav_l3_hw_transfer(sw, f, state)
        if rc < 0 {
            noteFallbackReason("vt-frame-transfer-failed")
            av_frame_free(&sw)
            av_frame_free(&frame)
            syncReceipt()
            return .hardwareFailed(Int(rc))
        }
        // P30: the transfer IS a CPU copy; counted where it runs.
        copyAudit.recordCopy(GORAV_E1_CP_HW_TRANSFER_FRAME)
        av_frame_free(&frame)
        frame = sw
        syncReceipt()
        return .ok
    }

    /// P30 zero-copy variant (arch-196z E1): a VT-format frame passes
    /// through WITHOUT av_hwframe_transfer_data; the Darwin consumer
    /// (ShellFrameSource / E1 VT leg) extracts the CVPixelBuffer (data[3])
    /// and textures it via CVMetalTextureCache. Software frames pass
    /// through untouched. Same failure-injection contract as the transfer
    /// variant. Counted in vtFramesZeroCopy; nothing is transferred, freed
    /// or re-created.
    public func processReceivedFrameZeroCopy(_ frame: inout UnsafeMutablePointer<AVFrame>?) -> FrameOutcome {
        if forceNextReceiveFailure {
            forceNextReceiveFailure = false
            if frame != nil { av_frame_free(&frame) }
            receipt.transferErrors += 1
            noteFallbackReason("vt-forced-receive-failure")
            return .hardwareFailed(-1001)
        }
        guard let f = frame else { return .refused("L3: nil frame after clone") }
        syncReceipt()
        guard f.pointee.format == gorav_l3_pixfmt_videotoolbox() else { return .ok }
        copyAudit.recordVTPassthrough()
        syncReceipt()
        return .ok
    }

    /// P30 counters owned by callers outside this class (the present path):
    /// CPU YUV->RGB conversions and IOSurface-provenance reads. Each call
    /// records an ACTUAL operation the caller performed.
    public func noteCPUYUVtoRGB(_ n: Int = 1) {
        copyAudit.recordConversion(n)
        syncReceipt()
    }
    public func noteIOSurfaceBackedFrames(_ n: Int = 1) {
        copyAudit.recordIOSurface(n)
        syncReceipt()
    }
    /// P30/E1: CPU plane copies the present path performed
    /// (ShellFrameSource.leasedYUV420 borrow.planeCopy /
    /// derivedYUV420 framePlaneCopyDerived). ONE COUNT PER PLANE actually
    /// copied, recorded at the copy site - a 4:2:0 frame costs three. Until
    /// this existed the present path copied planes while cpuCopies stayed 0,
    /// which is exactly the vacuous zero the E1 gate must never accept.
    public func notePresentPlaneCopies(_ planes: Int, derived: Bool) {
        guard planes > 0 else { return }
        copyAudit.recordCopy(derived ? GORAV_E1_CP_PRESENT_PLANE_DERIVED
                                     : GORAV_E1_CP_PRESENT_PLANE_LEASE, planes)
        syncReceipt()
    }
    /// Binds the per-file fallback HUD reason (fallbackReason vocabulary)
    /// the first time the session arms the software fallback.
    public func noteFallbackReason(_ reason: String) {
        if receipt.fallbackReason == nil { receipt.fallbackReason = reason }
        copyAudit.noteFallback(reason)
    }

    /// Detaches VT from a codec context that is about to be freed or retried
    /// software-only. Does NOT count a fallback: the count moves only when
    /// the software provider reopen actually succeeds (noteSoftwareReopen-
    /// Succeeded). The decoder owns the reopen; this owns the receipt.
    public func detachForSoftwareReopen(codecContext: UnsafeMutablePointer<AVCodecContext>? = nil) {
        gorav_l3_detach_hardware(codecContext, state)
        receipt.fallbackArmed = true
        receipt.activeCurrent = false
        copyAudit.noteHWDecode(active: false)
    }

    /// Called by the decoder after a software avcodec_open2 succeeded.
    public func noteSoftwareReopenSucceeded() {
        receipt.softwareFallbacks += 1
        receipt.fallbackArmed = true
        receipt.activeCurrent = false
        copyAudit.noteHWDecode(active: false)
    }

    private func syncReceipt() {
        let s = state.pointee
        receipt.activeEver = receipt.activeEver || s.hw_active != 0
        receipt.activeCurrent = s.hw_active != 0 && !receipt.fallbackArmed
        receipt.hardwareFrames = Int(s.hw_frames)
        receipt.transferErrors = Int(s.hw_transfer_errors)
        // P30/E1: the four zero-copy counters are READ from the audit. There is
        // no second writer, so the receipt can never claim a number the audit
        // did not record at a copy point.
        receipt.vtFramesZeroCopy = copyAudit.vtFrames
        receipt.cpuFrameCopies = copyAudit.cpuCopies
        receipt.cpuYUVtoRGB = copyAudit.conversions
        receipt.ioSurfaceBackedFrames = copyAudit.iosurfaceFrames
    }
}


// MARK: - P30/E1 copy audit (portable core; lane/gor/e1-native-prep)

/// Swift face of the portable C copy audit (Sources/GorAVE1CopyAudit).
///
/// Why a C core: the E1 gate claims "hwdec=videotoolbox and CPU frame
/// copies=0 for h264/hevc/hevc10". That claim has to be provable without a Mac
/// and without Swift, so the counters and the verdict live in C and are driven
/// by a fake-frame test on any host with a C compiler
/// (`sh Sources/GorAVE1CopyAudit/tests/run-portable.sh`). The decoder imports
/// the SAME core, so the behaviour the test proves is the behaviour that ships.
///
/// Contract: single writer, called on the decoder's L3 queue.
public final class E1CopyAudit {
    let handle: OpaquePointer

    public init() {
        guard let h = gorav_e1_audit_create() else {
            fatalError("E1CopyAudit: session allocation failed")
        }
        handle = h
    }

    deinit { gorav_e1_audit_destroy(handle) }

    /// The CURRENT decode mode, matching Receipt.activeCurrent semantics.
    public func noteHWDecode(active: Bool) { gorav_e1_audit_note_hwdec(handle, active ? 1 : 0) }

    /// First reason wins, exactly like Receipt.fallbackReason.
    public func noteFallback(_ reason: String) {
        reason.withCString { gorav_e1_audit_note_fallback(handle, $0) }
    }

    public func recordCopy(_ point: gorav_e1_copy_point, _ n: Int = 1) {
        gorav_e1_audit_record_copy(handle, point, Int32(clamping: n))
    }
    public func recordVTPassthrough(_ n: Int = 1) {
        gorav_e1_audit_record_vt_passthrough(handle, Int32(clamping: n))
    }
    public func recordIOSurface(_ n: Int = 1) {
        gorav_e1_audit_record_iosurface(handle, Int32(clamping: n))
    }
    public func recordConversion(_ n: Int = 1) {
        gorav_e1_audit_record_conversion(handle, Int32(clamping: n))
    }

    /// Freezes the session: no counter can move after the run it describes.
    public func close() { gorav_e1_audit_close(handle) }

    public var cpuCopies: Int { Int(gorav_e1_audit_cpu_copies(handle)) }
    public var vtFrames: Int { Int(gorav_e1_audit_vt_frames(handle)) }
    public var iosurfaceFrames: Int { Int(gorav_e1_audit_iosurface_frames(handle)) }
    public var conversions: Int { Int(gorav_e1_audit_conversions(handle)) }
    public var hwdecActive: Bool { gorav_e1_audit_hwdec_active(handle) != 0 }
    public func copies(at point: gorav_e1_copy_point) -> Int {
        Int(gorav_e1_audit_copies_at(handle, point))
    }

    /// `E1COPYAUDIT hwdec=... vt=... iosurface=... cpuCopies=... cpuYUVtoRGB=...
    /// copies{...} fallback=... closed=...` - deterministic field order.
    public func line() -> String {
        var buf = [CChar](repeating: 0, count: Int(GORAV_E1_LINE_CAP))
        guard gorav_e1_audit_line(handle, &buf, buf.count) >= 0 else {
            return "E1COPYAUDIT unavailable"
        }
        return String(cString: buf)
    }

    /// The E1 gate over this audit for one codec and one expected frame count.
    public func verdict(codec: E1CopyCodec, frames: Int) -> (pass: Bool, line: String) {
        var reasons: UInt32 = 0
        var buf = [CChar](repeating: 0, count: Int(GORAV_E1_LINE_CAP))
        let pass = gorav_e1_gate_evaluate(handle, codec.cValue, Int64(frames), &reasons, &buf, buf.count)
        _ = reasons // the C core owns the bitmask; the line carries the names
        return (pass == 1, String(cString: buf))
    }
}

/// The codec matrix the E1 gate covers. The codec is NAMED by the fixture or by
/// GORAV_E1_CODEC, never inferred from a decode path: hevc vs hevc10 is a
/// bit-depth fact of the file, and guessing it would make the matrix a claim.
public enum E1CopyCodec: String {
    case h264
    case hevc
    case hevc10

    public var cValue: gorav_e1_codec {
        switch self {
        case .h264: return GORAV_E1_CODEC_H264
        case .hevc: return GORAV_E1_CODEC_HEVC
        case .hevc10: return GORAV_E1_CODEC_HEVC10
        }
    }

    /// nil when the token does not name a matrix codec - the gate fails with
    /// codec=unknown instead of passing on a guess.
    public static func resolve(_ token: String?) -> E1CopyCodec? {
        guard let raw = token?.lowercased(), !raw.isEmpty else { return nil }
        if raw.contains("hevc10") || raw.contains("hevc-10") || raw.contains("h265-10")
            || raw.contains("main10") || raw.contains("10bit") || raw.contains("10-bit") {
            return .hevc10
        }
        if raw.contains("h264") || raw.contains("avc") { return .h264 }
        if raw.contains("hevc") || raw.contains("h265") || raw.contains("hvc1") || raw.contains("hev1") {
            return .hevc
        }
        return nil
    }
}
