// Desk checks for in2-185, in2-186 and in2-187, run on a Mac in the gorci compile round.
//
// One file, one command, one output shape. This file is `main.swift` for a throwaway
// executable built together with the real module sources:
//
//   swiftc -O Sources/GorAVSubtitles/*.swift main.swift -o subtitle-checks && ./subtitle-checks
//
// Output, per card, exactly one result line in the card's own format:
//
//   in2-185 result: ALL_CHECKS_PASS n=5
//   in2-186 result: ALL_CHECKS_PASS n=4
//   in2-187 result: ALL_CHECKS_PASS n=6
//
// A failing card prints its FAIL lines and `in2-XXX result: FAILURES=<k> of <n>`, and the
// process exits 1. The `toolchain:` line is the runner's best static answer; replace it with
// the first line of `swift --version` on the machine that ran it.
//
// The checks are written against the module as it is today, so the file compiles now. They
// assert the behaviour the three cards ask for, so a red line here is the card's subject and
// a green line means that card's subject is already met on the tree that was built.

import Foundation

// MARK: - harness

var exitCode: Int32 = 0
var cardPasses: [String: Int] = [:]
var cardChecks: [String: Int] = [:]

func check(_ card: String, _ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    cardChecks[card, default: 0] += 1
    if condition {
        cardPasses[card, default: 0] += 1
        print("\(card) PASS \(id)")
    } else {
        print("\(card) FAIL \(id) \(detail())")
        exitCode = 1
    }
}

func resultLine(_ card: String) {
    let n = cardChecks[card, default: 0]
    let p = cardPasses[card, default: 0]
    if p == n {
        print("\(card) result: ALL_CHECKS_PASS n=\(n)")
    } else {
        print("\(card) result: FAILURES=\(n - p) of \(n)")
    }
}

let tmp = NSTemporaryDirectory() + "subtitle-checks-\(getpid())"
try? FileManager.default.createDirectory(atPath: tmp, withIntermediateDirectories: true)
func write(_ name: String, _ text: String) -> String {
    let path = tmp + "/" + name
    try? text.write(toFile: path, atomically: true, encoding: .utf8)
    return path
}

#if swift(>=6.2)
let swiftLine = "swift >= 6.2"
#elseif swift(>=6.1)
let swiftLine = "swift >= 6.1"
#elseif swift(>=6.0)
let swiftLine = "swift >= 6.0"
#elseif swift(>=5.9)
let swiftLine = "swift >= 5.9"
#else
let swiftLine = "swift < 5.9"
#endif
print("toolchain: \(swiftLine) (replace with the first line of `swift --version`)")

// MARK: - in2-185: the loader bounds the whole-file read and the line length
//
// Today `SubtitleTrack.load` reads the entire file with `FileManager.default.contents(atPath:)`
// and decodes it, with no bound on the byte count and none on a single line. The card's
// acceptance is a named refusal before that decode. These checks assert the refusal; they
// compile against today's API because they only require that some `SubtitleTrack.LoadError`
// comes out.

let smallSRT = """
1
00:00:01,000 --> 00:00:02,000
hello

2
00:00:03,000 --> 00:00:04,000
world

"""
let smallPath = write("small.srt", smallSRT)

// 185-1: a normal small file still loads (regression guard, must stay green).
do {
    let track = try SubtitleTrack.load(path: smallPath)
    check("in2-185", "normalFileLoads", track.cues.count == 2 && track.format == "srt", "cues=\(track.cues.count) format=\(track.format)")
} catch {
    check("in2-185", "normalFileLoads", false, "threw \(error)")
}

