import Foundation
import GorAVSubtitles

// Acceptance for the fontsize card: a fontsize field that is refused names why it was refused,
// and the shipped nil-returning answer keeps its behaviour.
// Base arm: this file does not compile against the base ASSParser.swift, because
// ASSParser.FontSizeParse and ASSParser.fontSize do not exist there - red by construction.

var records: [(String, Bool, String)] = []
var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1 }
    records.append((name, ok, detail()))
}
func emit() {
    print("EVIDENCE n=\(records.count)")
    print("CLAIM existing-api=unchanged additions=FontSizeRefusal,FontSizeParse,fontSize")
    for (name, ok, detail) in records {
        print(ok ? "CHECK name=\(name) result=PASS" : "CHECK name=\(name) result=FAIL \(detail)")
    }
}

// 1. an empty field names itself.
check("empty-field-names-empty",
      ASSParser.fontSize("") == .refused(.empty),
      "got \(ASSParser.fontSize(""))")

// 2. digits with a fraction still parse to their value.
check("digits-and-fraction-parse",
      ASSParser.fontSize("48.5") == .value(48.5),
      "got \(ASSParser.fontSize("48.5"))")

// 3. letters are a digit refusal.
check("letters-name-not-digits",
      ASSParser.fontSize("abc") == .refused(.notDigits),
      "got \(ASSParser.fontSize("abc"))")

// 4. the trailing dot the old rule refused is still refused, and now says why.
check("trailing-dot-names-not-digits",
      ASSParser.fontSize("48.") == .refused(.notDigits),
      "got \(ASSParser.fontSize("48."))")

// 5. zero is digits and finite, and is refused as not positive.
check("zero-names-not-positive",
      ASSParser.fontSize("0") == .refused(.notPositive),
      "got \(ASSParser.fontSize("0"))")

// 6. a digit string too long for a Double is a finite refusal, not a digit refusal.
let overflow = "1" + String(repeating: "0", count: 400)
check("overflow-names-not-finite",
      ASSParser.fontSize(overflow) == .refused(.notFinite),
      "got \(ASSParser.fontSize(overflow))")

// 7. the document parser is untouched: a style whose fontsize is refused is still skipped, and a good one still parses.
let script = """
[Script Info]
PlayResX: 1920
PlayResY: 1080

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour
Style: Default,Arial,48.5,&H00FFFFFF
Style: Bad,Arial,abc,&H00FFFFFF

[Events]
Format: Layer, Start, End, Style, Text
Dialogue: 0,0:00:01.00,0:00:02.00,Default,hello
"""
let document = try! ASSParser.parse(script)
check("document-path-unchanged",
      document.styles.count == 1 && document.styles[0].fontSize == 48.5 && document.skippedStyles.count == 1,
      "styles=\(document.styles.count) fontSize=\(document.styles.first?.fontSize ?? -1) skipped=\(document.skippedStyles.count)")

emit()
if fail == 0 { print("ALL_CHECKS_PASS n=\(pass)") } else { print("CHECKS_FAILED pass=\(pass) fail=\(fail)") }
