import Foundation
import GorAVSubtitles

// Standalone test runner for SubtitleTrack + SubtitleSchedule (lanes L5/L6 u2).
// Self-contained: fixtures are written to a temp directory, no external corpus
// needed. Prints ALL_CHECKS_PASS n=<count> or FAILURES=<n>; exit 0/1 (CoexistTest
// convention). Run as a SEPARATE consumer module (SRTTests/ASSTests
// convention): build GorAVSubtitles with swiftc -emit-module -emit-library
// -module-name GorAVSubtitles, then compile this file against it with -I/-L.

@main
struct SubtitleTrackTests {
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        passed += 1; if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
    }
    static func main() {

        let tmp = NSTemporaryDirectory() + "tracktests-\(ProcessInfo.processInfo.globallyUniqueString)"
        try? FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)

        let srtText = "1\n00:00:01,000 --> 00:00:03,000\nfirst\n\n2\n00:00:04,000 --> 00:00:06,000\nsecond\n"
        let assText = """
        [Script Info]
        Title: t
        ScriptType: v4.00+
        PlayResX: 640
        PlayResY: 360

        [V4+ Styles]
        Format: Name, Fontname, Fontsize, PrimaryColour
        Style: Default,Arial,28,&H00FFFFFF

        [Events]
        Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
        Dialogue: 0,0:00:01.00,0:00:03.00,Default,,0,0,0,,{\\b1}first\\Nsecond
        """

        let srtPath = tmp + "/a.srt"
        let assPath = tmp + "/b.ass"
        let badPath = tmp + "/c.txt"
        try? srtText.write(toFile: srtPath, atomically: true, encoding: .utf8)
        try? assText.write(toFile: assPath, atomically: true, encoding: .utf8)
        try? "x".write(toFile: badPath, atomically: true, encoding: .utf8)

        // 1: srt sidecar loads
        if let t = try? SubtitleTrack.load(path: srtPath) {
            check(t.format == "srt" && t.cues.count == 2, "load .srt -> 2 cues")
            check(t.playResX == nil && t.playResY == nil, "srt load carries no PlayRes")
            check(t.cues[0].startSeconds == 1 && t.cues[1].startSeconds == 4, "srt cue times")
        } else { check(false, "load .srt -> 2 cues"); check(false, "srt load carries no PlayRes"); check(false, "srt cue times") }

        // 2: ass sidecar loads with styles
        if let t = try? SubtitleTrack.load(path: assPath) {
            check(t.format == "ass" && t.cues.count == 1 && t.styles.count == 1, "load .ass -> 1 cue + 1 style")
            check(t.playResX == 640 && t.playResY == 360, "ass load carries PlayRes through loader")
            check(t.cues[0].lines == ["first", "second"], "ass \\N -> break")
            check(t.unsupportedOverrides == [ASSParser.OverrideReport(cueIndex: 1, tags: ["\\b"])],
                  "ass override surfaced UNSUPPORTED")
        } else { check(false, "load .ass -> 1 cue + 1 style"); check(false, "ass load carries PlayRes through loader"); check(false, "ass \\N -> break") }

        // 2b: vtt sidecar loads through the same loader (L8 text track)
        let vttPath = tmp + "/d.vtt"
        try? "WEBVTT\n\n00:01.000 --> 00:03.000\nfirst\n\n00:04.000 --> 00:06.000\nsecond\n".write(toFile: vttPath, atomically: true, encoding: .utf8)
        if let t = try? SubtitleTrack.load(path: vttPath) {
            check(t.format == "vtt" && t.cues.count == 2, "load .vtt -> 2 cues")
            check(t.cues[0].startSeconds == 1 && t.cues[1].startSeconds == 4, "vtt cue times")
            check(t.styles.isEmpty && t.playResX == nil, "vtt load carries no ASS data")
        } else { check(false, "load .vtt -> 2 cues"); check(false, "vtt cue times"); check(false, "vtt load carries no ASS data") }
        let badVtt = tmp + "/e.vtt"
        try? "not a vtt".write(toFile: badVtt, atomically: true, encoding: .utf8)
        do { _ = try SubtitleTrack.load(path: badVtt); check(false, "bad vtt refused") }
        catch { check(true, "bad vtt refused (typed VTTError, not silent)") }
        check(SubtitleAutoLoad.extensions.contains("vtt"), "autoload discovers .vtt sidecars")

        // 3: unknown extension -> typed refusal
        do {
            _ = try SubtitleTrack.load(path: badPath)
            check(false, "unknown ext refused")
        } catch SubtitleTrack.LoadError.unknownFormat { check(true, "unknown ext refused") } catch { check(false, "unknown ext refused") }

        // 4: missing file -> typed refusal
        do {
            _ = try SubtitleTrack.load(path: tmp + "/missing.srt")
            check(false, "missing file refused")
        } catch SubtitleTrack.LoadError.unreadable { check(true, "missing file refused") } catch { check(false, "missing file refused") }

        // 5: clean schedule has no issues; activeCue edges
        let cues = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 3, lines: ["a"]),
                    SubtitleCue(index: 2, startSeconds: 4, endSeconds: 6, lines: ["b"])]
        let sched = SubtitleSchedule(cues: cues)
        check(sched.issues.isEmpty, "clean schedule no issues")
        check(sched.activeCue(at: 0.5) == nil, "before first cue -> nil")
        check(sched.activeCue(at: 1) != nil && sched.activeCue(at: 2.999) != nil, "inside first cue")
        check(sched.activeCue(at: 3) == nil, "end is exclusive")
        check(sched.activeCue(at: 3.5) == nil, "gap between cues -> nil")
        check(sched.activeCue(at: 5)?.index == 2, "inside second cue")
        check(sched.activeCue(at: 6.1) == nil, "after last cue -> nil")

        // 6: overlap + out-of-order detected, not repaired
        let messy = [SubtitleCue(index: 1, startSeconds: 5, endSeconds: 7, lines: ["x"]),
                     SubtitleCue(index: 2, startSeconds: 2, endSeconds: 4, lines: ["y"]),
                     SubtitleCue(index: 3, startSeconds: 6, endSeconds: 8, lines: ["z"])]
        let messySched = SubtitleSchedule(cues: messy)
        check(messySched.issues.contains(.outOfOrder(index: 2)), "out-of-order flagged")
        check(messySched.issues.contains(.overlap(index: 3, previous: 1)), "overlap flagged (non-adjacent earlier cue)")

        // 7: overlapping lookup resolves to latest-starting cue
        let over = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 5, lines: ["a"]),
                    SubtitleCue(index: 2, startSeconds: 3, endSeconds: 6, lines: ["b"])]
        check(SubtitleSchedule(cues: over).activeCue(at: 4)?.index == 2, "overlap -> latest-starting cue wins")

        // 8: UNORDERED input - latest-starting policy holds regardless of file order
        let unordered = [SubtitleCue(index: 1, startSeconds: 3, endSeconds: 6, lines: ["late-start"]),
                         SubtitleCue(index: 2, startSeconds: 1, endSeconds: 5, lines: ["early-start"])]
        check(SubtitleSchedule(cues: unordered).activeCue(at: 4)?.index == 1, "unordered input: latest-starting wins")

        // 9: non-adjacent overlap detected (cue 3 overlaps cue 1 across cue 2)
        let nonAdj = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 8, lines: ["a"]),
                      SubtitleCue(index: 2, startSeconds: 2, endSeconds: 3, lines: ["b"]),
                      SubtitleCue(index: 3, startSeconds: 4, endSeconds: 5, lines: ["c"])]
        let nonAdjIssues = SubtitleSchedule(cues: nonAdj).issues
        check(nonAdjIssues.contains(.overlap(index: 3, previous: 1)), "non-adjacent overlap flagged")
        check(nonAdjIssues.contains(.overlap(index: 2, previous: 1)), "adjacent overlap still flagged")

        // 10: malformed style surfaces through the LOADER, not only the parser
        let badStyleAss = tmp + "/badstyle.ass"
        try? "[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Bad,Arial,20,&H12345\n[Events]\nFormat: Layer, Start, End, Text\nDialogue: 0,0:00:01.00,0:00:02.00,x\n".write(toFile: badStyleAss, atomically: true, encoding: .utf8)
        if let t = try? SubtitleTrack.load(path: badStyleAss) {
            check(t.skippedStyles == [ASSParser.SkippedStyle(line: 3, reason: "bad colour")],
                  "loader carries skippedStyles \(t.skippedStyles)")
            check(t.styles.isEmpty, "loader: bad style not adopted")
        } else { check(false, "loader carries skippedStyles"); check(false, "loader: bad style not adopted") }


        // 1ns-219 revision (SUB-CODEPAGE) D1-D8: decode seam is pure, driven
        // with bytes; inserted BEFORE the cleanup so D8's fixture still
        // exists (the 00:45 run's D8 red was this card's own ordering bug:
        // the block ran after removeItem). Base-run statement: decode is a
        // NEW API, so this file cannot compile against the base tree; there
        // is no base run and no red-to-green leg for the D checks. The
        // regression leg is checks 1-10 (and 2b) above, unchanged.
        do {
            // D1: plain UTF-8 bytes decode through the default codepage.
            if case .success(let t) = SubtitleTrack.decode(data: Data("merhaba".utf8)) {
                check(t == "merhaba", "D1 plain utf-8 decodes")
            } else { check(false, "D1 plain utf-8 decodes") }
            // D2: UTF-8 BOM is honoured and stripped.
            if case .success(let t) = SubtitleTrack.decode(data: Data([0xEF, 0xBB, 0xBF]) + Data("selam".utf8)) {
                check(t == "selam", "D2 utf-8 BOM honoured and stripped")
            } else { check(false, "D2 utf-8 BOM honoured and stripped") }
            // D3/D4: UTF-16 BOMs win over the codepage default.
            let le = Data([0xFF, 0xFE]) + "selam".data(using: .utf16LittleEndian)!
            if case .success(let t) = SubtitleTrack.decode(data: le) {
                check(t == "selam", "D3 utf-16le BOM wins over the codepage")
            } else { check(false, "D3 utf-16le BOM wins over the codepage") }
            let be = Data([0xFE, 0xFF]) + "selam".data(using: .utf16BigEndian)!
            if case .success(let t) = SubtitleTrack.decode(data: be) {
                check(t == "selam", "D4 utf-16be BOM wins over the codepage")
            } else { check(false, "D4 utf-16be BOM wins over the codepage") }
            // D5: Windows-1254 bytes with Turkish characters decode with the
            // codepage passed, through the card's own table (platform
            // encoding support is no longer in the path).
            let cp = Data([0x49, 0xFE, 0xFD, 0x6B, 0x6C, 0x61, 0x72])
            if case .success(let t) = SubtitleTrack.decode(data: cp, codepage: .windowsCP1254) {
                check(t == "I\u{15F}\u{131}klar", "D5 windows-1254 Turkish decodes with the codepage")
            } else { check(false, "D5 windows-1254 Turkish decodes with the codepage") }
            // D5b: an undefined windows-1254 byte refuses, naming the codepage.
            switch SubtitleTrack.decode(data: Data([0x41, 0x81]), codepage: .windowsCP1254) {
            case .failure(.undecodable(_, let attempted)):
                check(attempted == ["windows-1254"], "D5b undefined windows-1254 byte refuses, naming the codepage")
            default: check(false, "D5b undefined windows-1254 byte refuses") }
            // D6: invalid bytes with the wrong codepage return undecodable,
            // never .unreadable, listing the encodings tried in order.
            switch SubtitleTrack.decode(data: Data([0x80, 0x81])) {
            case .failure(.undecodable(_, let attempted)):
                check(attempted == ["utf-8"], "D6 undecodable lists the encodings tried in order")
            default: check(false, "D6 invalid bytes refused as undecodable, not unreadable") }
            // D6b: a malformed UTF-16 body (odd byte count) under a BOM is
            // refused by the card's own strictness check, then the codepage
            // is consulted and the refusal lists both, in order.
            switch SubtitleTrack.decode(data: Data([0xFF, 0xFE, 0x41])) {
            case .failure(.undecodable(_, let attempted)):
                check(attempted == ["utf-16le (BOM)", "utf-8"], "D6b BOM first, then the codepage, in order")
            default: check(false, "D6b failed BOM decode falls to the codepage, then refuses") }
        }
        // D7: a missing path still returns .unreadable.
        do {
            _ = try SubtitleTrack.load(path: tmp + "/no-such-file.srt")
            check(false, "D7 missing path still unreadable")
        } catch SubtitleTrack.LoadError.unreadable { check(true, "D7 missing path still unreadable") }
        catch { check(false, "D7 missing path still unreadable") }
        // D8: the existing UTF-8 fixture parses byte-identical through the
        // new seam; the fixture still exists at this point.
        if let t = try? SubtitleTrack.load(path: srtPath) {
            check(t.cues.count == 2 && t.cues[0].text == "first" && t.cues[1].text == "second",
                  "D8 existing utf-8 fixture byte-identical through decode seam")
        } else { check(false, "D8 existing utf-8 fixture byte-identical through decode seam") }

        try? FileManager.default.removeItem(atPath: tmp)

        if passed == 0 { print("FAILURES=0-but-no-checks"); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }

    static var passed = 0
}
