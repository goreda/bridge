import Foundation
import GorAVPlaybackCore

var pass = 0
var fail = 0

func check(_ ok: Bool, _ name: String) {
    if ok { pass += 1; print("PASS \(name)") } else { fail += 1; print("FAIL \(name)") }
}

func be16(_ v: Int) -> [UInt8] { [UInt8((v >> 8) & 0xff), UInt8(v & 0xff)] }
func be32(_ v: Int) -> [UInt8] {
    [UInt8((v >> 24) & 0xff), UInt8((v >> 16) & 0xff), UInt8((v >> 8) & 0xff), UInt8(v & 0xff)]
}
func be64(_ v: Int) -> [UInt8] { be32(v >> 32) + be32(v & 0xffffffff) }
func be64u(_ v: UInt64) -> [UInt8] { be32(Int(v >> 32)) + be32(Int(v & 0xffff_ffff)) }

func atom(_ kind: String, _ payload: [UInt8]) -> [UInt8] {
    be32(payload.count + 8) + Array(kind.utf8) + payload
}

func timeHeaderV0(_ kind: String, timescale: Int, duration: Int) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 100)
    p[0] = 0
    p.replaceSubrange(12..<16, with: be32(timescale))
    p.replaceSubrange(16..<20, with: be32(duration))
    return atom(kind, p)
}

func timeHeaderV1(_ kind: String, timescale: Int, duration: Int) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 112)
    p[0] = 1
    p.replaceSubrange(20..<24, with: be32(timescale))
    p.replaceSubrange(24..<32, with: be64(duration))
    return atom(kind, p)
}

func tkhdV0(trackId: Int) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 84)
    p.replaceSubrange(12..<16, with: be32(trackId))
    return atom("tkhd", p)
}

func elstV0(duration: Int, mediaTime: Int, rateI: Int, rateF: Int) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 4)
    p += be32(1) + be32(duration) + be32(mediaTime) + be16(rateI) + be16(rateF)
    return atom("elst", p)
}

func elstV1(duration: Int, mediaTimeU: UInt64, rateI: Int, rateF: Int) -> [UInt8] {
    var p = [UInt8](repeating: 0, count: 4)
    p[0] = 1
    p += be32(1) + be64(duration) + be64u(mediaTimeU) + be16(rateI) + be16(rateF)
    return atom("elst", p)
}

func moovFixture(v1: Bool, movieDuration: Int) -> Data {
    let mvhd = v1 ? timeHeaderV1("mvhd", timescale: 600, duration: movieDuration)
                  : timeHeaderV0("mvhd", timescale: 600, duration: movieDuration)
    let mdhd = v1 ? timeHeaderV1("mdhd", timescale: 30000, duration: 60000)
                  : timeHeaderV0("mdhd", timescale: 30000, duration: 60000)
    let elst = v1 ? elstV1(duration: 900, mediaTimeU: UInt64.max, rateI: 1, rateF: 0)
                  : elstV0(duration: 900, mediaTime: 100, rateI: 1, rateF: 0)
    let trak = atom("trak", tkhdV0(trackId: 1) + atom("mdia", mdhd) + atom("edts", elst))
    return Data(atom("moov", mvhd + trak))
}

func misalignedSlice(_ d: Data) -> Data {
    var raw = Data([0xaa])
    raw.append(d)
    return raw[1...]
}

func parity(_ b: Int) -> Int { b % 2 }

func marginFile(bodyOdd: Bool, vals: [UInt16]) -> Data {
    let base = "RGBF1\nwidth=2\nheight=1\nbitdepth=10\nprimaries=BT2020\ntransfer=PQ\nrange=full\n"
    let pad = "padx=0\n"
    let end = "end\n"
    var header = base
    let withPad = base + pad + end
    let withoutPad = base + end
    let wantOdd = bodyOdd
    if parity(withPad.utf8.count) == (wantOdd ? 1 : 0) { header = withPad } else { header = withoutPad }
    var d = Data(header.utf8)
    for v in vals { d.append(UInt8(v & 0xff)); d.append(UInt8((v >> 8) & 0xff)) }
    return d
}

let alignedData = moovFixture(v1: false, movieDuration: 1200)
let misData = misalignedSlice(alignedData)

