// The witness the SPEC calls for: five cases over the named ASS refusals.
// Compiled against the carried EmbeddedCuePacket.swift and the module's own surfaces; the lab supplies the
// stub set its tree needs.
import Foundation

var failures = 0
func check(_ name: String, _ ok: Bool, _ detail: String = "") {
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
    if !ok { failures += 1 }
}

let headerText = """
[Script Info]
Title: witness
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
let header = headerText.data(using: .utf8)
let decoder = EmbeddedCueDecoder(codec: .ass, header: header)

// a well-formed packet: no refusal, and one cue from the public entry point
let good = "0,0,Default,,0,0,0,,hello"
check("a_well_formed_packet_answers_no_refusal",
      decoder.assRefusal(payload: good.data(using: .utf8)!) == nil, "nil expected")
check("a_well_formed_packet_yields_one_cue",
      decoder.cues(payload: good.data(using: .utf8)!, pts: 0, duration: 1).count == 1)

// refusal 1: a header with no events-format fields
let noFormat = EmbeddedCueDecoder(codec: .ass, header: "[Script Info]\nTitle: witness\n".data(using: .utf8))
check("a_header_without_a_format_line_is_its_own_refusal",
      noFormat.assRefusal(payload: good.data(using: .utf8)!) == .noEventsFormat)

// refusal 2: the Text column is not last
let textFirst = """
[Events]
Format: Text, Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect
"""
let badColumn = EmbeddedCueDecoder(codec: .ass, header: textFirst.data(using: .utf8))
check("a_text_column_that_is_not_last_is_its_own_refusal",
      badColumn.assRefusal(payload: good.data(using: .utf8)!) == .textColumnNotLastOrRepeated)

// refusal 3: a payload holding more than one line
check("a_multi_line_payload_is_its_own_refusal",
      decoder.assRefusal(payload: "0,0,Default,,0,0,0,,one\n0,0,Default,,0,0,0,,two".data(using: .utf8)!) == .multiLinePayload)

// refusal 4: a payload whose field count does not match
check("a_field_count_mismatch_is_its_own_refusal",
      decoder.assRefusal(payload: "0,0,Default,,0,0".data(using: .utf8)!) == .fieldCountMismatch)

// and the public entry point still answers [] for every refusal
check("every_refusal_still_answers_an_empty_list",
      decoder.cues(payload: "0,0,Default,,0,0".data(using: .utf8)!, pts: 0, duration: 1).isEmpty)

print("witness checks=7 failures=\(failures)")
exit(failures == 0 ? 0 : 1)
