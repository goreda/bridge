import Foundation
import GorAVSubtitles

// Acceptance for 1ns-414: an ASS `&H` colour field that cannot be decoded names
// why, instead of answering nil for an absent field and for a malformed one alike.
// Base arm: this file does not compile against the base ASSParser.swift, because
// ASSParser.ASSColourRefusal and parseColourOutcome do not exist there - the red
// arm is by construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

func doc(primary: String, outline: String) -> String {
    "[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour\n"
        + "Style: S,Arial,20,\(primary),\(outline)\n"
        + "[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n"
}

// 1. the conversion itself is unchanged: 8 digits keep alpha, 6 digits get alpha 0,
//    and the BGR -> RGB swap still happens (an asymmetric vector catches a swap bug).
if case .success(let opaque) = ASSParser.parseColourOutcome("&H00FFFFFF") {
    check("8-digit &H00FFFFFF decodes to 0x00FFFFFF", opaque == 0x00FFFFFF, "got \(String(opaque, radix: 16))")
} else { check("8-digit &H00FFFFFF decodes to 0x00FFFFFF", false, "refused") }
if case .success(let swapped) = ASSParser.parseColourOutcome("&H80112233") {
    check("8-digit &H80112233 decodes to 0x80332211", swapped == 0x80332211, "got \(String(swapped, radix: 16))")
} else { check("8-digit &H80112233 decodes to 0x80332211", false, "refused") }
if case .success(let short) = ASSParser.parseColourOutcome("&H123456") {
    check("6-digit &H123456 decodes with alpha 0", short == 0x00563412, "got \(String(short, radix: 16))")
} else { check("6-digit &H123456 decodes with alpha 0", false, "refused") }

// 2. the prefix is case-insensitive and the field is trimmed, as before.
if case .success(let lower) = ASSParser.parseColourOutcome("&h80112233") {
    check("a lowercase &h prefix is accepted", lower == 0x80332211, "got \(String(lower, radix: 16))")
} else { check("a lowercase &h prefix is accepted", false, "refused") }
if case .success(let padded) = ASSParser.parseColourOutcome("  &H80112233  ") {
    check("surrounding whitespace is trimmed", padded == 0x80332211, "got \(String(padded, radix: 16))")
} else { check("surrounding whitespace is trimmed", false, "refused") }

// 3. every refusal is its own case, and carries what it saw.
if case .failure(.empty) = ASSParser.parseColourOutcome("") {
    check("an empty field is named .empty", true)
} else { check("an empty field is named .empty", false) }
if case .failure(.empty) = ASSParser.parseColourOutcome("   ") {
    check("a whitespace-only field is named .empty", true)
} else { check("a whitespace-only field is named .empty", false) }
if case .failure(.missingPrefix("112233")) = ASSParser.parseColourOutcome("112233") {
    check("a field without &H is named .missingPrefix", true)
} else { check("a field without &H is named .missingPrefix", false) }
if case .failure(.wrongLength(5)) = ASSParser.parseColourOutcome("&H12345") {
    check("5 hex digits are named .wrongLength(5)", true)
} else { check("5 hex digits are named .wrongLength(5)", false) }
if case .failure(.wrongLength(7)) = ASSParser.parseColourOutcome("&H1234567") {
    check("7 hex digits are named .wrongLength(7)", true)
} else { check("7 hex digits are named .wrongLength(7)", false) }
if case .failure(.nonHex("GGGGGG")) = ASSParser.parseColourOutcome("&HGGGGGG") {
    check("non-hex digits are named .nonHex", true)
} else { check("non-hex digits are named .nonHex", false) }
check("the refusal reads as a sentence",
      ASSParser.ASSColourRefusal.wrongLength(5).description == "5 hex digits (6 or 8 expected)",
      "got \(ASSParser.ASSColourRefusal.wrongLength(5).description)")

// 4. the caller that used to drop the distinction now keeps it: a style whose
//    OutlineColour is present and malformed carries the refusal, and one whose
//    field is empty carries none - the default applied for two different reasons.
do {
    let bad = try ASSParser.parse(doc(primary: "&H00FFFFFF", outline: "&H12345"))
    let s = bad.styles.first
    check("a malformed OutlineColour leaves borderColour nil", s?.borderColour == nil)
    check("a malformed OutlineColour is recorded on the style",
          s?.borderColourRefusal == .wrongLength(5),
          "got \(String(describing: s?.borderColourRefusal))")
} catch { check("a malformed OutlineColour parses the style", false, "\(error)") }

do {
    let absent = try ASSParser.parse(doc(primary: "&H00FFFFFF", outline: ""))
    let s = absent.styles.first
    check("an empty OutlineColour leaves borderColour nil", s?.borderColour == nil)
    check("an empty OutlineColour is not a refusal", s?.borderColourRefusal == nil,
          "got \(String(describing: s?.borderColourRefusal))")
} catch { check("an empty OutlineColour parses the style", false, "\(error)") }

do {
    let good = try ASSParser.parse(doc(primary: "&H00FFFFFF", outline: "&H00FF0000"))
    let s = good.styles.first
    check("a good OutlineColour still decodes", s?.borderColour != nil)
    check("a good OutlineColour is not a refusal", s?.borderColourRefusal == nil)
} catch { check("a good OutlineColour parses the style", false, "\(error)") }

// 5. the shipped behaviour around it is untouched: a malformed PrimaryColour still
//    skips the style with the same reason string, and a good one still decodes.
do {
    let d = try ASSParser.parse(doc(primary: "&H12345", outline: "&H00FF0000"))
    check("a malformed PrimaryColour still skips the style", d.styles.isEmpty)
    check("the skip reason is still \"bad colour\"",
          d.skippedStyles == [ASSParser.SkippedStyle(line: 3, reason: "bad colour")],
          "got \(d.skippedStyles)")
} catch { check("a malformed PrimaryColour parses the document", false, "\(error)") }

do {
    let d = try ASSParser.parse(doc(primary: "&H80112233", outline: "&H00FF0000"))
    check("a good PrimaryColour still decodes to 0x80332211",
          d.styles.first?.primaryColourARGB == 0x80332211,
          "got \(String(d.styles.first?.primaryColourARGB ?? 0, radix: 16))")
} catch { check("a good PrimaryColour parses the document", false, "\(error)") }

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
