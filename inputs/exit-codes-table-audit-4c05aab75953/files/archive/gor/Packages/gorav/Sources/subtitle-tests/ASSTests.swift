import Foundation
import GorAVSubtitles

// L6-u1 ASS parser contract tests (Linux model tests; no FFmpeg, no native
// display). 1 positive document (8 assertions) + 6 negative vectors, typed
// refusals only. Convention: ALL_CHECKS_PASS n=<count> on success, exit 0/1; zero-check green refuses.
@main
struct ASSTests {
    nonisolated(unsafe) static var failures = 0
    static func log(_ m: String) { FileHandle.standardError.write(Data((m + "\n").utf8)) }
    static func expect(_ c: Bool, _ m: String) { passed += 1; if !c { failures += 1; log("FAIL \(m)") } }

    static func expectThrows(_ m: String, _ want: ASSParser.ParseError, _ body: String) {
        c215b1: do {
            _ = try ASSParser.parse(body)
            expect(false, "\(m): malformed input accepted")
        } catch let e as ASSParser.ParseError {
            expect(e == want, "\(m): got \(e), want \(want)")
        } catch {
            expect(false, "\(m): foreign error \(error)")
        }
    }

    static let sample = """
    [Script Info]
    Title: sample
    PlayResX: 384
    PlayResY: 288

    [V4+ Styles]
    Format: Name, Fontname, Fontsize, PrimaryColour
    Style: Default,Arial,20,&H00FFFFFF

    [Events]
    Format: Layer, Start, End, Style, Text
    Dialogue: 0,0:00:01.00,0:00:02.50,Default,Hello, world
    Comment: 0,0:00:00.00,0:00:00.10,Default,ignored
    Dialogue: 0,0:00:03.00,0:00:04.00,Default,{\\i1}Styled\\Nline2
    """

