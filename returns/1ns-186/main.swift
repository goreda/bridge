import Foundation
import GorAVPlaybackCore

// 1ns-186 standalone harness for LabPTSDuration (card 1ns-186, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabPTSDuration.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabRational/LabPTS; no caller
// in Sources either (additive consumer seam) - the card's statement holds.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func throwsInvalid(_ label: String, _ needle: String, _ body: () throws -> Void) {
    do { try body(); check(label, false) }
    catch let e as LabPTSError { check(label, e.description.contains(needle)) }
    catch { check(label, false) }
}

// LabRational: construction, reduction, sign (:19-29)
check("R1-reduce", try! LabRational(2, 4) == LabRational(1, 2))
check("R2-negative-denominator", try! LabRational(1, -2).description == "-1/2")
throwsInvalid("R3-zero-denominator", "1/0") { _ = try LabRational(1, 0) }
// parse (:31-54)
check("R4-parse-fraction", try! LabRational.parse(" 30000/1001 ").description == "30000/1001")
check("R5-parse-int", try! LabRational.parse("42") == LabRational(42))
check("R6-parse-decimal-exact", try! LabRational.parse("1.25") == LabRational(5, 4))
check("R7-parse-negative-decimal", try! LabRational.parse("-0.5") == LabRational(-1, 2))
throwsInvalid("R8-parse-junk", "invalid rational") { _ = try LabRational.parse("pts?") }
// arithmetic and ordering (:60-69)
check("R9-add-reduces", try! (LabRational(1, 4) + LabRational(1, 4)) == LabRational(1, 2))
check("R10-sub", try! (LabRational(1, 2) - LabRational(3, 4)) == LabRational(-1, 4))
check("R11-compare", (try! LabRational(1, 3)) < (try! LabRational(1, 2)))
check("R12-seconds", try! LabRational(1, 4).seconds == 0.25)
// LabPTS.rational sentinels and numbers (:86-99)
check("P1-nil-nil", try! LabPTS.rational(nil) == nil)
check("P2-nsnull-nil", try! LabPTS.rational(NSNull()) == nil)
check("P3-na-nil", try! LabPTS.rational("N/A") == nil)
check("P4-nopts-nil", try! LabPTS.rational("AV_NOPTS_VALUE") == nil)
check("P5-string-parses", try! LabPTS.rational("30000/1001")! == LabRational(30000, 1001))
check("P6-nsnumber-int", try! LabPTS.rational(NSNumber(value: 7))! == LabRational(7))
check("P7-nsnumber-double", try! LabPTS.rational(NSNumber(value: 1.5))! == LabRational(3, 2))
// tick (:101-104): value * time base, nil stays nil
check("P8-tick", try! LabPTS.tick("2", LabRational(1, 1000))! == LabRational(1, 500))
check("P9-tick-nil", try! LabPTS.tick(nil, LabRational(1, 1000)) == nil)
// pyFloat (:107-110)
check("P10-pyfloat-integral", LabPTS.pyFloat(2.0) == "2.0")
check("P11-pyfloat-fraction", LabPTS.pyFloat(0.1) == "0.1")

// BMFF helpers (:113-203)
func be32(_ v: Int) -> [UInt8] { [UInt8((v >> 24) & 255), UInt8((v >> 16) & 255), UInt8((v >> 8) & 255), UInt8(v & 255)] }
func be64(_ v: Int) -> [UInt8] { be32(v >> 32) + be32(v & 0xffffffff) }
func atom(_ kind: String, _ payload: [UInt8]) -> [UInt8] { be32(8 + payload.count) + Array(kind.utf8) + payload }

let mvhd0 = atom("mvhd", [0, 0, 0, 0] + be32(0) + be32(0) + be32(1000) + be32(5000))
let tkhd0 = atom("tkhd", [0, 0, 0, 0] + be32(0) + be32(0) + be32(1) + be32(0))
let mdhd0 = atom("mdhd", [0, 0, 0, 0] + be32(0) + be32(0) + be32(48000) + be32(96000))
let elst0 = atom("elst", [0, 0, 0, 0] + be32(2)
    + be32(5000) + be32(1024) + be32(1 << 16)          // entry 0: dur 5000, mediaTime 1024, rate 1.0
    + be32(2000) + be32(-1 & 0xffffffff) + be32(1 << 16)) // entry 1: dur 2000, empty edit, rate 1.0
let trak = atom("trak", tkhd0 + atom("mdia", mdhd0) + atom("edts", elst0))
let moov = atom("moov", mvhd0 + trak)

let b = try! LabPTS.bmff(data: Data(moov))
check("B1-movie-header", b.movieHeader?.timescale == 1000 && b.movieHeader?.durationTicks == 5000
      && b.movieHeader?.duration == LabRational(5))
check("B2-track-id-and-mdhd", b.tracks.count == 1 && b.tracks[0].trackId == 1
      && b.tracks[0].mediaHeader?.timescale == 48000 && b.tracks[0].mediaHeader?.duration == LabRational(2))