// 185-2: an oversized sidecar is refused with a named loader error, not read whole.
let bigBytes = 48 * 1024 * 1024
var big = Data(count: bigBytes)
big.withUnsafeMutableBytes { raw in
    if let base = raw.baseAddress?.assumingMemoryBound(to: UInt8.self) {
        for i in 0..<bigBytes { base[i] = (i % 64 == 0) ? 0x0A : 0x41 }
    }
}
let bigPath = tmp + "/big.srt"
try? big.write(to: URL(fileURLWithPath: bigPath))
var bigRefused = false
var bigDetail = ""
do {
    let t = try SubtitleTrack.load(path: bigPath)
    bigDetail = "loaded \(bigBytes) bytes into \(t.cues.count) cues"
} catch is SubtitleTrack.LoadError {
    bigRefused = true
} catch {
    bigDetail = "threw a non-LoadError: \(error)"
}
check("in2-185", "oversizedRefusedByName", bigRefused, bigDetail)

// 185-3: a single line longer than any sane cue is refused too.
let longLine = String(repeating: "A", count: 4 * 1024 * 1024)
let longPath = write("long.srt", "1\n00:00:01,000 --> 00:00:02,000\n" + longLine + "\n")
var longRefused = false
var longDetail = ""
do {
    let t = try SubtitleTrack.load(path: longPath)
    longDetail = "loaded a \(longLine.count)-character line into \(t.cues.count) cues"
} catch is SubtitleTrack.LoadError {
    longRefused = true
} catch {
    longDetail = "threw a non-LoadError: \(error)"
}
check("in2-185", "longLineRefusedByName", longRefused, longDetail)

// 185-4 and 185-5: the two refusals the loader already has must survive the change.
do {
    _ = try SubtitleTrack.load(path: tmp + "/missing.srt")
    check("in2-185", "unreadableStaysTyped", false, "no throw for a missing file")
} catch let e as SubtitleTrack.LoadError {
    if case .unreadable = e {
        check("in2-185", "unreadableStaysTyped", true, "")
    } else {
        check("in2-185", "unreadableStaysTyped", false, "got \(e)")
    }
} catch {
    check("in2-185", "unreadableStaysTyped", false, "threw \(error)")
}
do {
    _ = try SubtitleTrack.load(path: write("weird.txt", "x"))
    check("in2-185", "unknownFormatStaysTyped", false, "no throw for .txt")
} catch let e as SubtitleTrack.LoadError {
    if case .unknownFormat = e {
        check("in2-185", "unknownFormatStaysTyped", true, "")
    } else {
        check("in2-185", "unknownFormatStaysTyped", false, "got \(e)")
    }
} catch {
    check("in2-185", "unknownFormatStaysTyped", false, "threw \(error)")
}

resultLine("in2-185")

// MARK: - in2-186: SSA v4 style rows are parsed, never silently lost
//
// The row was written from the file's doc comment, which names `[V4+ Styles]` only. The parser
// switches on a lowercased section name and already has a `"v4 styles"` case, so this card may
// already be met on the tree that is built: the checks say which.

let ssaV4 = """
[Script Info]
PlayResX: 384
PlayResY: 288

[V4 Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, TertiaryColour, BackColour, Bold, Italic, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, AlphaLevel, Encoding
Style: Default,Arial,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,1,1,0,2,10,10,10,0,0

[Events]
Format: Marked, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: Marked=0,0:00:01.00,0:00:02.00,Default,,0000,0000,0000,,Hello

"""
let assV4Plus = ssaV4.replacingOccurrences(of: "[V4 Styles]", with: "[V4+ Styles]")

// 186-1: a `[V4 Styles]` document yields its style row.
do {
    let doc = try ASSParser.parse(ssaV4)
    check("in2-186", "v4StyleRowParsed", !doc.styles.isEmpty,
          "styles=\(doc.styles.count) skipped=\(doc.skippedStyles.count) cues=\(doc.cues.count)")
} catch {
    check("in2-186", "v4StyleRowParsed", false, "threw \(error)")
}

// 186-2: the same document under `[V4+ Styles]` still yields it (no regression).
do {
    let doc = try ASSParser.parse(assV4Plus)
    check("in2-186", "v4PlusStyleRowParsed", !doc.styles.isEmpty, "styles=\(doc.styles.count)")
} catch {
    check("in2-186", "v4PlusStyleRowParsed", false, "threw \(error)")
}

