// L4 (block 168 m2): VideoToolbox decode with measured software fallback -
// Linux-host decision/receipt checks. Off-Darwin the C shim returns -2 and
// decode proceeds in software; these tests pin THAT contract plus the
// admission matrix (168: h264/hevc attempt VT, mpeg4/av1 stay software).
// Native VT execution is the owner-kit leg (m2 kit 11-06) and is NEVER
// claimed from this host.
import Foundation
import CFFmpeg
import GorAVCore
import GorAVPlaybackCore
import GorAVFFmpegAdapter
import GorAVE1CopyAudit

@main struct L4HWDecodeTests {
    static func main() async throws {
        var failures = 0
        func check(_ cond: Bool, _ name: String) {
            print("\(cond ? "PASS" : "FAIL") \(name)")
            if !cond { failures += 1 }
        }

        // E1-AR disable-HW run-report witness: Assembly also runs this
        // binary with GORAV_L3_DISABLE_HW=1. The open then constructs no
        // producer and requests no attach (the wantsVT gate stays outside
        // prepareBeforeOpen); the run report shows attempted=false and an
        // untouched attachResult.
        if ProcessInfo.processInfo.environment["GORAV_L3_DISABLE_HW"] == "1" {
            // The pinned-root guard refuses a relative path, so the default "." could never
            // pass it; resolve first, and report a missing input instead of letting the throw
            // escape to the top level as a trap.
            let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").standardizedFileURL.path
            let path = root + "/fixtures/m1/synthetic-h264-aac.mp4"
            guard FileManager.default.fileExists(atPath: path) else {
                print("L4-HWDECODE NOT_RUN: missing fixture \(path)")
                exit(78)
            }
            let sid = SessionID(uncheckedEpoch: 910)
            let v = FFmpegSoftwareDecoder()
            do { try v.pinLocalRoots([root]) } catch {
                print("L4-HWDECODE NOT_RUN: pinned root \(root) rejected: \(error)")
                exit(78)
            }
            do { try await v.open(source: SourceDescriptor(id: path, kind: .local, seekable: true), session: sid) } catch {
                print("L4-HWDECODE NOT_RUN: open rejected: \(error)")
                exit(78)
            }
            _ = await v.closeAndReport(session: sid)
            if let rep = v.l3RunReport(session: sid), let hwrep = rep.hardware {
                check(!hwrep.attempted, "E1-AR disable-HW run report: attempted=false (no attach requested)")
                check(hwrep.attachResult == 0, "E1-AR disable-HW run report: attachResult untouched (0)")
                check(hwrep.hardwareFrames == 0 && hwrep.fallbackReason == nil, "E1-AR disable-HW run report: no hw frames, no fallback reason")
            } else {
                check(false, "E1-AR disable-HW run report hardware receipt present post-close")
            }
            if failures > 0 { print("L4_HWDECODE_TESTS FAIL failures=\(failures)"); Foundation.exit(1) }
            print("L4_HWDECODE_TESTS disable-HW witness PASS (NOT the full suite)")
            Foundation.exit(0)
        }

        // 1. Admission matrix.
        check(AdmissionTable.shouldAttemptHardware(videoCodec: "h264", environment: [:]),
              "admit h264 -> VT attempt")
        check(AdmissionTable.shouldAttemptHardware(videoCodec: "hevc", environment: [:]),
              "admit hevc -> VT attempt")
        check(!AdmissionTable.shouldAttemptHardware(videoCodec: "mpeg4", environment: [:]),
              "mpeg4 stays software (VT has no mpeg4 hwaccel)")
        check(!AdmissionTable.shouldAttemptHardware(videoCodec: "av1", environment: [:]),
              "av1 stays software-by-policy")
        check(!AdmissionTable.shouldAttemptHardware(videoCodec: "h264", environment: ["GORAV_L3_DISABLE_HW": "1"]),
              "GORAV_L3_DISABLE_HW=1 forces software")

        #if os(Linux)
        // 2. Off-Darwin attach receipt: attempted, attachResult -2, no hw
        // negotiation claimed.
        guard let codec = avcodec_find_decoder(AV_CODEC_ID_H264),
              let ctx = avcodec_alloc_context3(codec) else {
            print("FAIL h264 decoder context alloc")
            Foundation.exit(1)
        }
        let hw = L3HardwareSession()
        let attempted = hw.attachIfAdmitted(codecContext: ctx, videoCodecName: "h264", environment: [:])
        check(!attempted, "off-Darwin attach returns false")
        check(hw.receipt.attempted, "receipt.attempted recorded")
        check(hw.receipt.attachResult == -2, "receipt.attachResult == -2 (off-Darwin)")
        check(!hw.receipt.activeEver && !hw.receipt.activeCurrent, "no hw negotiation claimed off-Darwin")
        do { var c: UnsafeMutablePointer<AVCodecContext>? = ctx; avcodec_free_context(&c) }

        // 3. Integration: admitted h264 fixture decodes fully in software
        // with the VT policy live - the admission change never breaks the
        // software path, and the run report carries the off-Darwin attempt.
        // The pinned-root guard refuses a relative path, so the default "." could never pass it;
        // resolve first, and report a missing input instead of letting the throw escape as a trap.
        let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").standardizedFileURL.path
        let path = root + "/fixtures/m1/synthetic-h264-aac.mp4"
        guard FileManager.default.fileExists(atPath: path) else {
            print("L4-HWDECODE NOT_RUN: missing fixture \(path)")
            Foundation.exit(78)
        }
        let sid = SessionID(uncheckedEpoch: 900)
        let v = FFmpegSoftwareDecoder()
        do { try v.pinLocalRoots([root]) } catch {
            print("L4-HWDECODE NOT_RUN: pinned root \(root) rejected: \(error)")
            Foundation.exit(78)
        }
        try await v.open(source: SourceDescriptor(id: path, kind: .local, seekable: true), session: sid)
        var count = 0, eos = false, decodeFailed = false
        while let ev = await v.nextEvent(session: sid) {
            switch ev {
            case .frameDecoded(let f):
                count += 1
                await v.releaseFrame(handle: f.handle, session: sid)
            case .endOfStream:
                eos = true
            case .failed(let c, let m):
                print("FAIL decode failed \(c) \(m)")
                failures += 1
                decodeFailed = true
                eos = true
            default:
                break
            }
            if decodeFailed { break }
        }
        check(count == 75 && eos && !decodeFailed, "h264 fixture decodes 75 frames to EOS with VT policy live")
        _ = await v.closeAndReport(session: sid)
        if let rep = v.l3RunReport(session: sid), let hwrep = rep.hardware {
            check(hwrep.attempted, "run report: VT attempted on admitted h264")
            check(hwrep.attachResult == -2, "run report: attachResult -2 off-Darwin")
            check(hwrep.hardwareFrames == 0 && hwrep.softwareFallbacks == 0,
                  "run report: zero hw frames, zero fallbacks (clean software decode)")
        } else {
            check(false, "run report hardware receipt present post-close")
        }
        #endif

        // E1-AR (2026-11-25 review; reviewable patch - nothing lands without
        // Assembly): typed attach-outcome propagation. attempted means a VT
        // attach was REQUESTED; attachResult: 0 attached, -1 device-create
        // failure, -2 unsupported platform. notRequested records nothing.
        do {
            let ok = L3HardwareSession()
            ok.noteIndependentAttach(.attached)
            check(ok.receipt.attempted && ok.receipt.attachResult == 0, "E1-AR attached -> attempted, 0")
            let devFail = L3HardwareSession()
            devFail.noteIndependentAttach(.deviceCreateFailed)
            check(devFail.receipt.attempted && devFail.receipt.attachResult == -1, "E1-AR deviceCreateFailed -> -1")
            let plat = L3HardwareSession()
            plat.noteIndependentAttach(.unsupportedPlatform)
            check(plat.receipt.attempted && plat.receipt.attachResult == -2, "E1-AR unsupportedPlatform -> -2")
            let none = L3HardwareSession()
            none.noteIndependentAttach(.notRequested)
            check(!none.receipt.attempted && none.receipt.attachResult == 0, "E1-AR notRequested fabricates no attachment fact")
            // Explicit disable-HW, direct path: the admission guard returns
            // before any attach request.
            let codecD = avcodec_find_decoder(AV_CODEC_ID_H264)
            if let ctxD = avcodec_alloc_context3(codecD) {
                let hwD = L3HardwareSession()
                let triedD = hwD.attachIfAdmitted(codecContext: ctxD, videoCodecName: "h264", environment: ["GORAV_L3_DISABLE_HW": "1"])
                check(!triedD && !hwD.receipt.attempted, "E1-AR disable-HW: no attach requested, attempted=false")
                do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxD; avcodec_free_context(&c) }
            } else { check(false, "E1-AR disable-HW ctx alloc") }
            // Retry-after-device-failure witness (arbitrary retry reason):
            // the INJECTED DEBUG failure branch records the typed outcome
            // once; a retry returns the STICKY reason and must not
            // overwrite the outcome.
            #if DEBUG
            let codecF = avcodec_find_decoder(AV_CODEC_ID_H264)
            if let ctxF = avcodec_alloc_context3(codecF) {
                let failing = VTHardwareFrameProducer(source: SourceSession(session: 902, revision: 0), testForceDeviceFailure: true)
                let prepF = try failing.prepareBeforeOpen(ctxF)
                check(prepF == .software("vt-forced-device-failure"), "E1-AR injected failure witness: typed reason")
                check(failing.attachOutcome == .deviceCreateFailed, "E1-AR injected failure witness: outcome recorded")
                let hwF = L3HardwareSession()
                hwF.noteIndependentAttach(failing.attachOutcome)
                check(hwF.receipt.attempted && hwF.receipt.attachResult == -1, "E1-AR failure outcome -> run-report -1")
                check(failing.requestFreshSoftwareRetry(reason: "arbitrary-decoder-reason-xyz"), "E1-AR retry request accepted")
                check(failing.attachOutcome == .deviceCreateFailed, "E1-AR retry does not overwrite the attach outcome")
                let codecF2 = avcodec_find_decoder(AV_CODEC_ID_H264)
                if let ctxF2 = avcodec_alloc_context3(codecF2) {
                    let prepRetry = try failing.prepareBeforeOpen(ctxF2)
                    check(prepRetry == .software("vt-forced-device-failure"), "E1-AR retry returns the STICKY failure reason, not the arbitrary one")
                    let hwR = L3HardwareSession()
                    hwR.noteIndependentAttach(failing.attachOutcome)
                    check(hwR.receipt.attachResult == -1, "E1-AR retry keeps the -1 outcome")
                    do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxF2; avcodec_free_context(&c) }
                } else { check(false, "E1-AR retry ctx alloc") }
                do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxF; avcodec_free_context(&c) }
            } else { check(false, "E1-AR forced-failure ctx alloc") }
            #endif
            // Retry-after-success witness: needs a REAL device attach, so
            // on a host without one it prints a typed NOT_RUN instead of
            // manufacturing success. The historical attached outcome must
            // not be conflated with current active hardware: after the
            // retry, deviceAttached is false and a FRESH context's
            // preparation returns the persisted software reason while the
            // outcome stays attached.
            #if canImport(CoreVideo)
            let codecS = avcodec_find_decoder(AV_CODEC_ID_H264)
            if let ctxS = avcodec_alloc_context3(codecS) {
                let prod = VTHardwareFrameProducer(source: SourceSession(session: 904, revision: 0))
                let prepS = try prod.prepareBeforeOpen(ctxS)
                if prepS != .hardwareAttached {
                    print("NOT_RUN E1-AR native retry-after-success: no genuine VT attach on this host")
                } else {
                    check(prod.attachOutcome == .attached, "E1-AR native: success outcome attached")
                    check(prod.requestFreshSoftwareRetry(reason: "arbitrary-after-success"), "E1-AR native: retry after success accepted")
                    check(prod.attachOutcome == .attached, "E1-AR native: retry keeps historical attached outcome")
                    check(prod.receipt.deviceAttached == false, "E1-AR native: retry clears current device attachment")
                    let codecS2 = avcodec_find_decoder(AV_CODEC_ID_H264)
                    if let ctxS2 = avcodec_alloc_context3(codecS2) {
                        let prepRetry = try prod.prepareBeforeOpen(ctxS2)
                        check(prepRetry == .software("arbitrary-after-success"), "E1-AR native: fresh-context retry returns the persisted software reason")
                        check(prod.attachOutcome == .attached, "E1-AR native: second preparation keeps historical attached outcome")
                        check(prod.receipt.deviceAttached == false, "E1-AR native: second preparation does not re-attach")
                        do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxS2; avcodec_free_context(&c) }
                    } else { check(false, "E1-AR native retry ctx alloc") }
                }
                do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxS; avcodec_free_context(&c) }
            } else { check(false, "E1-AR native success ctx alloc") }
            #endif
            // Direct-vs-run-report parity, unsupported platform (Linux only):
            // the producer path records the same -2 AND the same canonical
            // fallback token as the direct shim path (section 2).
            #if os(Linux)
            let codecP = avcodec_find_decoder(AV_CODEC_ID_H264)
            if let ctxP = avcodec_alloc_context3(codecP) {
                let producer = VTHardwareFrameProducer(source: SourceSession(session: 903, revision: 0))
                let prepP = try producer.prepareBeforeOpen(ctxP)
                check(prepP == .software("vt-unavailable-platform"), "E1-AR producer off-Darwin canonical platform token")
                check(producer.attachOutcome == .unsupportedPlatform, "E1-AR producer off-Darwin typed outcome")
                check(producer.receipt.fallbackReason == "vt-unavailable-platform", "E1-AR producer receipt carries the canonical reason")
                let hwP = L3HardwareSession()
                hwP.noteIndependentAttach(producer.attachOutcome)
                if let reason = producer.receipt.fallbackReason { hwP.noteFallbackReason(reason) }
                check(hwP.receipt.attempted && hwP.receipt.attachResult == -2, "E1-AR PARITY: producer path -2 == direct shim -2")
                check(hwP.receipt.fallbackReason == "vt-unavailable-platform", "E1-AR HUD propagation: L3 receipt carries the canonical reason")
                check(hwP.receiptLine().contains("fallback=vt-unavailable-platform"), "E1-AR HUD propagation: receiptLine token")
                do { var c: UnsafeMutablePointer<AVCodecContext>? = ctxP; avcodec_free_context(&c) }
            } else { check(false, "E1-AR platform ctx alloc") }
            #endif
        }

        // 4. W1 (arch-196z E1 / P30): zero-copy receipt schema + counters.
        // A synthetic VT-format AVFrame exercises processReceivedFrameZeroCopy
        // off-Darwin (the format constant is platform-independent); no VT
        // execution is claimed from this host.
        do {
            let hw = L3HardwareSession()
            // defaults keep old producers valid
            check(hw.receipt.vtFramesZeroCopy == 0 && hw.receipt.cpuFrameCopies == 0
                  && hw.receipt.cpuYUVtoRGB == 0 && hw.receipt.ioSurfaceBackedFrames == 0
                  && hw.receipt.fallbackReason == nil, "W1 schema defaults zero/nil")
            var vtFrame: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
            check(vtFrame != nil, "W1 synthetic frame alloc")
            vtFrame!.pointee.format = gorav_l3_pixfmt_videotoolbox()
            switch hw.processReceivedFrameZeroCopy(&vtFrame) {
            case .ok: break
            default: check(false, "W1 zero-copy VT frame passes through")
            }
            check(hw.receipt.vtFramesZeroCopy == 1, "W1 vtFramesZeroCopy counted")
            check(vtFrame != nil, "W1 zero-copy does NOT free/replace the frame")
            if vtFrame != nil { av_frame_free(&vtFrame) }
            var swFrame: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
            swFrame!.pointee.format = 0 // AV_PIX_FMT_YUV420P
            switch hw.processReceivedFrameZeroCopy(&swFrame) {
            case .ok: break
            default: check(false, "W1 software frame passes through zero-copy path")
            }
            check(hw.receipt.vtFramesZeroCopy == 1, "W1 software frame not counted as VT")
            if swFrame != nil { av_frame_free(&swFrame) }
            var nilFrame: UnsafeMutablePointer<AVFrame>? = nil
            if case .refused = hw.processReceivedFrameZeroCopy(&nilFrame) {} else {
                check(false, "W1 nil frame typed refusal")
            }
            hw.noteCPUYUVtoRGB()
            hw.noteCPUYUVtoRGB(2)
            hw.noteIOSurfaceBackedFrames()
            hw.noteFallbackReason("vt-decode-failed")
            hw.noteFallbackReason("second-reason")
            check(hw.receipt.cpuYUVtoRGB == 3 && hw.receipt.ioSurfaceBackedFrames == 1,
                  "W1 present-path counters accumulate")
            check(hw.receipt.fallbackReason == "vt-decode-failed",
                  "W1 first fallback reason sticks")
            check(hw.receiptLine() == "VTRECEIPT hwdec=no vtZeroCopy=1 cpuCopies=0 cpuYUVtoRGB=3 iosurface=1 fallback=vt-decode-failed hwFrames=0 transferErrors=0 swFallbacks=0",
                  "W1 receipt line exact field order: \(hw.receiptLine())")
        }

        // 5. W2: zero-copy arm policy + transfer-on-demand.
        do {
            // Policy matrix (AdmissionTable.shouldArmVTZeroCopy): the
            // admission / require-mode API is opt-in and UNCHANGED.
            check(!AdmissionTable.shouldArmVTZeroCopy(environment: [:]), "W2 default is unarmed")
            check(AdmissionTable.shouldArmVTZeroCopy(environment: ["GORAV_VT_ZEROCOPY": "1"]), "W2 env arms")
            check(!AdmissionTable.shouldArmVTZeroCopy(environment: ["GORAV_VT_ZEROCOPY": "0"]), "W2 explicit 0 does not arm")
            check(!AdmissionTable.shouldArmVTZeroCopy(environment: ["GORAV_VT_ZEROCOPY": "1", "GORAV_L3_DISABLE_HW": "1"]), "W2 disable-hw wins over arm")
            // armZeroCopy CHARACTERIZATION of current applied behavior -
            // empty / "0" / "1" / disable-HW only. Not policy qualification;
            // clears no M1 row. The default-ON contract is unresolved policy
            // debt (flip landed in b381cd3b, 2026-11-16; no owner decision
            // record found, which is not proof none existed).
            let hw = L3HardwareSession()
            check(!hw.zeroCopyArmed, "W2 session starts unarmed")
            hw.armZeroCopy(environment: ["GORAV_VT_ZEROCOPY": "1"])
            check(hw.zeroCopyArmed, "W2 CHAR: armZeroCopy arms under =1")
            let hwDefault = L3HardwareSession()
            hwDefault.armZeroCopy(environment: [:])
            check(hwDefault.zeroCopyArmed, "W2 CHAR: empty env arms (current default-ON, contract unresolved)")
            let hwOff = L3HardwareSession()
            hwOff.armZeroCopy(environment: ["GORAV_VT_ZEROCOPY": "0"])
            check(!hwOff.zeroCopyArmed, "W2 CHAR: =0 diagnostic opt-out unarms")
            let hwDis = L3HardwareSession()
            hwDis.armZeroCopy(environment: ["GORAV_L3_DISABLE_HW": "1"])
            check(hwDis.zeroCopyArmed, "W2 CHAR: arm test does not consult disable-HW (armed stays inert; disable-HW keeps VT frames from ever arriving)")
            // Armed session: software frames pass the zero-copy receive
            // untouched and uncounted (arming is inert for software decode).
            var swFrame: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
            swFrame!.pointee.format = 0 // AV_PIX_FMT_YUV420P
            switch hw.processReceivedFrameZeroCopy(&swFrame) {
            case .ok: break
            default: check(false, "W2 armed session passes software frame")
            }
            check(hw.receipt.vtFramesZeroCopy == 0 && hw.receipt.cpuFrameCopies == 0,
                  "W2 armed software frame: no VT count, no CPU copy")
            if swFrame != nil { av_frame_free(&swFrame) }
            // transferToSoftwareCopy off-Darwin: the REAL
            // av_hwframe_transfer_data fails on a synthetic frame (no
            // hw_frames_ctx) - typed nil, cpuFrameCopies NOT counted, the
            // shim's transfer error is visible in the receipt.
            var vtFrame: UnsafeMutablePointer<AVFrame>? = av_frame_alloc()
            vtFrame!.pointee.format = gorav_l3_pixfmt_videotoolbox()
            let transferred = hw.transferToSoftwareCopy(vtFrame!)
            check(transferred == nil, "W2 off-Darwin transfer fails typed, no fake software frame")
            check(hw.receipt.cpuFrameCopies == 0, "W2 failed transfer is not counted as a CPU copy")
            check(hw.receipt.transferErrors == 1, "W2 failed transfer is counted as a transfer error")
            if vtFrame != nil { av_frame_free(&vtFrame) }
            if transferred != nil { var t = transferred; av_frame_free(&t) }
            hw.noteCPUFrameCopies()
            check(hw.receipt.cpuFrameCopies == 1, "W2 noteCPUFrameCopies accumulates")
        }

        // 6. P30/E1 (lane/gor/e1-native-prep): the four zero-copy counters are
        // read from the portable copy audit, and the present path's real plane
        // copies reach cpuCopies. The counter logic itself is proved by the
        // portable C suite (Sources/GorAVE1CopyAudit/tests/run-portable.sh);
        // this block pins the SWIFT binding to it.
        do {
            let hw = L3HardwareSession()
            check(hw.copyAudit.cpuCopies == 0 && hw.receipt.cpuFrameCopies == 0,
                  "E1 audit and receipt agree at zero")
            hw.copyAudit.noteHWDecode(active: true)
            check(hw.copyAudit.hwdecActive, "E1 audit records the decode mode")
            // One leased 4:2:0 frame = three plane copies, counted at the copy.
            hw.notePresentPlaneCopies(3, derived: false)
            check(hw.receipt.cpuFrameCopies == 3, "E1 present plane copies reach receipt cpuCopies")
            check(hw.copyAudit.copies(at: GORAV_E1_CP_PRESENT_PLANE_LEASE) == 3,
                  "E1 plane copies are attributed to the lease point")
            check(hw.copyAudit.cpuCopies == hw.receipt.cpuFrameCopies,
                  "E1 receipt reads the audit, it does not keep its own count")
            // Derived fallback planes land in their own bucket.
            hw.notePresentPlaneCopies(3, derived: true)
            check(hw.copyAudit.copies(at: GORAV_E1_CP_PRESENT_PLANE_DERIVED) == 3,
                  "E1 derived plane copies have their own point")
            check(hw.copyAudit.cpuCopies == 6, "E1 cpuCopies rolls both present points up")
            // A copy on the present path FAILS the gate even with a clean mode.
            let dirty = hw.copyAudit.verdict(codec: .hevc10, frames: 0)
            check(!dirty.pass && dirty.line.contains("cpuCopies"),
                  "E1 verdict names cpuCopies: \(dirty.line)")
            // A clean zero-copy audit passes for every codec of the matrix.
            let clean = L3HardwareSession()
            clean.copyAudit.noteHWDecode(active: true)
            for _ in 0..<30 {
                clean.copyAudit.recordVTPassthrough()
                clean.copyAudit.recordIOSurface()
            }
            for codec in [E1CopyCodec.h264, .hevc, .hevc10] {
                let v = clean.copyAudit.verdict(codec: codec, frames: 30)
                check(v.pass, "E1 zero-copy audit passes for \(codec.rawValue): \(v.line)")
            }
            check(E1CopyCodec.resolve("fixture-hevc10-main10.mkv") == .hevc10,
                  "E1 codec resolution names hevc10 from the fixture")
            check(E1CopyCodec.resolve("fixture-h264.mkv") == .h264, "E1 codec resolution names h264")
            check(E1CopyCodec.resolve("fixture-unknown.mkv") == nil,
                  "E1 codec resolution refuses to guess")
            check(clean.copyAudit.line().hasPrefix("E1COPYAUDIT hwdec=videotoolbox vt=30"),
                  "E1 audit line is the documented shape: \(clean.copyAudit.line())")
        }

        if failures > 0 {
            print("L4_HWDECODE_TESTS FAIL failures=\(failures)")
            Foundation.exit(1)
        }
        print("L4_HWDECODE_TESTS_PASS")
    }
}
