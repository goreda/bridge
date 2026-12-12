// e1-shell-colour-tests/main.swift
// Shell-wiring colour gate over the CPU frame path: FFmpegSoftwareDecoder to ShellFrameSource to SourceFrame.pixelPayload, with no Metal and no window.
// Uses: Foundation, GorAVCore, GorAVFFmpegAdapter, GorAVMacShell, GorAVPlaybackCore
// Engine: gorav

import Foundation

// E1-SHELL-COLOUR (arch-199au A5 / GORAV-UNTAGGED T2): shell-wiring colour
// gate over the REAL CPU frame path -
//   FFmpegSoftwareDecoder -> ShellFrameSource -> SourceFrame.pixelPayload
// with no Metal, no window, no embedded session. Closes gap G2 of the
// untagged-colour verification: the wiring decisions (payload vs typed nil,
// applied matrix) were source-verified but never bound by a runnable test.
//
// Legs (see scripts/ci/e1-shell-colour.sh):
//   --expect-matrix <bt601|bt709>  untagged shape: a .frame MUST arrive with
//       pixelPayload != nil (never a fabricated nil), and the delivered RGBA
//       must byte-equal YUV420Converter output of the SAME planes under the
//       expected mpv-parity matrix, and differ under the other one. The
//       reference planes come from a second independent decoder on the same
//       fixture via the public framePlaneCopyDerived (direct8bit copy-through
//       for the 8-bit lease path, converted planes for the 10-bit derived
//       path - the same plane content the wiring consumed, index-aligned).
//   --expect-nil-payload           HDR-tagged shape (PQ/bt2020): every .frame
//       MUST arrive with pixelPayload == nil (the typed nil-payload refusal -
//       the facade's fallback route - never fabricated pixels), and the same
//       frame on the reference decoder MUST refuse framePlaneCopyDerived with
//       the typed L3DerivedCopyError.hdrSourceRequiresPreviewConsent. Both
//       the nil and the reason string are bound, not any failure.
//
// Platform: Darwin only - ShellFrameSource exists under
// canImport(AppKit) && canImport(CoreAudio), so the wiring this gate binds is
// not compilable elsewhere; off-Darwin the binary is typed UNRUN (exit 77),
// the e1-shapes convention. The VT zero-copy first try is opt-in
// (GORAV_VT_ZEROCOPY) and unset here, so frames take the CPU path; a host
// that arms VT produces vtPayload instead and this gate reports NOT_RUN
// rather than guessing.
//
// Exit: 0 PASS, 1 FAIL, 2 NOT_RUN (typed: missing fixture, open refused,
//       zero frames, VT path taken).
//
// Usage: e1-shell-colour-tests <fixture> --expect-matrix <bt601|bt709>
//        e1-shell-colour-tests <fixture> --expect-nil-payload

#if canImport(AppKit) && canImport(CoreAudio)
import GorAVCore
import GorAVFFmpegAdapter
import GorAVMacShell
import GorAVPlaybackCore

let args = CommandLine.arguments
guard args.count >= 3 else {
    print("E1-SHELL-COLOUR NOT_RUN: usage e1-shell-colour-tests <fixture> --expect-matrix <bt601|bt709> | --expect-nil-payload")
    Foundation.exit(2)
}
let fixture = args[1]
let mode = args[2]
let shapeName = (fixture as NSString).lastPathComponent
guard FileManager.default.fileExists(atPath: fixture) else {
    print("E1-SHELL-COLOUR NOT_RUN \(shapeName): missing fixture")
    Foundation.exit(2)
}
var expectMatrix: YUV420Converter.Matrix? = nil
if mode == "--expect-matrix" {
    guard args.count >= 4 else {
        print("E1-SHELL-COLOUR NOT_RUN: --expect-matrix takes bt601|bt709")
        Foundation.exit(2)
    }
    if args[3] == "bt709" { expectMatrix = .bt709 }
    else if args[3] == "bt601" { expectMatrix = .bt601 }
    else {
        print("E1-SHELL-COLOUR NOT_RUN: --expect-matrix takes bt601|bt709")
        Foundation.exit(2)
    }
} else if mode != "--expect-nil-payload" {
    print("E1-SHELL-COLOUR NOT_RUN: unknown mode \(mode)")
    Foundation.exit(2)
}