// 186-3: through the loader, an `.ssa` file reports the style table rather than dropping it.
do {
    let track = try SubtitleTrack.load(path: write("v4.ssa", ssaV4))
    check("in2-186", "ssaLoadKeepsStyles", !track.styles.isEmpty && track.format == "ass",
          "styles=\(track.styles.count) format=\(track.format) skipped=\(track.skippedStyles.count)")
} catch {
    check("in2-186", "ssaLoadKeepsStyles", false, "threw \(error)")
}

// 186-4: PlayRes survives on the v4 document (the same section switch feeds it).
do {
    let doc = try ASSParser.parse(ssaV4)
    check("in2-186", "v4PlayResParsed", doc.playResX == 384 && doc.playResY == 288,
          "playResX=\(String(describing: doc.playResX)) playResY=\(String(describing: doc.playResY))")
} catch {
    check("in2-186", "v4PlayResParsed", false, "threw \(error)")
}

resultLine("in2-186")

// MARK: - in2-187: activeCue keeps its answers when it is answered from an index
//
// The card replaces the per-sample full scan at `SubtitleSchedule.swift:128-134` with a lookup.
// A cost change must not change an answer, so these checks pin the answers: exact hit, overlap
// winner, both ends, order independence, and a 2,000-cue list against a reference scan.

func cue(_ i: Int, _ s: Double, _ e: Double) -> SubtitleCue {
    SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: ["cue \(i)"])
}
let basic = [cue(0, 0, 2), cue(1, 1.5, 3), cue(2, 5, 6)]
let sched = SubtitleSchedule(cues: basic)

// 187-1: an exact start time answers the cue that starts there.
check("in2-187", "exactStartHit", sched.activeCue(at: 5)?.index == 2, "got \(String(describing: sched.activeCue(at: 5)?.index))")
// 187-2: inside two overlapping cues the later-starting one wins, as it does today.
check("in2-187", "overlapLaterStartWins", sched.activeCue(at: 1.75)?.index == 1, "got \(String(describing: sched.activeCue(at: 1.75)?.index))")
// 187-3 and 187-4: both ends are absent, and the interval is half-open at the end.
check("in2-187", "beforeFirstNil", sched.activeCue(at: -1) == nil, "got \(String(describing: sched.activeCue(at: -1)?.index))")
check("in2-187", "endIsExclusive", sched.activeCue(at: 2)?.index == 1 && sched.activeCue(at: 3) == nil,
      "at2=\(String(describing: sched.activeCue(at: 2)?.index)) at3=\(String(describing: sched.activeCue(at: 3)?.index))")

// 187-5: the same cue list in reverse order answers the same way.
let reversed = SubtitleSchedule(cues: Array(basic.reversed()))
check("in2-187", "orderIndependent", reversed.activeCue(at: 1.75)?.index == 1, "got \(String(describing: reversed.activeCue(at: 1.75)?.index))")

// 187-6: 2,000 cues, every probe answers what a reference scan answers.
var many: [SubtitleCue] = []
for i in 0..<2000 {
    let s = Double(i) * 1.5
    many.append(cue(i, s, s + 2.0))
}
let bigSched = SubtitleSchedule(cues: many)
func reference(_ cues: [SubtitleCue], _ t: Double) -> SubtitleCue? {
    var best: SubtitleCue? = nil
    for c in cues where c.contains(seconds: t) {
        if best == nil || c.startSeconds > best!.startSeconds { best = c }
    }
    return best
}
var mismatches = 0
var probe = -1.0
while probe < 3000 {
    if bigSched.activeCue(at: probe)?.index != reference(many, probe)?.index { mismatches += 1 }
    probe += 0.37
}
check("in2-187", "referenceAgreement2000", mismatches == 0, "\(mismatches) disagreements")

resultLine("in2-187")

try? FileManager.default.removeItem(atPath: tmp)
exit(exitCode)
