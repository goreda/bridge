import Foundation
import GorAVPlaybackCore

// 1ns-190 standalone harness for LabVobSubDecoder (card 1ns-190, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabVobSubDecoder.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabVobSub*; no caller in
// Sources either (additive consumer seam) - the card's statement holds.
// All IDX/palette/PS/SPU bytes below are invented lab data.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsErr(_ label: String, _ want: LabVobSubError, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as LabVobSubError { check(label, e == want) }
    catch { check(label, false) }
}

// Invented reader serving one PS packet from offset 0, short reads allowed (:27-29).
func psReader(_ bytes: [UInt8]) -> LabVobSubReader {
    return { off, len in
        guard off < UInt64(bytes.count) else { return [] }
        let start = Int(off)
        return Array(bytes[start..<min(bytes.count, start + len)])
    }
}
// Invented private_stream_1 packet wrapping one SPU body for substream 0x20
// (PS walk :170-211: plen = spu.count + 4, header length 0, sid at offset 9).
func psPacket(_ spu: [UInt8]) -> [UInt8] {
    let plen = spu.count + 4
    return [0x00, 0x00, 0x01, 0xBD, UInt8(plen >> 8), UInt8(plen & 0xFF), 0x00, 0x00, 0x00, 0x20] + spu
}

let pal16 = [String](repeating: "000000", count: 16).enumerated()
    .map { $0.offset == 1 ? "102030" : $0.element }.joined(separator: ", ")
let idxGood = "size: 4x2\npalette: \(pal16)\ntimestamp: 00:00:01:000, filepos: 0000\n"
// Invented SPU: size 14, ctrl at 8, one RLE field byte 0xD5 (run 3 + run 1 of
// color 1 across a 4-wide row, :222-244), control block len 6 delay 90 STA END.
let spuHappy: [UInt8] = [0x00, 0x0E, 0x00, 0x08, 0xD5, 0x00, 0x00, 0x00, 0x00, 0x06, 0x00, 0x5A, 0x01, 0xFF]
// Declared size 14 but only 8 bytes present, ctrl at 4: truncation path (:320-321).
let spuTrunc: [UInt8] = [0x00, 0x0E, 0x00, 0x04, 0xD5, 0x00, 0x00, 0x00]
// SET_DAREA x 0..7 on a 4-wide frame: evClippedX (:281-287, :339).
let spuClip: [UInt8] = [0x00, 0x15, 0x00, 0x08, 0xD5, 0x00, 0x00, 0x00,
                        0x00, 0x0D, 0x00, 0x00, 0x01, 0x05, 0x00, 0x00, 0x07, 0x00, 0x00, 0x01, 0xFF]
// FSTA_DSP instead of STA_DSP: forced flag (:268, :378).
var spuForced = spuHappy; spuForced[12] = 0x00
// Unknown opcode 0x42: evBadCtrl (:295, :298).
let spuBad: [UInt8] = [0x00, 0x0E, 0x00, 0x08, 0xD5, 0x00, 0x00, 0x00, 0x00, 0x05, 0x00, 0x00, 0x42, 0xFF]

// IDX parsing (:115-152)
let fresh = LabVobSubDecoder(reader: psReader([]), subSize: 0)
check("V1-framesize-nil-before-load", fresh.frameSize() == nil)
check("V2-loadidx-good", LabVobSubDecoder(reader: psReader([]), subSize: 0).loadIdx(idxGood) == nil)
let dec = LabVobSubDecoder(reader: psReader(psPacket(spuHappy)), subSize: UInt64(psPacket(spuHappy).count))
_ = dec.loadIdx(idxGood)
check("V3-framesize", dec.frameSize()?.w == 4 && dec.frameSize()?.h == 2)
check("V4-entrycount", dec.entryCount == 1)
check("V5-idx-oversize", LabVobSubDecoder(reader: psReader([]), subSize: 0)
    .loadIdx("size: 5000x10\ntimestamp: 00:00:01:000, filepos: 0000\n") == .idx)
check("V6-idx-no-size", LabVobSubDecoder(reader: psReader([]), subSize: 0)
    .loadIdx("timestamp: 00:00:01:000, filepos: 0000\n") == .idx)
