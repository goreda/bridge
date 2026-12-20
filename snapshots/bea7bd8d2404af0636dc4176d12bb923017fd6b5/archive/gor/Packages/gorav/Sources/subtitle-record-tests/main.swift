// subtitle-record-tests (M1c): one subtitle record per cue, from the real parsers.
// The cue model and the parsers own the timing; this proves the product seam prints
// the right cue once, at the cue's own start time, and nothing in a gap.
import Foundation
import GorAVCore
import GorAVPlaybackCore
import GorAVSubtitles

var failures = 0
func check(_ name: String, _ ok: Bool, _ info: String = "") {
    print((ok ? "PASS " : "FAIL ") + name + (info.isEmpty || ok ? "" : " \(info)"))
    if !ok { failures += 1 }
}

// ---- pure vectors
do {
    let cues = [SubtitleCue(index: 0, startSeconds: 0, endSeconds: 1, lines: ["hello"]),
                SubtitleCue(index: 1, startSeconds: 2, endSeconds: 3, lines: ["world", "again"])]
    let schedule = SubtitleSchedule(cues: cues)
    var rec = SubtitleRecord(schedule: schedule)
    check("S1 first cue prints at its own start", rec.line(at: 0.5) == "[gorav] subtitle t=0.0 text=hello",
          "\(String(describing: rec.line(at: 0.5)))")
    var rec2 = SubtitleRecord(schedule: schedule)
    _ = rec2.line(at: 0.0)
    check("S2 the same cue does not print again", rec2.line(at: 0.9) == nil, "\(String(describing: rec2.line(at: 0.9)))")
    check("S3 a gap prints nothing", rec2.line(at: 1.5) == nil, "\(String(describing: rec2.line(at: 1.5)))")
    check("S4 the next cue prints, with its multi-line text collapsed",
          rec2.line(at: 2.1) == "[gorav] subtitle t=2.0 text=world again",
          "\(String(describing: rec2.line(at: 2.1)))")
    check("S5 a non-finite time prints nothing", rec2.line(at: .nan) == nil)
    rec2.reset()
    check("S6 reset lets the same cue print again", rec2.line(at: 2.5) == "[gorav] subtitle t=2.0 text=world again",
          "\(String(describing: rec2.line(at: 2.5)))")
    check("S7 empty text is not a record",
          GorAVLogLines.subtitleLine(seconds: 1, text: "  \n ") == nil)
    check("S8 carriage returns collapse too",
          GorAVLogLines.subtitleLine(seconds: 1, text: "a\r\nb\rc") == "[gorav] subtitle t=1.0 text=a b c",
          "\(String(describing: GorAVLogLines.subtitleLine(seconds: 1, text: "a\r\nb\rc")))")
    check("S9 no negative or non-finite time",
          GorAVLogLines.subtitleLine(seconds: -1, text: "x") == nil
          && GorAVLogLines.subtitleLine(seconds: .infinity, text: "x") == nil)
}

// ---- the real parsers over the tree's own fixtures
let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".").standardizedFileURL.path
let dir = ProcessInfo.processInfo.environment["GORAV_SUBTITLE_FIXTURES"]
    ?? root + "/Tests/labs/p-a3/Tests/SubtitleLayoutTests/Fixtures"
let srtPath = dir + "/basic.srt"
let assPath = dir + "/basic.ass"
let unicodePath = dir + "/unicode.srt"
guard FileManager.default.fileExists(atPath: srtPath), FileManager.default.fileExists(atPath: assPath) else {
    print("SUBTITLE-RECORD NOT_RUN: no subtitle fixtures; set GORAV_SUBTITLE_FIXTURES or run from the tree root (looked under \(dir)); pure vectors passed")
    exit(78)
}
print("FIXTURE subtitle-record=\(URL(fileURLWithPath: srtPath).lastPathComponent),\(URL(fileURLWithPath: assPath).lastPathComponent)")

do {
    let srtCues = try SRTParser.parse(try String(contentsOfFile: srtPath, encoding: .utf8))
    check("R1 srt parses two cues", srtCues.count == 2, "\(srtCues.count)")
    var rec = SubtitleRecord(schedule: SubtitleSchedule(cues: srtCues))
    var printed: [String] = []
    var t = 0.0
    while t <= 2.0 {
        if let line = rec.line(at: t) { printed.append(line) }
        t += 0.05
    }
    check("R2 a 0.05 s sweep prints exactly one record per cue", printed.count == 2, "\(printed)")
    check("R3 the records are the cues in order at their own start times",
          printed == ["[gorav] subtitle t=0.0 text=hello", "[gorav] subtitle t=1.0 text=world"],
          "\(printed)")

    let assDoc = try ASSParser.parse(try String(contentsOfFile: assPath, encoding: .utf8))
    check("R4 ass parses two events", assDoc.cues.count == 2, "\(assDoc.cues.count)")
    var assRec = SubtitleRecord(schedule: SubtitleSchedule(cues: assDoc.cues))
    let assLines = [0.5, 1.5].compactMap { assRec.line(at: $0) }
    check("R5 ass record keeps commas and collapses the line break",
          assLines.count == 2 && assLines[1] == "[gorav] subtitle t=1.0 text=world, with commas second line",
          "\(assLines)")

    if FileManager.default.fileExists(atPath: unicodePath) {
        let uniCues = try SRTParser.parse(try String(contentsOfFile: unicodePath, encoding: .utf8))
        var uniRec = SubtitleRecord(schedule: SubtitleSchedule(cues: uniCues))
        let lines = [0.5, 1.5].compactMap { uniRec.line(at: $0) }
        check("R6 unicode text survives the record",
              lines.count == 2 && lines[0] == "[gorav] subtitle t=0.0 text=Iı İi" && lines[1].hasSuffix("text=café naïve"),
              "\(lines)")
    }
} catch {
    print("FAIL parser threw \(error)")
    exit(1)
}

print(failures == 0 ? "SUBTITLE_RECORD_PASS" : "SUBTITLE_RECORD_FAIL failures=\(failures)")
exit(failures == 0 ? 0 : 1)
