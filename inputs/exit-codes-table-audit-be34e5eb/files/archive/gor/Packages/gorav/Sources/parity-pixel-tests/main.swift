import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// parity-pixel-tests (arch-196x item 2): proves the untagged mpv-parity rule
// END TO END at the pixel level, on the real product path:
//   FFmpegSoftwareDecoder.open -> frameDecoded -> framePlaneCopyDerived
//   (v4.4 amendment: untagged + no HDR side data -> .sdrCompatible;
//   matrix guess bt709 at w>=1280 or h>576 else bt601, named in provenance)
//   -> YUV420Converter with the provenance-named matrix -> per-channel
//   FNV-1a-64 vs the kit golden (kits/e1-corpus/*.golden.json).
// The golden's reference chain mirrors the CFFmpeg shim's sws flags and the
// converter's fixed-point formula exactly, so a match is byte-exact; a
// wrong-matrix product path (e.g. 601 applied to 1080p) CANNOT match.
// Usage: swift run parity-pixel-tests <fixture> <golden.json> [sampleFrame]
//        swift run parity-pixel-tests --expect <mode> <fixture> [sampleFrame]
// Exit 0 PASS, 1 FAIL, 2 NOT_RUN (typed decoder/admission refusal).
// --expect modes (T1, GORAV-UNTAGGED negative shapes; no golden needed):
//   hdr-consent-refusal   framePlaneCopyDerived must throw the TYPED
//                         L3DerivedCopyError.hdrSourceRequiresPreviewConsent
//                         (HDR signal on the product path, no preview consent).
//   not-renderable-preview  framePlaneCopyDerived must return presentation
//                         .notRenderablePreview (known non-HDR signal the lane
//                         cannot present as SDR, e.g. an exotic transfer).
// Any other outcome (rendered pixels, a different typed refusal, an untyped
// error) is a FAIL: the negative direction is bound exactly, never loosely.

struct Golden: Decodable {
    let sampleFrame: Int
    let width: Int
    let height: Int
    let digests: Digests
    struct Digests: Decodable { let R: String; let G: String; let B: String; let A: String }
}

func fnv(_ h: UInt64, _ b: UInt8) -> UInt64 { return (h ^ UInt64(b)) &* 1099511628211 }

let args = CommandLine.arguments
// T1: --expect <mode> selects the negative-direction gate (no golden).
var expectMode: String? = nil
var fixtureIndex = 1
var goldenIndex = 2
var sampleIndex = 3
if args.count >= 2, args[1] == "--expect" {
    guard args.count >= 4,
          ["hdr-consent-refusal", "not-renderable-preview"].contains(args[2]) else {
        print("PARITY NOT_RUN: usage parity-pixel-tests --expect <hdr-consent-refusal|not-renderable-preview> <fixture> [sampleFrame]")
        exit(2)
    }
    expectMode = args[2]
    fixtureIndex = 3
    goldenIndex = -1
    sampleIndex = 4
}
guard args.count > goldenIndex || expectMode != nil, args.count > fixtureIndex else {
    print("PARITY NOT_RUN: usage parity-pixel-tests <fixture> <golden.json> [sampleFrame] | parity-pixel-tests --expect <mode> <fixture> [sampleFrame]")
    exit(2)
}
let fixture = args[fixtureIndex]
let golden: Golden? = try? {
    guard goldenIndex > 0, args.count > goldenIndex else { return nil }
    return try JSONDecoder().decode(Golden.self, from: Data(contentsOf: URL(fileURLWithPath: args[goldenIndex])))
}()
if expectMode == nil, golden == nil {
    print("PARITY FAIL: golden unreadable \(args[goldenIndex])")
    exit(1)
}
let defaultSample = golden?.sampleFrame ?? 30
let sample = args.count > sampleIndex ? (Int(args[sampleIndex]) ?? defaultSample) : defaultSample
let shapeName = (fixture as NSString).lastPathComponent

let decoder = FFmpegSoftwareDecoder()
do { try decoder.pinLocalRoots([(fixture as NSString).deletingLastPathComponent]) }
catch { print("PARITY FAIL \(shapeName): pinLocalRoots \(error)"); exit(1) }
let session = SessionID(uncheckedEpoch: 77)
do {
    try await decoder.open(source: SourceDescriptor(id: fixture, kind: .local, seekable: true), session: session)
} catch {
    print("PARITY NOT_RUN \(shapeName): open refused typed: \(error)")
    exit(2)
}

