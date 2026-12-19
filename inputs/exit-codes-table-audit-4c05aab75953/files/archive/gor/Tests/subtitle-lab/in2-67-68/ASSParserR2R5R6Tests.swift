import Foundation
import GorAVSubtitles

// in2-68: ASSParser R2 (Text not last), R5 (Fontsize), R6 (PlayRes). New file; the snapshot's ASSTests.swift runs unchanged next to it.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
// INVENTED fixtures.
let evStd = "[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hello\n"
func parse(_ s: String) -> ASSParser.Document? { try? ASSParser.parse(s) }
func error(_ s: String) -> ASSParser.ParseError? { do { _ = try ASSParser.parse(s); return nil } catch let e as ASSParser.ParseError { return e } catch { return nil } }
func isMissingFormat(_ e: ASSParser.ParseError?, line: Int) -> Bool { if case .missingEventsFormat(let l)? = e { return l == line }; return false }
func withStyle(_ size: String) -> String { "[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,\(size),&H00FFFFFF\n\n" + evStd }
func withInfo(_ lines: String) -> String { "[Script Info]\n" + lines + "\n\n" + evStd }

// ---- R2: a Dialogue row needs a Format that ends in Text ----
check("in2-68 (r1) Text last: cue as before", parse(evStd)?.cues.first?.lines == ["Hello"])
let textMid = "[Events]\nFormat: Layer, Start, End, Text, Style\nDialogue: 0,0:00:01.00,0:00:02.00,Hello, world,Default\n"
check("in2-68 (r2) Text not last, row with a comma in the text: refused as missingEventsFormat at the row's line (3)", isMissingFormat(error(textMid), line: 3))
let textMidNoComma = "[Events]\nFormat: Layer, Start, End, Text, Style\nDialogue: 0,0:00:01.00,0:00:02.00,Hello,Default\n"
check("in2-68 (r2b) CHANGED: Text not last, no comma in the text: refused (before: a cue 'Hello' with style Default)", isMissingFormat(error(textMidNoComma), line: 3))
check("in2-68 (r2c) Text not last and no Dialogue row: parses, no cues (unchanged)", parse("[Events]\nFormat: Layer, Start, End, Text, Style\n")?.cues.isEmpty == true)
check("in2-68 (r2d) first Format Text off the end, last standard: cue (last Format governs, unchanged)", parse("[Events]\nFormat: Start, End, Text, Style\n" + String(evStd.dropFirst("[Events]\n".count)))?.cues.first?.lines == ["Hello"])
check("in2-68 (r2e) standard Format, then a later Format with Text not last, then a row: refused at the row (line 4)", isMissingFormat(error(evStd.replacingOccurrences(of: "Dialogue:", with: "Format: Start, End, Text, Style\nDialogue:")), line: 4))
check("in2-68 (r2f) Format with a trailing comma: refused as missingEventsFormat (before badDialogueFieldCount)", isMissingFormat(error("[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text,\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hello\n"), line: 3))
check("in2-68 (r2g) Text first in the Format: refused", isMissingFormat(error("[Events]\nFormat: Text, Start, End\nDialogue: Hello,0:00:01.00,0:00:02.00\n"), line: 3))
check("in2-68 (r2h) Comment row under a Text-not-last Format is still ignored, no refusal", parse("[Events]\nFormat: Start, End, Text, Style\nComment: 0:00:01.00,0:00:02.00,x,Default\n")?.cues.isEmpty == true)
check("in2-68 (r2i) Format with only Start, End, Text: Text last, cue (unchanged)", parse("[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,a, b\n")?.cues.first?.lines == ["a, b"])
// the sidecar path: SubtitleTrack.load reads the file through ASSParser
func loadSidecar(_ text: String) -> (ok: Bool, err: String) {
    let p = NSTemporaryDirectory() + "in2-68-sidecar-\(UUID().uuidString).ass"
    try? text.write(toFile: p, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(atPath: p) }
    do { _ = try SubtitleTrack.load(path: p); return (true, "") } catch { return (false, "\(error)") }
}
check("in2-68 (r3) sidecar .ass with Text last loads", loadSidecar(evStd).ok)
check("in2-68 (r3b) CHANGED: sidecar .ass with Text not last (no comma in the text) no longer loads", { let r = loadSidecar(textMidNoComma); return !r.ok && r.err.contains("missingEventsFormat") }())