func rgba(_ planes: [[UInt8]], _ w: Int, _ h: Int, _ matrix: YUV420Converter.Matrix) -> [UInt8] {
    planes[0].withUnsafeBufferPointer { yb in
        planes[1].withUnsafeBufferPointer { ub in
            planes[2].withUnsafeBufferPointer { vb in
                YUV420Converter.rgbaFromYUV420p(
                    y: yb.baseAddress!, yStride: w,
                    u: ub.baseAddress!, uStride: (w + 1) >> 1,
                    v: vb.baseAddress!, vStride: (w + 1) >> 1,
                    width: w, height: h, matrix: matrix)
            }
        }
    }
}

let maxEvents = 900

// Reference decoder: index-aligned independent pull of the same fixture.
func referenceDerived(_ targetIndex: Int, session: SessionID) async -> (derived: FFmpegSoftwareDecoder.L3PlaneCopyDerived?, refusal: Error?, frames: Int) {
    let dec = FFmpegSoftwareDecoder()
    try? dec.pinLocalRoots([(fixture as NSString).deletingLastPathComponent])
    do { try await dec.open(source: SourceDescriptor(id: fixture, kind: .local, seekable: true), session: session) }
    catch { return (nil, nil, 0) }
    var index = -1
    while let ev = await dec.nextEvent(session: session) {
        switch ev {
        case .frameDecoded(let f):
            index += 1
            if index == targetIndex {
                var out: (FFmpegSoftwareDecoder.L3PlaneCopyDerived?, Error?, Int)
                do {
                    let d = try await dec.framePlaneCopyDerived(handle: f.handle, session: session)
                    out = (d, nil, index + 1)
                } catch {
                    out = (nil, error, index + 1)
                }
                await dec.releaseFrame(handle: f.handle, session: session)
                return out
            }
            await dec.releaseFrame(handle: f.handle, session: session)
        case .opened, .feedSaturated:
            continue
        default:
            return (nil, nil, index + 1)
        }
    }
    return (nil, nil, index + 1)
}

let decA = FFmpegSoftwareDecoder()
do { try decA.pinLocalRoots([(fixture as NSString).deletingLastPathComponent]) }
catch { print("E1-SHELL-COLOUR FAIL \(shapeName): pinLocalRoots \(error)"); Foundation.exit(1) }
let sidA = SessionID(uncheckedEpoch: 77)
do { try await decA.open(source: SourceDescriptor(id: fixture, kind: .local, seekable: true), session: sidA) }
catch { print("E1-SHELL-COLOUR NOT_RUN \(shapeName): open refused typed: \(error)"); Foundation.exit(2) }
let src = ShellFrameSource(decoder: decA, session: sidA)

var frameIndex = -1
var payloadFrame: (index: Int, pts: Double, payload: PixelPayload)? = nil
var nilPayloadFrames = 0
var vtFrames = 0
var sawFrames = 0
var events = 0
loop: while events < maxEvents {
    events += 1
    switch await src.nextEvent() {
    case .frame(let sf):
        frameIndex += 1
        sawFrames += 1
        if sf.vtPayload != nil { vtFrames += 1; continue }
        if let p = sf.pixelPayload {
            if payloadFrame == nil { payloadFrame = (frameIndex, sf.ptsSeconds, p) }
            if expectMatrix == nil {
                print("E1-SHELL-COLOUR FAIL \(shapeName): --expect-nil-payload but frame \(frameIndex) carried pixelPayload (\(p.width)x\(p.height)) - fabricated pixels on a consent-gated source")
                Foundation.exit(1)
            }
            break loop
        }
        nilPayloadFrames += 1
    case .temporarilyUnavailable:
        continue
    case .ended:
        break loop
    case .failed(let code):
        print("E1-SHELL-COLOUR FAIL \(shapeName): source failed code=\(code)")
        Foundation.exit(1)
    }
}