var index = -1
var fail: String? = nil
var done = false
while !done, let event = await decoder.nextEvent(session: session) {
    switch event {
    case .frameDecoded(let frame):
        index += 1
        if index == sample {
            do {
                let d = try await decoder.framePlaneCopyDerived(handle: frame.handle, session: session)
                if let expect = expectMode {
                    // T1 negative direction: the exact typed outcome is bound.
                    switch expect {
                    case "hdr-consent-refusal":
                        fail = "expected typed hdrSourceRequiresPreviewConsent refusal, got returned presentation \(d.presentation) - HDR pixels reached the derived product"
                    case "not-renderable-preview":
                        if case .notRenderablePreview(let prov) = d.presentation {
                            print("PARITY DIAG presentation=notRenderablePreview matrixApplied=\(prov.matrixApplied) srcTags=\(prov.sourceTransfer)/\(prov.sourcePrimaries)/\(prov.sourceMatrix)")
                        } else {
                            fail = "expected .notRenderablePreview, got \(d.presentation) - exotic-transfer SDR typed presentable"
                        }
                    default:
                        fail = "unknown expect mode \(expect)"
                    }
                    done = true
                    await decoder.releaseFrame(handle: frame.handle, session: session)
                    break
                }
                guard d.format == "yuv420p", d.planes.count == 3 else {
                    fail = "derived format=\(d.format) planes=\(d.planes.count)"; break
                }
                guard let golden = golden else {
                    fail = "internal: golden mode without parsed golden"
                    done = true
                    await decoder.releaseFrame(handle: frame.handle, session: session)
                    break
                }
                guard d.width == golden.width, d.height == golden.height else {
                    fail = "geometry \(d.width)x\(d.height) != golden \(golden.width)x\(golden.height)"; break
                }
                var matrix: YUV420Converter.Matrix = .bt601
                switch d.presentation {
                case .direct8bit(let prov):
                    // 8-bit copy-through names no applied matrix ("none"):
                    // resolve via the same mpv-parity policy the shell's
                    // direct lease path applies (arch-196x item 2, lane b).
                    guard let m = UntaggedColorPolicy.resolveDirectMatrix(
                        // Provenance vocabulary: av_color_*_name() spells the
                        // UNSPECIFIED enum "unknown" and unclassifiable raws
                        // collapse to "unspecified" - both mean "no tag" here.
                        colorSpace: ["unspecified", "unknown"].contains(prov.sourceMatrix) ? nil : prov.sourceMatrix,
                        transfer: ["unspecified", "unknown"].contains(prov.sourceTransfer) ? nil : prov.sourceTransfer,
                        anyTagUnknown: false, hasHDRSideData: false,
                        width: d.width, height: d.height) else {
                        fail = "direct8bit matrix unresolved srcMatrix=\(prov.sourceMatrix)"; break
                    }
                    matrix = m
                    print("PARITY DIAG presentation=direct8bit policy=\(m) srcTags=\(prov.sourceTransfer)/\(prov.sourcePrimaries)/\(prov.sourceMatrix)")
                case .sdrCompatible(let prov):
                    matrix = prov.matrixApplied.hasPrefix("itu709") ? .bt709 : .bt601
                    print("PARITY DIAG presentation=\(prov.matrixApplied) srcTags=\(prov.sourceTransfer)/\(prov.sourcePrimaries)/\(prov.sourceMatrix)")
                case .notRenderablePreview(let prov):
                    fail = "typed notRenderablePreview matrixApplied=\(prov.matrixApplied) - parity rule did not type this SDR"
                    break
                }
                if fail == nil {
                    let rgba = d.planes[0].withUnsafeBufferPointer { yb -> [UInt8] in
                        d.planes[1].withUnsafeBufferPointer { ub in
                            d.planes[2].withUnsafeBufferPointer { vb in
                                YUV420Converter.rgbaFromYUV420p(
                                    y: yb.baseAddress!, yStride: d.width,
                                    u: ub.baseAddress!, uStride: (d.width + 1) >> 1,
                                    v: vb.baseAddress!, vStride: (d.width + 1) >> 1,
                                    width: d.width, height: d.height, matrix: matrix)
                            }
                        }
                    }
                    var dr: UInt64 = 0xcbf29ce484222325, dg = dr, db = dr, da = dr
                    var i = 0
                    while i < rgba.count {
                        dr = fnv(dr, rgba[i]); dg = fnv(dg, rgba[i + 1]); db = fnv(db, rgba[i + 2]); da = fnv(da, rgba[i + 3])
                        i += 4
                    }
                    let got = [String(format: "%016llx", dr), String(format: "%016llx", dg),
                               String(format: "%016llx", db), String(format: "%016llx", da)]
                    let want = [golden.digests.R, golden.digests.G, golden.digests.B, golden.digests.A]
                    if got != want {
                        fail = "pixel digest mismatch got=\(got) want=\(want)"
                    }
                }
            } catch let e as FFmpegSoftwareDecoder.L3DerivedCopyError {
                if expectMode == "hdr-consent-refusal", e == .hdrSourceRequiresPreviewConsent {
                    print("PARITY DIAG refusal=hdrSourceRequiresPreviewConsent (typed, product path)")
                } else if let expect = expectMode {
                    fail = "expect \(expect): got typed refusal \(e)"
                } else {
                    fail = "derived typed refusal: \(e)"
                }
            } catch {
                fail = "derived typed refusal: \(error)"
            }
            done = true
        }
        await decoder.releaseFrame(handle: frame.handle, session: session)
    case .endOfStream: done = true
    case .failed(let code, let summary):
        fail = "decoder failed \(code) \(summary)"; done = true
    default: break
    }
    if fail != nil { done = true }
}
_ = await decoder.closeAndReport(session: session)

if index < sample && fail == nil { fail = "stream ended at frame \(index + 1), sample \(sample) never reached" }
if let f = fail {
    print("PARITY FAIL \(shapeName): \(f)")
    exit(1)
}
if let expect = expectMode {
    print("PARITY PASS \(shapeName) frame=\(sample) expect=\(expect)")
} else {
    print("PARITY PASS \(shapeName) frame=\(sample) digests=golden")
}
exit(0)
