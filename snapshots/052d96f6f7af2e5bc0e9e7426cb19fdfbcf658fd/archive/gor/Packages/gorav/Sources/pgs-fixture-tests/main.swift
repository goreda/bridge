import Foundation
import GorAVPlaybackCore

// G-050 acceptance, surface A: feed a .sup fixture to LabPGSDecoder segment by segment.
//
// The decoder keeps ONE pending event (frameDone/frameClear are single flags, and a
// later display set replaces an unconsumed earlier one). Feeding the whole file in one
// call and draining at the end therefore loses the display to the clear that follows it.
// The pattern here is the one e1-headless-tests uses: feed one segment, drain, repeat.
//
// Usage: pgs-fixture-tests <file.sup> [r3]
//   With "r3" the composited grid is compared to the pattern the generator was asked
//   for: row 0 all colour 1, row 1 the first 8 pixels colour 1, rows 2 to 63 the first
//   3 pixels colour 1. That pattern is written here by hand from the fixture's design.

let arguments = CommandLine.arguments
guard arguments.count >= 2 else {
    print("usage: pgs-fixture-tests <file.sup> [r3]")
    exit(2)
}
let path = arguments[1]
let expectGrid = arguments.count > 2 && arguments[2] == "r3"

var failures = 0
func check(_ condition: Bool, _ name: String, _ detail: String = "") {
    print((condition ? "PASS " : "FAIL ") + name + (condition || detail.isEmpty ? "" : " \(detail)"))
    if !condition { failures += 1 }
}

guard let data = FileManager.default.contents(atPath: path) else {
    print("FAIL cannot read \(path)")
    exit(1)
}
let bytes = [UInt8](data)

// Split the .sup into whole segments: 13-byte header (PG, pts, dts, type, length) then
// the payload. Feeding whole segments keeps every display set on its own feed call.
var segments: [[UInt8]] = []
var offset = 0
while offset + 13 <= bytes.count, bytes[offset] == 0x50, bytes[offset + 1] == 0x47 {
    let size = Int(bytes[offset + 11]) << 8 | Int(bytes[offset + 12])
    let end = offset + 13 + size
    guard end <= bytes.count else { break }
    segments.append(Array(bytes[offset..<end]))
    offset = end
}
check(!segments.isEmpty, "the file splits into segments", "\(segments.count) segments, \(offset) of \(bytes.count) bytes")

// Geometry comes from the first PCS, the same way e1-headless-tests takes it.
guard let first = segments.first, first.count > 16, first[10] == 0x16 else {
    print("FAIL first segment is not a PCS")
    exit(1)
}
let frameW = UInt16(first[13]) << 8 | UInt16(first[14])
let frameH = UInt16(first[15]) << 8 | UInt16(first[16])
check(frameW > 0 && frameH > 0, "first PCS declares a frame \(frameW)x\(frameH)")

guard let decoder = LabPGSDecoder(frameW: frameW, frameH: frameH) else {
    print("FAIL decoder refused frame \(frameW)x\(frameH)")
    exit(1)
}

var drops = 0
var events: [LabPGSEvent] = []
for segment in segments {
    if !decoder.feed(segment) { drops += 1 }
    while let event = decoder.nextEvent() { events.append(event) }
}
check(drops == 0, "decoder accepts every segment", "\(drops) of \(segments.count) dropped")

let displays = events.filter { $0.type == .display }
let clears = events.filter { $0.type == .clear }
check(displays.count == 1, "exactly one display event", "\(displays.count) display, \(clears.count) clear, \(events.count) total")
check(clears.count == 1, "exactly one clear event", "\(clears.count)")

if let display = displays.last {
    check(!display.rects.isEmpty, "the display carries at least one rect", "\(display.rects.count)")
    check(display.indices != nil, "the display carries pixels")
    if let indices = display.indices {
        check(indices.count == Int(frameW) * Int(frameH),
              "pixel count equals the frame area", "\(indices.count) against \(Int(frameW) * Int(frameH))")
        if expectGrid {
            // The object sits at (100, 600) in a 64 by 64 window, per the fixture.
            let originX = 100, originY = 600, side = 64
            var mismatches = 0
            for y in 0..<side {
                for x in 0..<side {
                    let expected: UInt8 = (y == 0 || (y == 1 && x < 8) || (y >= 2 && x < 3)) ? 1 : 0
                    let index = (originY + y) * Int(frameW) + (originX + x)
                    if index < indices.count && indices[index] != expected { mismatches += 1 }
                }
            }
            check(mismatches == 0, "the composited grid matches the pattern", "\(mismatches) mismatched pixels")
        }
    }
}

if failures > 0 {
    print("PGS FIXTURE FAILURES: \(failures)")
    exit(1)
}
print("PGS FIXTURE PASS: display=\(displays.count) clear=\(clears.count) events=\(events.count) frame=\(frameW)x\(frameH)")
exit(0)