    static func main() {
        // p1: minimal document - style table, PlayRes, dialogue cues, comment skipped.
        c215b2: do {
            let doc = try ASSParser.parse(sample)
            expect(doc.playResX == 384 && doc.playResY == 288, "p1: PlayRes")
            expect(doc.styles.count == 1, "p1: style count \(doc.styles.count)")
            if let s = doc.styles.first {
                expect(s.name == "Default" && s.fontName == "Arial" && s.fontSize == 20, "p1: style fields")
                expect(s.primaryColourARGB == 0x00FFFFFF, "p1: colour decode \(String(s.primaryColourARGB, radix: 16))")
            }
            expect(doc.cues.count == 2, "p1: cue count \(doc.cues.count) (comment must be skipped)")
            if doc.cues.count == 2 {
                let c0 = doc.cues[0]
                expect(c0.index == 1 && c0.startSeconds == 1.0 && c0.endSeconds == 2.5, "p1: cue0 timing")
                expect(c0.text == "Hello, world", "p1: cue0 text [\(c0.text)]")
                let c1 = doc.cues[1]
                expect(c1.index == 2 && c1.startSeconds == 3.0 && c1.endSeconds == 4.0, "p1: cue1 timing")
                expect(c0.styleName == "Default" && c1.styleName == "Default", "p1: style association preserved \(c0.styleName ?? "nil")")
                expect(c1.lines == ["Styled", "line2"], "p1: override strip + \\N split \(c1.lines)")
                expect(doc.unsupportedOverrides == [ASSParser.OverrideReport(cueIndex: 2, tags: ["\\i"])],
                       "p1: override reported UNSUPPORTED \(doc.unsupportedOverrides)")
            }
        } catch { expect(false, "p1: threw \(error)") }

        // p1b: asymmetric colour vector - a BGR/RGB swap bug cannot pass.
        c215b3: do {
            let d = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Asym,Arial,20,&H80112233\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            expect(d.styles.first?.primaryColourARGB == 0x80332211, "p1b: &H80112233 -> 80332211 got \(String(d.styles.first?.primaryColourARGB ?? 0, radix: 16))")
        } catch { expect(false, "p1b: threw \(error)") }

        // p1c: invalid colour length (5 hex digits) refuses - style skipped, no positional misdecode.
        c215b4: do {
            let d = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Bad,Arial,20,&H12345\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            expect(d.styles.isEmpty, "p1c: 5-hex colour refused (style skipped)")
            expect(d.skippedStyles == [ASSParser.SkippedStyle(line: 3, reason: "bad colour")],
                   "p1c: skip is caller-visible \(d.skippedStyles)")
        } catch { expect(false, "p1c: threw \(error)") }

        // p1d: stray "}" outside any block is preserved as text.
        c215b5: do {
            let d = try ASSParser.parse("[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,a}b\n")
            expect(d.cues.first?.text == "a}b", "p1d: stray } preserved got [\(d.cues.first?.text ?? "")]")
        } catch { expect(false, "p1d: threw \(error)") }

        // p2: a document with no override blocks reports none.
        c215b6: do {
            let clean = try ASSParser.parse("[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,plain\n")
            expect(clean.unsupportedOverrides.isEmpty, "p2: no overrides -> empty report")
            expect(clean.cues.count == 1, "p2: plain cue parsed")
        } catch { expect(false, "p2: threw \(error)") }

        // p3: unterminated override block still reported UNSUPPORTED.
        c215b7: do {
            let d = try ASSParser.parse("[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,tail {\\pos(3,4)\n")
            expect(d.unsupportedOverrides == [ASSParser.OverrideReport(cueIndex: 1, tags: ["\\pos"])],
                   "p3: unterminated block reported \(d.unsupportedOverrides)")
        } catch { expect(false, "p3: threw \(error)") }

        // n1: Dialogue before any Format in [Events].
        expectThrows("n1", .dialogueBeforeFormat(line: 2), "[Events]\nDialogue: 0,0:00:01.00,0:00:02.00,Default,x\n")
        // n2: no [Events] section at all.
        expectThrows("n2", .missingEventsSection, "[Script Info]\nTitle: x\n")
        // n3: seconds out of range.
        expectThrows("n3", .badTimestamp(line: 3), "[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:61.00,0:00:02.00,x\n")
        // n4: end before start.
        expectThrows("n4", .endNotAfterStart(line: 3), "[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:02.00,0:00:01.00,x\n")
        // n5: fewer fields than the Format declares.
        expectThrows("n5", .badDialogueFieldCount(line: 3), "[Events]\nFormat: Layer, Start, End, Style, Text\nDialogue: 0,0:00:01.00\n")
        // n7: pure override-only event -> explicit typed refusal (evidence kept).
        expectThrows("n7", .overrideOnlyText(line: 3), "[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,{\\pos(10,10)}\n")
        // n6: empty text field.
        expectThrows("n6", .missingText(line: 3), "[Events]\nFormat: Layer, Start, End, Style, Text\nDialogue: 0,0:00:01.00,0:00:02.00,Default,\n")

        // in2-114: Events Format refusals (missingEventsFormat has three throw sites; the row ids are in2-111 rows).
        func a(_ events: String) -> String { "[Script Info]\nPlayResX: 640\nPlayResY: 480\n\n[Events]\n" + events }
        // n9 (in2-111 ass-a): Format lacks Text.
        expectThrows("n9", .missingEventsFormat(line: 6), a("Format: Start, End, Style\nDialogue: 0:00:01.00,0:00:02.00,Default\n"))
        // n10 (ass-b): Format lacks Start.
        expectThrows("n10", .missingEventsFormat(line: 6), a("Format: End, Style, Text\n"))
        // n11 (ass-c): Text is not the last field, refused at the Dialogue line.
        expectThrows("n11", .missingEventsFormat(line: 7), a("Format: Start, End, Text, Style\nDialogue: 0:00:01.00,0:00:02.00,hi,Default\n"))
        // n12 (ass-d): Text named twice, refused at the Dialogue line.
        expectThrows("n12", .missingEventsFormat(line: 7), a("Format: Start, End, Text, Text\nDialogue: 0:00:01.00,0:00:02.00,hi,there\n"))
        // p-ctl (ass-ok): same shape with a valid Format still loads one cue.
        do { let d = try ASSParser.parse(a("Format: Start, End, Style, Text\nDialogue: 0:00:01.00,0:00:02.00,Default,hi\n")); expect(d.cues.count == 1, "n13 control: cue count \(d.cues.count)") } catch { expect(false, "n13 control: threw \(error)") }

        // 1ns-213 (CONF-global-sub-font): the configured family resolves against the
        // renderer's families with a stated fallback. Test data: the row's own value
        // ("Ackerhof-Book", mpv.conf [global] sub-font) and a made-up name.
        c215b8: do {
            let available = ["Ackerhof-Book", "Helvetica"]
            let r1 = ASSParser.resolveFontFamily(configured: "Ackerhof-Book", available: available, default: "Helvetica")
            expect(r1 == ASSParser.FontFamilyResolution(family: "Ackerhof-Book", reason: .matched), "F213-1 exact match wins")
            let r2 = ASSParser.resolveFontFamily(configured: "ackerhof-book", available: available, default: "Helvetica")
            expect(r2.family == "Ackerhof-Book" && r2.reason == .matched, "F213-2 case-insensitive match, available casing kept")
            let r3 = ASSParser.resolveFontFamily(configured: "Madeupname", available: available, default: "Helvetica")
            expect(r3 == ASSParser.FontFamilyResolution(family: "Helvetica", reason: .fallbackAbsent), "F213-3 absent family falls back, reason recorded")
            let r4 = ASSParser.resolveFontFamily(configured: "", available: available, default: "Helvetica")
            expect(r4 == ASSParser.FontFamilyResolution(family: "Helvetica", reason: .fallbackEmptyConfig), "F213-4 empty configuration falls back with its own reason")
            expect(r1.family == "Ackerhof-Book" && r3.family == "Helvetica" && r4.family == "Helvetica", "F213-5 the result names the family that will be used")
        }

        // 1ns-214 (CONF-global-sub-color): mpv's r/g/b/a colour syntax parses into the
        // module's ONE colour type with typed refusals; both conversions with ASS
        // AARRGGBB; tolerance is half the 8-bit ASS channel step (1/510).
        c215b9: do {
            guard case .failure(.empty) = SubtitleColour.parseMpv("") else { expect(false, "C214-1a"); break c215b9 }
            guard case .failure(.wrongComponentCount(3)) = SubtitleColour.parseMpv("1/2/3") else { expect(false, "C214-1b"); break c215b9 }
            guard case .failure(.wrongComponentCount(5)) = SubtitleColour.parseMpv("0.1/0.2/0.3/0.4/0.5") else { expect(false, "C214-1c"); break c215b9 }
            guard case .failure(.nonNumeric(2)) = SubtitleColour.parseMpv("0.5/x/0.5/1") else { expect(false, "C214-1d"); break c215b9 }
            guard case .failure(.nonFinite(2)) = SubtitleColour.parseMpv("0.5/nan/0.5/1") else { expect(false, "C214-1e"); break c215b9 }
            guard case .failure(.nonFinite(4)) = SubtitleColour.parseMpv("0.5/0.5/0.5/inf") else { expect(false, "C214-1f"); break c215b9 }
            guard case .failure(.outOfRange(1)) = SubtitleColour.parseMpv("1.2/0/0/1") else { expect(false, "C214-1g"); break c215b9 }
            guard case .failure(.outOfRange(3)) = SubtitleColour.parseMpv("0/0/-0.1/1") else { expect(false, "C214-1h"); break c215b9 }
            expect(true, "C214-1 typed refusals")

            guard case .success(let rowColour) = SubtitleColour.parseMpv("0.85/0.8/0.75/0.95") else { expect(false, "C214-2a"); break c215b9 }
            expect(rowColour == SubtitleColour(r: 0.85, g: 0.8, b: 0.75, a: 0.95), "C214-2 the row's value parses to its four channels")
            expect(rowColour.a == 0.95, "C214-3 the alpha channel is parsed and preserved")

            // ASS encoding of the same colour (AARRGGBB; ASS alpha 0 = opaque, so
            // a_mpv = 1 - A/255): 0.85/0.8/0.75/0.95 <-> 0x0DD9CCBF (ASS &H0DBFCCD9).
            expect(rowColour.argb == 0x0DD9CCBF, "C214-4 conversion to ASS AARRGGBB")

            let back = SubtitleColour(argb: rowColour.argb)
            let tol = 1.0 / 510.0
            expect(abs(back.r - rowColour.r) <= tol && abs(back.g - rowColour.g) <= tol
                && abs(back.b - rowColour.b) <= tol && abs(back.a - rowColour.a) <= tol,
                "C214-5 round trip within half the 8-bit channel step")

            // Same colour in both encodings produces the same value.
            c215b10: do {
                let doc = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Font,16,&H0DBFCCD9\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
                expect(doc.styles.count == 1, "C214-6a style parsed")
                let fromASS = SubtitleColour(argb: doc.styles[0].primaryColourARGB)
                expect(abs(fromASS.r - rowColour.r) <= tol && abs(fromASS.g - rowColour.g) <= tol
                    && abs(fromASS.b - rowColour.b) <= tol && abs(fromASS.a - rowColour.a) <= tol,
                    "C214-6 ASS AARRGGBB and mpv r/g/b/a of the same colour agree")
            } catch { expect(false, "C214-6b") }
        }

        // 1ns-215 (CONF-global-sub-border-color): the style value type gains a border
        // colour in 214's ONE colour type; resolution reports the source.
        c215b11: do {
            let withBorder = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, OutlineColour\nStyle: Default,Font,16,&H00FFFFFF,&H0DBFCCD9\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            expect(withBorder.styles.count == 1, "B215-1a")
            let stB = withBorder.styles[0]
            expect(stB.borderColour != nil, "B215-1 style carries its OutlineColour as a border colour")
            if let bc = stB.borderColour {
                let tol = 1.0 / 510.0
                expect(abs(bc.r - 0.85) <= tol && abs(bc.g - 0.8) <= tol && abs(bc.b - 0.75) <= tol && abs(bc.a - 0.95) <= tol,
                    "B215-2 border colour decoded via 214's ASS conversion")
            }
            guard case .success(let r1) = ASSParser.resolveBorderColour(style: stB, configured: "garbage") else { expect(false, "B215-3a"); break c215b11 }
            expect(r1.source == .styleProvided && r1.colour == stB.borderColour, "B215-3 style-provided wins and the configured value is not even parsed")

            let noBorder = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Font,16,&H00FFFFFF\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            let stN = noBorder.styles[0]
            expect(stN.borderColour == nil, "B215-4 style without OutlineColour carries no border colour")
            guard case .success(let r2) = ASSParser.resolveBorderColour(style: stN, configured: "0.25/0.2/0.15/0.9") else { expect(false, "B215-5a"); break c215b11 }
            expect(r2.source == .configuredDefault
                && r2.colour == SubtitleColour(r: 0.25, g: 0.2, b: 0.15, a: 0.9),
                "B215-5 the row default is used when the style carries none, source reported")
            guard case .failure(.wrongComponentCount(2)) = ASSParser.resolveBorderColour(style: stN, configured: "0.1/0.2") else { expect(false, "B215-6a"); break c215b11 }
            expect(true, "B215-6 refusals are the parser's own (MpvColourRefusal) and pass through")
        } catch { expect(false, "B215-0 threw \(error)") }

        if passed == 0 { log("FAILURES=0-but-no-checks"); exit(1) }
        if failures == 0 { log("ALL_CHECKS_PASS n=\(passed)") } else { log("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }

    nonisolated(unsafe) static var passed = 0
}
