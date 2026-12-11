import Foundation
import GorAVSubtitles

// L6-u1 ASS parser contract tests (Linux model tests; no FFmpeg, no native
// display). 1 positive document (8 assertions) + 6 negative vectors, typed
// refusals only. 1ns-227: every check is counted; success prints
// ALL_CHECKS_PASS n=<count> per packets/dia-20261211-0040/RUN-COMMAND.md.
// Convention: FAILURES=n on failure, exit 0/1.
@main
struct ASSTests {
    nonisolated(unsafe) static var failures = 0
    nonisolated(unsafe) static var checks = 0
    nonisolated(unsafe) static var passed = 0
    static func log(_ m: String) { FileHandle.standardError.write(Data((m + "\n").utf8)) }
    static func expect(_ c: Bool, _ m: String) { checks += 1; if c { passed += 1 } else { failures += 1; log("FAIL \(m)") } }

    static func expectThrows(_ m: String, _ want: ASSParser.ParseError, _ body: String) {
        do {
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
        do {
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
        do {
            let d = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Asym,Arial,20,&H80112233\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            expect(d.styles.first?.primaryColourARGB == 0x80332211, "p1b: &H80112233 -> 80332211 got \(String(d.styles.first?.primaryColourARGB ?? 0, radix: 16))")
        } catch { expect(false, "p1b: threw \(error)") }

        // p1c: invalid colour length (5 hex digits) refuses - style skipped, no positional misdecode.
        do {
            let d = try ASSParser.parse("[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Bad,Arial,20,&H12345\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n")
            expect(d.styles.isEmpty, "p1c: 5-hex colour refused (style skipped)")
            expect(d.skippedStyles == [ASSParser.SkippedStyle(line: 3, reason: "bad colour")],
                   "p1c: skip is caller-visible \(d.skippedStyles)")
        } catch { expect(false, "p1c: threw \(error)") }

        // p1d: stray "}" outside any block is preserved as text.
        do {
            let d = try ASSParser.parse("[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,a}b\n")
            expect(d.cues.first?.text == "a}b", "p1d: stray } preserved got [\(d.cues.first?.text ?? "")]")
        } catch { expect(false, "p1d: threw \(error)") }

        // p2: a document with no override blocks reports none.
        do {
            let clean = try ASSParser.parse("[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,plain\n")
            expect(clean.unsupportedOverrides.isEmpty, "p2: no overrides -> empty report")
            expect(clean.cues.count == 1, "p2: plain cue parsed")
        } catch { expect(false, "p2: threw \(error)") }

        // p3: unterminated override block still reported UNSUPPORTED.
        do {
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


        // 1ns-221 S1..S6: ScaledBorderAndShadow. Every default and scale rule
        // below cites the packet's libass 0.17.5 quote (LIBASS-QUOTE.txt;
        // ass.c sha256 c27270c7, ass_render.c sha256 20705ef4).
        func scriptInfo(_ kv: String) -> String { "[Script Info]\n" + kv + "\nPlayResX: 384\nPlayResY: 288\n\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n" }

        // S1: field absent -> the quoted default 'yes' (ass.c:814-821:
        // "'ScaledBorderAndShadow' will default to 'yes'." / = 1), on the
        // document AND on the geometry function's absent-input form.
        do {
            let d = try ASSParser.parse(sample)
            expect(d.scaledBorderAndShadow == true, "S1: absent field -> quoted default yes (ass.c:814-821)")
            switch ASSParser.borderAndShadowScale(playResX: 384, playResY: 288, frameWidth: 1920, frameHeight: 1080, layoutWidth: 1280, layoutHeight: 720, scaledBorderAndShadow: nil) {
            case .success(let s): expect(s.borderScaleX == 5.0 && s.borderScaleY == 3.75, "S1: absent input -> default yes scale \(s.borderScaleX),\(s.borderScaleY)")
            case .failure(let e): expect(false, "S1: geometry refused \(e)")
            }
        } catch { expect(false, "S1: threw \(error)") }

        // S2: field yes -> border scales by the SCRIPT resolution
        // (ass_render.c:1047-1048 screen_scale, 1053-1055 selection).
        do {
            let d = try ASSParser.parse(scriptInfo("ScaledBorderAndShadow: yes"))
            expect(d.scaledBorderAndShadow == true, "S2: yes parsed")
            switch ASSParser.borderAndShadowScale(playResX: 384, playResY: 288, frameWidth: 1920, frameHeight: 1080, layoutWidth: 1280, layoutHeight: 720, scaledBorderAndShadow: d.scaledBorderAndShadow) {
            case .success(let s):
                expect(s.borderScaleX == 5.0 && s.borderScaleY == 3.75, "S2: yes -> script-resolution scale \(s.borderScaleX),\(s.borderScaleY)")
                expect(s.shadowScaleX == s.borderScaleX && s.shadowScaleY == s.borderScaleY, "S2: shadow takes the border scale")
            case .failure(let e): expect(false, "S2: geometry refused \(e)")
            }
        } catch { expect(false, "S2: threw \(error)") }

        // S3: field no -> border scales by the LAYOUT resolution
        // (ass_render.c:1051-1052 blur_scale, 1056-1059 selection).
        do {
            let d = try ASSParser.parse(scriptInfo("ScaledBorderAndShadow: no"))
            expect(d.scaledBorderAndShadow == false, "S3: no parsed")
            switch ASSParser.borderAndShadowScale(playResX: 384, playResY: 288, frameWidth: 1920, frameHeight: 1080, layoutWidth: 1280, layoutHeight: 720, scaledBorderAndShadow: d.scaledBorderAndShadow) {
            case .success(let s): expect(s.borderScaleX == 1.5 && s.borderScaleY == 1.5, "S3: no -> layout-resolution scale \(s.borderScaleX),\(s.borderScaleY)")
            case .failure(let e): expect(false, "S3: geometry refused \(e)")
            }
        } catch { expect(false, "S3: threw \(error)") }

        // S4: YES / No accepted case-insensitively.
        do {
            let up = try ASSParser.parse(scriptInfo("ScaledBorderAndShadow: YES"))
            expect(up.scaledBorderAndShadow == true, "S4: YES accepted")
            let mixed = try ASSParser.parse(scriptInfo("ScaledBorderAndShadow: No"))
            expect(mixed.scaledBorderAndShadow == false, "S4: No accepted")
        } catch { expect(false, "S4: threw \(error)") }

        // S5: a garbage value is a typed finding and the quoted default stays
        // in force; never silently coerced.
        do {
            let d = try ASSParser.parse(scriptInfo("ScaledBorderAndShadow: maybe"))
            expect(d.scaledBorderAndShadow == true, "S5: garbage leaves the quoted default in force")
            expect(d.skippedStyles == [ASSParser.SkippedStyle(line: 2, reason: "bad ScaledBorderAndShadow")], "S5: typed finding \(d.skippedStyles)")
        } catch { expect(false, "S5: threw \(error)") }

        // S6: the existing ASS fixtures parse identically apart from the new
        // field (same styles, cues, PlayRes, override and skip records as the
        // pre-change suite asserts above).
        do {
            let d = try ASSParser.parse(sample)
            expect(d.styles.count == 1 && d.cues.count == 2 && d.playResX == 384 && d.playResY == 288, "S6: fixture unchanged apart from the new field")
            expect(d.unsupportedOverrides == [ASSParser.OverrideReport(cueIndex: 2, tags: ["\\i"])], "S6: override record unchanged")
        } catch { expect(false, "S6: threw \(error)") }

        if failures == 0 && passed == 0 { log("FAILURES=0-but-no-checks"); exit(1) }
        if failures == 0 { log("ALL_CHECKS_PASS n=\(checks)") } else { log("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
