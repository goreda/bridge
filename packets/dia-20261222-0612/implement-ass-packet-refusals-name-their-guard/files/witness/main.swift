// Witness for implement-ass-packet-refusals-name-their-guard. In-module, Foundation only.
import Foundation

var bad = 0
func expect(_ name: String, _ ok: Bool) {
    if !ok { bad += 1; print("WITNESS FAIL \(name)") } else { print("WITNESS PASS \(name)") }
}
let decoder = EmbeddedCueDecoder(codec: .ass, header: nil)
func check(_ payload: String, _ header: String? = nil) -> Result<[CueOutputEvent], EmbeddedCueDecoder.CueDecodeRefusal> {
    let d = EmbeddedCueDecoder(codec: .ass, header: header.map { Data($0.utf8) })
    return d.cuesChecked(payload: Data(payload.utf8), pts: 1.0, duration: 2.0)
}

// 1. a well-formed ASS packet still decodes
if case .success(let events) = check("0,0,Default,,0,0,0,,Hello") {
    expect("good-packet", events.count == 1)
} else { expect("good-packet", false) }

// 2. more than one event names itself
expect("more-than-one-event", {
    if case .failure(.assRefused(.moreThanOneEvent)) = check("0,0,Default,,0,0,0,,Hello\n0,0,Default,,0,0,0,,World") { return true }
    return false
}())

// 3. a short field list names itself, with the count it saw
expect("field-count-mismatch", {
    if case .failure(.assRefused(.fieldCountMismatch(7))) = check("0,0,Default,,0,0,0") { return true }
    return false
}())

// 4. a Format line that repeats text names itself
expect("text-field-not-last-or-repeated", {
    let header = "[Script Info]\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text, Text\n"
    if case .failure(.assRefused(.textFieldNotLastOrRepeated)) = check("0,0,Default,,0,0,0,,Hello", header) { return true }
    return false
}())

// 5. bytes that are not UTF-8 are refused at the decode entry, before the packet path
expect("not-utf8", {
    let d = EmbeddedCueDecoder(codec: .ass, header: nil)
    let bytes = Data([0x30, 0x2c, 0x30, 0x2c, 0xff, 0xfe, 0x2c, 0x41])
    if case .failure(.notUTF8) = d.cuesChecked(payload: bytes, pts: 1.0, duration: 2.0) { return true }
    return false
}())

// 6. the shipped read still answers [] for a refusal
expect("shipped-read-empty",
       decoder.cues(payload: Data("0,0,Default,,0,0,0".utf8), pts: 1.0, duration: 2.0).isEmpty
       && decoder.cues(payload: Data("0,0,Default,,0,0,0,,Hello\n0,0,Default,,0,0,0,,World".utf8), pts: 1.0, duration: 2.0).isEmpty)

if bad != 0 { print("WITNESS FAILURES \(bad)"); exit(1) }
print("WITNESS CLEAN 6")
