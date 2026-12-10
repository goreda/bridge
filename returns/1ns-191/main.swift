import Foundation
import GorAVPlaybackCore

// 1ns-191 standalone harness for LabMarginOracle (card 1ns-191, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabMarginOracle.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabMargin; no caller in
// Sources either (additive consumer seam) - the card's statement holds.
// All .rgbf frames below are invented lab data written to NSTemporaryDirectory.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func close(_ a: Double, _ b: Double, _ tol: Double) -> Bool { abs(a - b) <= tol }
func frameErr(_ label: String, _ needle: String, _ path: String) {
    do { _ = try LabMargin.readFrame(path); check(label, false) }
    catch let e as LabMargin.FrameError { check(label, e.message.contains(needle)) }
    catch { check(label, false) }
}

// Invented .rgbf writer (format :103-167): ASCII header + LE uint16 payload.
func rgbf(_ name: String, _ w: Int, _ h: Int, _ bd: Int,
          prim: String = "BT2020", tr: String = "PQ", rng: String = "full",
          magic: String = "RGBF1", vals: [UInt16], dropBytes: Int = 0, extraBytes: Int = 0) -> String {
    let header = "\(magic)\nwidth=\(w)\nheight=\(h)\nbitdepth=\(bd)\nprimaries=\(prim)\ntransfer=\(tr)\nrange=\(rng)\nend\n"
    var body = Data()
    for v in vals { var le = v.littleEndian; body.append(Data(bytes: &le, count: 2)) }
    if dropBytes > 0 { body = body.dropLast(dropBytes) }
    if extraBytes > 0 { body.append(Data(repeating: 0, count: extraBytes)) }
    let path = (NSTemporaryDirectory() as NSString).appendingPathComponent(name)
    try! (header.data(using: .ascii)! + body).write(to: URL(fileURLWithPath: path))
    return path
}