// ---- R5: Fontsize must be a finite positive decimal ----
func styleResult(_ size: String) -> (styles: [ASSParser.Style], skipped: [ASSParser.SkippedStyle], cues: Int)? {
    guard let d = parse(withStyle(size)) else { return nil }
    return (d.styles, d.skippedStyles, d.cues.count)
}
for (size, want) in [("48", 48.0), ("20.5", 20.5), ("0.5", 0.5), ("48.00", 48.0), ("  48  ", 48.0), ("007", 7.0)] {
    let r = styleResult(size)
    check("in2-68 (f1) Fontsize '\(size)' accepted as \(want)", r?.styles.first?.fontSize == want && r?.skipped.isEmpty == true)
}
for size in ["nan", "NaN", "inf", "-inf", "infinity", "-5", "0", "0.0", "+48", "1e2", "1E2", "0x10", "", "abc", ".5", "48.", "4 8", String(repeating: "9", count: 400)] {
    let r = styleResult(size)
    check("in2-68 (f2) Fontsize '\(size.count > 20 ? "400 digits" : size)': Style skipped with reason 'bad fontsize', file and cue still read", r != nil && r!.styles.isEmpty && r!.skipped.count == 1 && r!.skipped[0].reason == "bad fontsize" && r!.skipped[0].line == 3 && r!.cues == 1)
}
check("in2-68 (f3) bad colour still 'bad colour' (unchanged)", parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H12345\n\n" + evStd)?.skippedStyles.map { $0.reason } == ["bad colour"])
check("in2-68 (f3b) bad fontsize and bad colour in one row: the fontsize reason is recorded first (the order of the checks is unchanged; before, nan passed the first check and the record said bad colour)", parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,nan,&H12345\n\n" + evStd)?.skippedStyles.map { $0.reason } == ["bad fontsize"])
check("in2-68 (f3c) a good Style next to a skipped one is kept", { guard let d = parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: A,Arial,nan,&H00FFFFFF\nStyle: B,Arial,30,&H00FFFFFF\n\n" + evStd) else { return false }; return d.styles.map { $0.name } == ["B"] && d.skippedStyles.count == 1 && d.skippedStyles[0].line == 3 }())

// ---- R6: PlayResX / PlayResY ----
func playRes(_ x: String, _ y: String) -> (Int?, Int?, [String])? {
    guard let d = parse(withInfo("PlayResX: \(x)\nPlayResY: \(y)")) else { return nil }
    return (d.playResX, d.playResY, d.skippedStyles.map { $0.reason })
}
for (v, want) in [("1920", 1920), ("1920.0", 1920), ("1920.000", 1920), ("  1080  ", 1080), ("384", 384)] {
    let r = playRes(v, v)
    check("in2-68 (p1) PlayRes '\(v)' gives \(want), no record", r?.0 == want && r?.1 == want && r?.2.isEmpty == true)
}
for v in ["1920.5", "abc", "-5", "0", "0.0", "", "1920.", "99999999999999999999", "1e3", "+5", ".5", "19 20"] {
    let r = playRes(v, "1080")
    check("in2-68 (p2) PlayResX '\(v)': playResX nil and one record 'bad PlayResX'; PlayResY unaffected", r?.0 == nil && r?.1 == 1080 && r?.2 == ["bad PlayResX"])
    let q = playRes("1920", v)
    check("in2-68 (p2b) PlayResY '\(v)': playResY nil and one record 'bad PlayResY'; PlayResX unaffected", q?.1 == nil && q?.0 == 1920 && q?.2 == ["bad PlayResY"])
}
check("in2-68 (p3) the record carries the line of the PlayRes line (X on line 2, Y on line 3)", { guard let d = parse(withInfo("PlayResX: abc\nPlayResY: abc")) else { return false }; return d.skippedStyles.map { $0.line } == [2, 3] && d.skippedStyles.map { $0.reason } == ["bad PlayResX", "bad PlayResY"] }())
check("in2-68 (p4) a valid line after a bad one: the valid value wins, the record stays", { guard let d = parse(withInfo("PlayResX: abc\nPlayResX: 640")) else { return false }; return d.playResX == 640 && d.skippedStyles.count == 1 }())
check("in2-68 (p5) CHANGED: a bad line after a valid one keeps the valid value and adds a record (before: nil)", { guard let d = parse(withInfo("PlayResX: 640\nPlayResX: abc")) else { return false }; return d.playResX == 640 && d.skippedStyles.count == 1 }())
check("in2-68 (p6) no PlayRes lines: nil and no record (unchanged)", { guard let d = parse(withInfo("Title: x")) else { return false }; return d.playResX == nil && d.playResY == nil && d.skippedStyles.isEmpty }())
check("in2-68 (p7) a bad PlayResX changes the content identity against an absent one", {
    guard let a = parse(withInfo("Title: x")), let b = parse(withInfo("PlayResX: abc")) else { return false }
    func id(_ d: ASSParser.Document) -> UInt64 { SubtitlePlanContentID.compute(cues: d.cues, styles: d.styles, playResX: d.playResX, playResY: d.playResY, unsupportedOverrides: d.unsupportedOverrides, skippedStyles: d.skippedStyles) }
    return id(a) != id(b) }())
check("in2-68 (p8) key match is case-insensitive as before: 'playresx: 1920.0'", { guard let d = parse(withInfo("playresx: 1920.0")) else { return false }; return d.playResX == 1920 }())

// ---- 1ns-97 (f) sibling of R2: Text must appear exactly once in the Format ----
check("1ns-97f (d1) Format ending in a duplicate Text: refused as missingEventsFormat at the row's line (3)", isMissingFormat(error("[Events]\nFormat: Start, End, Text, Text\nDialogue: 0:00:01.00,0:00:02.00,a, b,c\n"), line: 3))
check("1ns-97f (d2) duplicate Text in the middle and last: refused", isMissingFormat(error("[Events]\nFormat: Start, Text, End, Text\nDialogue: 0:00:01.00,a,0:00:02.00,b\n"), line: 3))
check("1ns-97f (d3) duplicate Text Format and no Dialogue row: parses, no cues", parse("[Events]\nFormat: Start, End, Text, Text\n")?.cues.isEmpty == true)
check("1ns-97f (d4) single Text last still gives the full comma text", parse("[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,a, b,c\n")?.cues.first?.lines == ["a, b,c"])

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