check("V7-idx-no-entries", LabVobSubDecoder(reader: psReader([]), subSize: 0)
    .loadIdx("size: 4x2\n") == .idx)
check("V8-idx-bad-minute", LabVobSubDecoder(reader: psReader([]), subSize: 0)
    .loadIdx("size: 4x2\ntimestamp: 00:61:01:000, filepos: 0000\n") == .idx)
// LabVobSubError paths: .arg (:312), .io (:156-161, :175)
throwsErr("V9-arg-oob", .arg) { _ = try dec.decodeEntry(7) }
throwsErr("V10-arg-negative", .arg) { _ = try dec.decodeEntry(-1) }
let decNil = LabVobSubDecoder(reader: { _, _ in nil }, subSize: 64)
_ = decNil.loadIdx(idxGood)
throwsErr("V11-io-reader-nil", .io) { _ = try decNil.decodeEntry(0) }
let decShort = LabVobSubDecoder(reader: psReader(psPacket(spuHappy)), subSize: 4)
_ = decShort.loadIdx(idxGood)
throwsErr("V12-io-clamped-short", .io) { _ = try decShort.decodeEntry(0) }
// Bitmap decode, happy path (:311-381)
let bm = try! dec.decodeEntry(0)!
check("V13-dims", bm.width == 4 && bm.height == 2 && bm.stride == 16 && bm.x == 0 && bm.y == 0)
check("V14-timing", bm.ptsMs == 1000 && bm.endMs == 2024)   // delay 90 -> 1024 ms (:263)
check("V15-flags-clean", bm.flags == 0)
check("V16-nonzero", bm.nonZeroPixels == 4)
check("V17-palette-pixel", Array(bm.pixels[0..<4]) == [0x10, 0x20, 0x30, 255])
check("V18-odd-row-transparent", Array(bm.pixels[16..<20]) == [0, 0, 0, 0])
// Truncated input (:200-202, :320-321, :345-346)
let decT = LabVobSubDecoder(reader: psReader(psPacket(spuTrunc)), subSize: UInt64(psPacket(spuTrunc).count))
_ = decT.loadIdx(idxGood)
let bmT = try! decT.decodeEntry(0)!
check("V19-truncated-flag", bmT.flags & LabVobSubDecoder.evTruncated != 0)
check("V20-truncated-empty", bmT.nonZeroPixels == 0 && bmT.endMs == 1000)
// Clipping (:336-341)
let decC = LabVobSubDecoder(reader: psReader(psPacket(spuClip)), subSize: UInt64(psPacket(spuClip).count))
_ = decC.loadIdx(idxGood)
let bmC = try! decC.decodeEntry(0)!
check("V21-clipped-x", bmC.width == 4 && bmC.flags & LabVobSubDecoder.evClippedX != 0)
// Forced and bad control flags
let decF = LabVobSubDecoder(reader: psReader(psPacket(spuForced)), subSize: UInt64(psPacket(spuForced).count))
_ = decF.loadIdx(idxGood)
check("V22-forced-flag", try! decF.decodeEntry(0)!.flags & LabVobSubDecoder.evForced != 0)
let decB = LabVobSubDecoder(reader: psReader(psPacket(spuBad)), subSize: UInt64(psPacket(spuBad).count))
_ = decB.loadIdx(idxGood)
check("V23-badctrl-flag", try! decB.decodeEntry(0)!.flags & LabVobSubDecoder.evBadCtrl != 0)
// decodeRange window (:383-393)
check("V24-range-hit", try! dec.decodeRange(500, 1500).count == 1)
check("V25-range-miss", try! dec.decodeRange(0, 500).isEmpty)
let idx2 = "size: 4x2\ntimestamp: 00:00:01:000, filepos: 0000\ntimestamp: 00:00:03:000, filepos: 0000\n"
let dec2 = LabVobSubDecoder(reader: psReader(psPacket(spuHappy)), subSize: UInt64(psPacket(spuHappy).count))
_ = dec2.loadIdx(idx2)
check("V26-range-order", try! dec2.decodeRange(0, 10000).map { $0.ptsMs } == [1000, 3000])

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
