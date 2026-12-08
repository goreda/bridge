import Foundation
import GorAVSubtitles

// in2-72: sidecar SRT cue.index is a 1-based running counter in file order (option B). New file; INVENTED fixtures.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
func blocks(_ nums: [Int], _ times: [(String, String)]) -> String {
    zip(nums, times).enumerated().map { (k, p) in "\(p.0)\n\(p.1.0) --> \(p.1.1)\n\(["A", "B", "C", "D"][k])\n" }.joined(separator: "\n")
}
func load(_ text: String) -> SubtitleTrack.Track? {
    let p = NSTemporaryDirectory() + "in2-72-\(UUID().uuidString).srt"
    try? text.write(toFile: p, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(atPath: p) }
    return try? SubtitleTrack.load(path: p)
}
func idx(_ t: SubtitleTrack.Track?) -> [Int] { t?.cues.map { $0.index } ?? [] }
/// One controller + one output, sampled at the given clocks; each entry is the compact event list at that clock.
func run(_ track: SubtitleTrack.Track, _ clocks: [Double]) -> [[String]] {
    var ctl = SubtitleController(); ctl.selectPrimary(track)
    var out = SubtitleCueOutput(session: 1)
    return clocks.map { t in
        out.sample(session: 1, clock: t, controller: ctl).map { e -> String in
            switch e { case .appeared(_, let id, let cue): return "appeared(\(id.cueIndex),\(cue.lines.joined()))"; case .disappeared(_, let id): return "disappeared(\(id.cueIndex))" }
        }
    }
}
let t1 = ("00:00:01,000", "00:00:02,000"), t2 = ("00:00:05,000", "00:00:06,000")
// (a) the 1ns-101 trace: two blocks both numbered 7
let rep = load(blocks([7, 7], [t1, t2]))
check("in2-72 (c1) two blocks both numbered 7 parse as indices [1, 2]", idx(rep) == [1, 2])
let ev = rep.map { run($0, [1.5, 5.5, 7.0]) }
check("in2-72 (c2) trace at 1.5: A appears as cue 1", ev?[0] == ["appeared(1,A)"])
check("in2-72 (c3) trace at 5.5: A leaves and B appears as cue 2 (before: nothing, B never appeared)", ev?[1] == ["disappeared(1)", "appeared(2,B)"])
check("in2-72 (c4) trace at 7.0: B leaves", ev?[2] == ["disappeared(2)"])
// out of order
let ooo = load(blocks([3, 1, 2], [t1, t2, ("00:00:09,000", "00:00:10,000")]))
check("in2-72 (o1) numbered 3, 1, 2 in time order: indices [1, 2, 3]", idx(ooo) == [1, 2, 3])
check("in2-72 (o2) numbered 3, 1, 2: schedule reports no issue, three transitions pair up", { guard let t = ooo else { return false }; return SubtitleSchedule(cues: t.cues).issues.isEmpty && run(t, [1.5, 5.5, 9.5]) == [["appeared(1,A)"], ["disappeared(1)", "appeared(2,B)"], ["disappeared(2)", "appeared(3,C)"]] }())
let ooTime = load(blocks([1, 2], [t2, t1]))
check("in2-72 (o3) cues out of TIME order keep file order, indices [1, 2], schedule reports outOfOrder(2)", idx(ooTime) == [1, 2] && ooTime.map { SubtitleSchedule(cues: $0.cues).issues == [.outOfOrder(index: 2)] } == true)
// overlapping repeat
let ov = load(blocks([7, 7], [("00:00:01,000", "00:00:04,000"), ("00:00:03,000", "00:00:06,000")]))
check("in2-72 (v1) overlapping blocks both numbered 7: indices [1, 2], one overlap issue (2 over 1)", idx(ov) == [1, 2] && ov.map { SubtitleSchedule(cues: $0.cues).issues == [.overlap(index: 2, previous: 1)] } == true)
check("in2-72 (v2) overlapping repeat: A at 1.5, B replaces A at 3.5 (later start wins), B leaves at 6.5", ov.map { run($0, [1.5, 3.5, 6.5]) } == [["appeared(1,A)"], ["disappeared(1)", "appeared(2,B)"], ["disappeared(2)"]])
// normal file and renumbering
let normal = load(blocks([1, 2, 3], [t1, t2, ("00:00:09,000", "00:00:10,000")]))
check("in2-72 (n1) normal file numbered 1..3: indices [1, 2, 3] (no change)", idx(normal) == [1, 2, 3])
check("in2-72 (n2) normal file: times and lines unchanged", normal?.cues.map { "\($0.startSeconds)-\($0.endSeconds)\($0.lines)" } == ["1.0-2.0[\"A\"]", "5.0-6.0[\"B\"]", "9.0-10.0[\"C\"]"])
let five = load(blocks([5, 6, 7], [t1, t2, ("00:00:09,000", "00:00:10,000")]))
check("in2-72 (n3) CHANGED: file numbered 5, 6, 7: indices become [1, 2, 3]", idx(five) == [1, 2, 3])
check("in2-72 (n4) file numbered 5, 6, 7 gives the same cues as 1, 2, 3, so the same plan contentID (CHANGED: before the ids differed)", { guard let a = five, let b = normal else { return false }
    func cid(_ t: SubtitleTrack.Track) -> UInt64 { SubtitlePlanContentID.compute(cues: t.cues, styles: [], playResX: nil, playResY: nil, unsupportedOverrides: [], skippedStyles: []) }
    return cid(a) == cid(b) }())
check("in2-72 (n5) a huge file number (up to Int.max) is accepted and replaced by the counter", idx(load(blocks([Int.max], [t1]))) == [1])
check("in2-72 (n6) a non-numeric number line is still refused (badIndex)", { do { _ = try SRTParser.parse("x\n00:00:01,000 --> 00:00:02,000\nA\n"); return false } catch let e as SRTParser.ParseError { return e == .badIndex(line: 1) } catch { return false } }())
check("in2-72 (n7) '0' is still refused (badIndex, the number must be positive)", { do { _ = try SRTParser.parse("0\n00:00:01,000 --> 00:00:02,000\nA\n"); return false } catch let e as SRTParser.ParseError { return e == .badIndex(line: 1) } catch { return false } }())
check("in2-72 (n8) R7 still applies: number + timing inside text is refused", { do { _ = try SRTParser.parse("1\n00:00:01,000 --> 00:00:02,000\nA\n2\n00:00:03,000 --> 00:00:04,000\nB\n"); return false } catch let e as SRTParser.ParseError { return e == .missingBlockSeparator(line: 4) } catch { return false } }())
check("in2-72 (n9) the file's number is kept nowhere else: SubtitleCue has only index, start, end, lines, styleName", Mirror(reflecting: SubtitleCue(index: 1, startSeconds: 0, endSeconds: 1, lines: ["x"])).children.compactMap { $0.label } == ["index", "startSeconds", "endSeconds", "lines", "styleName"])
check("in2-72 (n10) CRLF and BOM files count the same way: [1, 2]", ((try? SRTParser.parse("\u{FEFF}" + blocks([7, 7], [t1, t2]).replacingOccurrences(of: "\n", with: "\r\n")))?.map { $0.index }) == [1, 2])
check("in2-72 (p1) a repeated file number gives no duplicateCueIndices finding in SubtitlePlan", { guard let t = rep else { return false }; return SubtitlePlan(track: t, revision: SubtitlePlanRevision(contentID: 1, generation: 1)).findings.isEmpty }())
print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