let e0 = b.tracks[0].edits[0], e1 = b.tracks[0].edits[1]
check("B3-edit-duration", e0.durationMovieTicks == 5000 && e0.duration == LabRational(5) && e0.movieSegmentStart == LabRational(0))
check("B4-edit-mediatime", e0.mediaTime == LabRational(1024, 48000) && e0.emptyEdit == false && e0.mediaRate == "1")
check("B5-unit-rate-offset", e0.unitRateOffset == LabRational(-8, 375)) // timeline 0 - 1024/48000
check("B6-empty-edit", e1.mediaTime == nil && e1.emptyEdit == true && e1.unitRateOffset == nil
      && e1.movieSegmentStart == LabRational(5))
throwsInvalid("B7-truncated-header", "truncated atom header") { _ = try LabPTS.boxes(Data([0, 0, 0])) }
throwsInvalid("B8-missing-moov", "missing moov") { _ = try LabPTS.bmff(data: Data(atom("free", []))) }
throwsInvalid("B9-bad-version", "unsupported time header version") {
    _ = try LabPTS.bmff(data: Data(atom("moov", atom("mvhd", [2, 0, 0, 0] + be32(0) + be32(0) + be32(1000) + be32(1))))) }
throwsInvalid("B10-zero-timescale", "zero timescale") {
    _ = try LabPTS.bmff(data: Data(atom("moov", atom("mvhd", [0, 0, 0, 0] + be32(0) + be32(0) + be32(0) + be32(1))))) }
// v1 headers and size-0 / extended-size boxes (:155-169)
let mvhd1 = atom("mvhd", [1, 0, 0, 0] + be64(0) + be64(0) + be32(90000) + be64(5_000_000_000))
let b1 = try! LabPTS.bmff(data: Data(atom("moov", mvhd1)))
check("B11-v1-header", b1.movieHeader?.timescale == 90000 && b1.movieHeader?.durationTicks == 5_000_000_000)
let zeroToEnd = Data(be32(0) + Array("free".utf8) + [1, 2, 3])
check("B12-size-zero-to-end", try! LabPTS.boxes(zeroToEnd).first?.payload.count == 3)
let ext = Data(be32(1) + Array("wide".utf8) + be64(20) + be32(0) + be32(0) + be32(0))
check("B13-extended-size", try! LabPTS.boxes(ext).first?.kind == "wide")

// summarize (:262-402)
let probe: [String: Any] = ["streams": [
    ["index": 0, "codec_name": "h264", "codec_type": "video", "time_base": "1/1000", "start_pts": "100", "duration_ts": "4000"],
    ["index": 1, "codec_name": "aac", "codec_type": "audio", "time_base": "1/48000", "start_pts": "0", "duration_ts": "192000", "sample_rate": "48000"]],
    "packets": [["stream_index": 0, "pts": "100", "dts": "100"], ["stream_index": 0, "pts": "140", "dts": "140"]],
    "format": ["format_name": "mov", "start_time": "0.1", "duration": "4.0"]]
let frameprobe: [String: Any] = ["frames": [
    ["stream_index": 0, "pts": "100", "duration": "40"],
    ["stream_index": 0, "pts": "140", "duration": "40"],
    ["stream_index": 1, "pts": "0", "nb_samples": "1024"]]]
let s = try! LabPTS.summarize(probe: probe, frameprobe: frameprobe)
check("S1-origin-and-duration", s.streams[0].origin == LabRational(1, 10) && s.streams[0].streamDuration == LabRational(4))
check("S2-first-pts", s.streams[0].firstPacketPts == LabRational(1, 10) && s.streams[0].firstPacketDts == LabRational(1, 10))
check("S3-decoded-end", s.streams[0].decodedEnd == LabRational(180, 1000) && s.streams[0].decodedSpan == LabRational(80, 1000))
check("S4-audio-frame-end-from-samples", s.streams[1].decodedEnd == LabRational(1024, 48000))
check("S5-align", s.alignOrigin == LabRational(-1, 10) && s.alignFirstPts == LabRational(-1, 10))
check("S6-format-fields", (s.formatName as? String) == "mov" && s.streams[0].packetCount == 2 && s.streams[0].missingPacketPts == 0)
throwsInvalid("S7-no-streams", "streams list required") { _ = try LabPTS.summarize(probe: [:], frameprobe: [:]) }
throwsInvalid("S8-no-index", "stream index required") {
    _ = try LabPTS.summarize(probe: ["streams": [["time_base": "1/1000"]]], frameprobe: [:]) }
throwsInvalid("S9-bad-timebase", "positive time_base") {
    _ = try LabPTS.summarize(probe: ["streams": [["index": 0, "time_base": "0/1"]]], frameprobe: [:]) }
let missing = try! LabPTS.summarize(probe: ["streams": [["index": 0, "codec_type": "video", "time_base": "1/1000"]]],
                                    frameprobe: ["frames": [["stream_index": 0, "pts": "5"]]])
check("S10-missing-end-counted", missing.streams[0].missingFrameEnd == 1 && missing.streams[0].decodedEnd == nil)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