check(misData.startIndex == 1, "fixture slice starts at storage offset 1")
misData.withUnsafeBytes { p in
    let addr = Int(bitPattern: p.baseAddress!)
    check(addr % 4 != 0, "fixture base is not 4-byte aligned (mod 4 = \(addr % 4))")
}

do {
    let a = try LabPTS.bmff(data: alignedData)
    let m = try LabPTS.bmff(data: misData)
    check(m.movieHeader?.timescale == 600, "misaligned mvhd timescale 600")
    check(m.movieHeader?.durationTicks == 1200, "misaligned mvhd duration 1200")
    check(m.tracks.count == 1, "misaligned trak count 1")
    check(m.tracks.first?.trackId == 1, "misaligned tkhd track id 1")
    check(m.tracks.first?.mediaHeader?.timescale == 30000, "misaligned mdhd timescale 30000")
    check(m.tracks.first?.mediaHeader?.durationTicks == 60000, "misaligned mdhd duration 60000")
    check(m.tracks.first?.edits.count == 1, "misaligned elst entry count 1")
    check(m.tracks.first?.edits.first?.durationMovieTicks == 900, "misaligned elst duration 900")
    check(m.tracks.first?.edits.first?.mediaTimeTicks == 100, "misaligned elst media time 100")
    check(m.tracks.first?.edits.first?.emptyEdit == false, "misaligned elst not an empty edit")
    check(m.tracks.first?.edits.first?.mediaRate == "1", "misaligned elst media rate 1")
    check(m.movieHeader?.duration.description == a.movieHeader?.duration.description,
          "aligned and misaligned movie duration agree (\(m.movieHeader?.duration.description ?? "nil"))")
} catch {
    check(false, "misaligned v0 fixture parsed (\(error))")
}

let v1Data = moovFixture(v1: true, movieDuration: 5_000_000_000)
let v1Mis = misalignedSlice(v1Data)
do {
    let m = try LabPTS.bmff(data: v1Mis)
    check(m.movieHeader?.timescale == 600, "misaligned v1 mvhd timescale 600")
    check(m.movieHeader?.durationTicks == 5_000_000_000, "misaligned v1 64-bit movie duration exact")
    check(m.tracks.first?.mediaHeader?.durationTicks == 60000, "misaligned v1 mdhd duration 60000")
    check(m.tracks.first?.edits.first?.durationMovieTicks == 900, "misaligned v1 elst duration 900")
    check(m.tracks.first?.edits.first?.emptyEdit == true, "misaligned v1 elst media time -1 is an empty edit")
    check(m.tracks.first?.edits.first?.mediaTime == nil, "misaligned v1 empty edit has no media time")
} catch {
    check(false, "misaligned v1 fixture parsed (\(error))")
}

let expectedVals: [UInt16] = [0, 1, 512, 1023, 300, 4]
for bodyOdd in [true, false] {
    let d = marginFile(bodyOdd: bodyOdd, vals: expectedVals)
    let path = "/tmp/misaligned-margin-\(bodyOdd ? "odd" : "even").rgbf"
    try? d.write(to: URL(fileURLWithPath: path))
    let bodyOffset = d.count - expectedVals.count * 2
    check(parity(bodyOffset) == (bodyOdd ? 1 : 0),
          "margin fixture body starts at \(bodyOffset) (parity \(parity(bodyOffset)))")
    do {
        let f = try LabMargin.readFrame(path)
        check(f.vals == expectedVals, "margin \(bodyOdd ? "odd" : "even") body reads all \(expectedVals.count) code values")
        check(f.w == 2 && f.h == 1 && f.bd == 10, "margin \(bodyOdd ? "odd" : "even") header fields")
    } catch {
        check(false, "margin \(bodyOdd ? "odd" : "even") fixture parsed (\(error))")
    }
}

do {
    var d = marginFile(bodyOdd: true, vals: expectedVals)
    d.append(0x00)
    let path = "/tmp/misaligned-margin-trailing.rgbf"
    try? d.write(to: URL(fileURLWithPath: path))
    do {
        _ = try LabMargin.readFrame(path)
        check(false, "trailing byte still refused")
    } catch {
        check(true, "trailing byte still refused")
    }
}

print("misaligned-load-tests: \(pass) PASS \(fail) FAIL")
exit(fail == 0 ? 0 : 1)