if let m = expectMatrix {
    guard let got = payloadFrame else {
        if sawFrames == 0 { print("E1-SHELL-COLOUR NOT_RUN \(shapeName): zero frames decoded"); Foundation.exit(2) }
        if vtFrames == sawFrames { print("E1-SHELL-COLOUR NOT_RUN \(shapeName): all frames VT (host armed zero-copy); CPU wiring leg not exercised"); Foundation.exit(2) }
        print("E1-SHELL-COLOUR FAIL \(shapeName): untagged shape delivered \(nilPayloadFrames) nil-payload frame(s), no payload - the parity guess never resolved")
        Foundation.exit(1)
    }
    let ref = await referenceDerived(got.index, session: SessionID(uncheckedEpoch: 78))
    guard let d = ref.derived else {
        print("E1-SHELL-COLOUR NOT_RUN \(shapeName): reference decoder produced no derived copy for frame \(got.index) (frames=\(ref.frames))")
        Foundation.exit(2)
    }
    guard d.format == "yuv420p", d.planes.count == 3 else {
        print("E1-SHELL-COLOUR FAIL \(shapeName): reference derived format=\(d.format) planes=\(d.planes.count)")
        Foundation.exit(1)
    }
    let other: YUV420Converter.Matrix = (m == .bt709) ? .bt601 : .bt709
    let expBytes = rgba(d.planes, d.width, d.height, m)
    let othBytes = rgba(d.planes, d.width, d.height, other)
    guard got.payload.width == d.width, got.payload.height == d.height else {
        print("E1-SHELL-COLOUR FAIL \(shapeName): payload \(got.payload.width)x\(got.payload.height) vs reference \(d.width)x\(d.height)")
        Foundation.exit(1)
    }
    var mismExp = 0
    for i in 0..<expBytes.count { if expBytes[i] != got.payload.bytes[i] { mismExp += 1 } }
    var mismOth = 0
    for i in 0..<othBytes.count { if othBytes[i] != got.payload.bytes[i] { mismOth += 1 } }
    let prov: FFmpegSoftwareDecoder.L3SignalProvenance
    let kind: String
    switch d.presentation {
    case .direct8bit(let p): prov = p; kind = "direct8bit"
    case .sdrCompatible(let p): prov = p; kind = "sdrCompatible"
    case .notRenderablePreview(let p): prov = p; kind = "notRenderablePreview"
    }
    print("E1-SHELL-COLOUR DIAG \(shapeName) frame=\(got.index) pts=\(got.pts) presentation=\(kind) matrixApplied=\(prov.matrixApplied) srcMatrix=\(prov.sourceMatrix) bytes=\(expBytes.count) mismatchExpected=\(mismExp) mismatchOther=\(mismOth)")
    if mismExp != 0 {
        print("E1-SHELL-COLOUR FAIL \(shapeName): payload does NOT match converter output under \(m == .bt709 ? "bt709" : "bt601") (\(mismExp)/\(expBytes.count) bytes differ) - wiring applied another matrix")
        Foundation.exit(1)
    }
    if mismOth == 0 {
        print("E1-SHELL-COLOUR FAIL \(shapeName): payload indistinguishable under both matrices - assertion cannot bind (content degenerate)")
        Foundation.exit(1)
    }
    print("E1-SHELL-COLOUR PASS \(shapeName) frame=\(got.index) payload present, matrix == \(m == .bt709 ? "bt709" : "bt601") (0/\(expBytes.count) diff; \(mismOth) diff under \(other == .bt709 ? "bt709" : "bt601"))")
    Foundation.exit(0)
}

// --expect-nil-payload
if sawFrames == 0 { print("E1-SHELL-COLOUR NOT_RUN \(shapeName): zero frames decoded"); Foundation.exit(2) }
if vtFrames > 0 { print("E1-SHELL-COLOUR NOT_RUN \(shapeName): host delivered VT payloads (zero-copy armed); typed nil-payload leg not exercised"); Foundation.exit(2) }
guard nilPayloadFrames == sawFrames else {
    print("E1-SHELL-COLOUR FAIL \(shapeName): \(sawFrames - nilPayloadFrames) frame(s) carried payload on a consent-gated source")
    Foundation.exit(1)
}
let ref = await referenceDerived(0, session: SessionID(uncheckedEpoch: 78))
if let refusal = ref.refusal {
    if let typed = refusal as? FFmpegSoftwareDecoder.L3DerivedCopyError,
       case .hdrSourceRequiresPreviewConsent = typed {
        print("E1-SHELL-COLOUR DIAG \(shapeName) nilPayloadFrames=\(nilPayloadFrames) refusal=hdrSourceRequiresPreviewConsent (typed, product path)")
        print("E1-SHELL-COLOUR PASS \(shapeName) frames=\(sawFrames) all nil-payload; derived refusal typed hdrSourceRequiresPreviewConsent")
        Foundation.exit(0)
    }
    print("E1-SHELL-COLOUR FAIL \(shapeName): derived refused with \(refusal), expected hdrSourceRequiresPreviewConsent")
    Foundation.exit(1)
}
print("E1-SHELL-COLOUR FAIL \(shapeName): reference derived did NOT refuse (returned presentation \(String(describing: ref.derived?.presentation))) - consent gate absent")
Foundation.exit(1)
#else
print("E1-SHELL-COLOUR UNRUN: Darwin-only legs (ShellFrameSource requires AppKit + CoreAudio)")
Foundation.exit(77)
#endif