// Math spot checks (:56-95)
check("M1-version", LabMargin.oracleVersion == "d11-margin-oracle 1.1.0")
check("M2-pq-eotf-half", close(LabMargin.pqEotf(0.5) * 10000.0, 92.2457, 1e-3))
check("M3-pq-eotf-zero", LabMargin.pqEotf(0.0) == 0.0)
check("M4-pq-eotf-clamp", LabMargin.pqEotf(2.0) == LabMargin.pqEotf(1.0))
check("M5-pq-roundtrip", close(LabMargin.pqOetf(LabMargin.pqEotf(0.37)), 0.37, 1e-12))
check("M6-deitp-dI", close(LabMargin.deItp((0.5, 0.0, 0.0), (0.51, 0.0, 0.0)), 7.2, 1e-9))
check("M7-deitp-dCt-half", close(LabMargin.deItp((0.5, 0.0, 0.0), (0.5, 0.01, 0.0)), 3.6, 1e-9))
check("M8-deitp-dCp", close(LabMargin.deItp((0.5, 0.0, 0.0), (0.5, 0.0, 0.01)), 7.2, 1e-9))
check("M9-deitp-identical", LabMargin.deItp((0.4, -0.1, 0.2), (0.4, -0.1, 0.2)) == 0.0)
let (l, m, s) = LabMargin.lmsFromLinear(0.1, 0.2, 0.3)
check("M10-lms-L", close(l, 676.6 / 4096.0, 1e-12))
check("M11-lms-M", close(m, 797.1 / 4096.0, 1e-12))
check("M12-lms-S", close(s, 1178.1 / 4096.0, 1e-12))
// normalize edge and zero cases (:169-177)
check("M13-norm-full", close(LabMargin.normalize(512, 10, "full"), 512.0 / 1023.0, 1e-15))
check("M14-norm-narrow-black", LabMargin.normalize(64, 10, "narrow") == 0.0)
check("M15-norm-narrow-white", LabMargin.normalize(940, 10, "narrow") == 1.0)
check("M16-norm-narrow-below-black", LabMargin.normalize(0, 10, "narrow") == 0.0)
// readFrame: one valid frame and every refusal (:105-167)
let good = rgbf("lab-margin-good.rgbf", 2, 1, 10, vals: [512, 512, 512, 100, 200, 300])
let f = try! LabMargin.readFrame(good)
check("M17-readframe-ok", f.w == 2 && f.h == 1 && f.bd == 10 && f.vals == [512, 512, 512, 100, 200, 300])
frameErr("M18-bad-magic", "bad magic", rgbf("lab-margin-badmagic.rgbf", 1, 1, 10, magic: "LABF9", vals: [0, 0, 0]))
frameErr("M19-bt709-rejected", "unsupported primaries", rgbf("lab-margin-709.rgbf", 1, 1, 10, prim: "BT709", vals: [0, 0, 0]))
frameErr("M20-hlg-rejected", "unsupported transfer", rgbf("lab-margin-hlg.rgbf", 1, 1, 10, tr: "HLG", vals: [0, 0, 0]))
frameErr("M21-bad-range", "unsupported range", rgbf("lab-margin-rng.rgbf", 1, 1, 10, rng: "wide", vals: [0, 0, 0]))
frameErr("M22-truncated-payload", "payload truncated", rgbf("lab-margin-trunc.rgbf", 2, 1, 10, vals: [0, 0, 0, 0, 0, 0], dropBytes: 2))
frameErr("M23-trailing-bytes", "trailing bytes", rgbf("lab-margin-trail.rgbf", 1, 1, 10, vals: [0, 0, 0], extraBytes: 2))
frameErr("M24-code-over-range", "exceeds 10-bit range", rgbf("lab-margin-over.rgbf", 1, 1, 10, vals: [2000, 0, 0]))
frameErr("M25-bad-bitdepth", "unsupported bitdepth", rgbf("lab-margin-bd.rgbf", 1, 1, 14, vals: [0, 0, 0]))
// compare: margin results for invented inputs (:202-263)
let black = rgbf("lab-margin-black.rgbf", 2, 1, 10, vals: [0, 0, 0, 0, 0, 0])
let white = rgbf("lab-margin-white.rgbf", 2, 1, 10, vals: [1023, 1023, 1023, 1023, 1023, 1023])
let same = LabMargin.compare(refPath: good, candPath: good)
check("M26-identical-pass", same.exit == 0 && same.verdict == "PASS")
check("M27-identical-zero-margins", same.meanDeitp == 0.0 && same.p99Deitp == 0.0 && same.maxDeitp == 0.0)
check("M28-identical-psnr-inf", same.lumaPsnrDb == nil)
check("M29-identical-meta", same.pixels == 2 && same.size == "2x1" && same.bitdepth == 10)
let bw = LabMargin.compare(refPath: black, candPath: white)
check("M30-black-white-fail", bw.exit == 1 && bw.verdict == "FAIL" && !bw.checks.mean && !bw.checks.p99 && !bw.checks.psnr)
// black ICtCp I is pqOetf(0) = c1^m2 > 0 (:66-70), so dE is 720*(1-q), not exactly 720
check("M31-black-white-extreme", bw.meanDeitp > 719.0 && bw.meanDeitp <= 720.0
    && bw.p99Deitp == bw.meanDeitp && bw.maxDeitp == bw.meanDeitp && (bw.lumaPsnrDb ?? 99.0) < 1.0)
let tall = rgbf("lab-margin-tall.rgbf", 2, 2, 10, vals: [UInt16](repeating: 0, count: 12))
let mis = LabMargin.compare(refPath: good, candPath: tall)
check("M32-size-mismatch-reject", mis.exit == 2 && mis.verdict == "REJECT" && (mis.reason ?? "").contains("mismatched sizes"))
let narrow = rgbf("lab-margin-narrow.rgbf", 2, 1, 10, rng: "narrow", vals: [512, 512, 512, 100, 200, 300])
let mm = LabMargin.compare(refPath: good, candPath: narrow)
check("M33-meta-mismatch-reject", mm.exit == 2 && (mm.reason ?? "").contains("mismatched color metadata"))
let missing = LabMargin.compare(refPath: good, candPath: "/nonexistent/lab-margin-nope.rgbf")
check("M34-unreadable-reject", missing.exit == 2 && missing.verdict == "REJECT")
// selftest: 20 vectors, exit 0 (:290-330)
let st = LabMargin.selftest()
check("M35-selftest", st.exit == 0 && st.lines.last == "selftest: 20/20 vectors pass")

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
