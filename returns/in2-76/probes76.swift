import Foundation
import GorAVSubtitles
// in2-76: defect hunt on SubtitlePlan, SubtitleTrack.load, SubtitleController, over the fixed parser stack (in2-69/72/74 SRT, in2-70 ASS).
// Output rows: "ID | what | result". Timing rows start with "T|" and are excluded from the Swift 6 vs 5 comparison.
let args = CommandLine.arguments
func row(_ id: String, _ what: String, _ out: String) { print("\(id) | \(what) | \(out)") }
func tm(_ id: String, _ what: String, _ f: () -> String) { let t = Date(); let r = f(); print(String(format: "T|%@ | %@ | %@ | %.3fs", id, what, r, Date().timeIntervalSince(t))) }
func C(_ i: Int, _ s: Double, _ e: Double, _ l: [String] = ["x"], _ st: String? = nil) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: l, styleName: st) }
func T(_ cues: [SubtitleCue], styles: [ASSParser.Style] = [], fmt: String = "srt", px: Int? = nil, py: Int? = nil) -> SubtitleTrack.Track {
    SubtitleTrack.Track(format: fmt, cues: cues, styles: styles, unsupportedOverrides: [], skippedStyles: [], playResX: px, playResY: py) }
func cid(_ t: SubtitleTrack.Track) -> UInt64 { SubtitlePlanContentID.compute(cues: t.cues, styles: t.styles, playResX: t.playResX, playResY: t.playResY, unsupportedOverrides: t.unsupportedOverrides, skippedStyles: t.skippedStyles) }
func hx(_ v: UInt64) -> String { String(v, radix: 16) }
func plan(_ t: SubtitleTrack.Track, gen: UInt64 = 1) -> SubtitlePlan { SubtitlePlan(track: t, revision: SubtitlePlanRevision(contentID: cid(t), generation: gen)) }
func ov(_ a: OverlayAnswer) -> String {
    switch a { case .empty: return "empty"
    case .hdrUnsupported: return "hdr"
    case .cue(let c, let s, _): return "cue#\(c.index) \(c.startSeconds)-\(c.endSeconds) supp=\(s)" } }
func ac(_ c: SubtitleCue?) -> String { c.map { "#\($0.index)" } ?? "nil" }
let nan = Double.nan, inf = Double.infinity
if args.count > 2 && args[1] == "ovl" {
    let n = Int(args[2])!
    let cues = (0..<n).map { C($0 + 1, 0, 100) }
    tm("B07", "SubtitleSchedule(cues:) n=\(n) ALL cues overlapping (issues array is n*(n-1)/2)") { "issues=\(SubtitleSchedule(cues: cues).issues.count)" }
    exit(0)
}

if args.count > 1 && args[1] == "big" {
    let n = Int(args[2])!
    let cues = (0..<n).map { C($0 + 1, Double($0), Double($0) + 0.5) }
    let t = T(cues)
    tm("B01", "SubtitleSchedule(cues:) n=\(n) disjoint cues") { "issues=\(SubtitleSchedule(cues: cues).issues.count)" }
    tm("B02", "SubtitlePlan(track:) n=\(n)") { "findings=\(plan(t).findings.count)" }
    tm("B03", "SubtitlePlanContentID n=\(n)") { hx(cid(t)) }
    tm("B04", "controller.selectPrimary n=\(n)") { var c = SubtitleController(); c.selectPrimary(t); return ac(c.activeCue(at: Double(n / 2) + 0.1, slot: .primary)) }
    let p = plan(t)
    tm("B05", "overlay x1000 at mid n=\(n)") { var k = 0; for i in 0..<1000 { if case .cue = p.overlay(at: Double(n / 2 + i % 3) + 0.1, surfaceIsHDR: false) { k += 1 } }; return "hits=\(k)" }
    var c = SubtitleController(); c.selectPrimary(t)
    tm("B06", "controller.activeCue x1000 at mid n=\(n)") { var k = 0; for i in 0..<1000 { if c.activeCue(at: Double(n / 2 + i % 3) + 0.1, slot: .primary) != nil { k += 1 } }; return "hits=\(k)" }
    exit(0)
}

// ---------- SubtitlePlan: plan building, content id ----------
row("P01", "empty track plan", { let p = plan(T([])); return "findings=\(p.findings) eff=\(p.effectivePlayResX)x\(p.effectivePlayResY) usedDefault=\(p.usedDefaultPlayRes) ov=\(ov(p.overlay(at: 0, surfaceIsHDR: false)))" }())
row("P02", "plan built twice from same track: id and equality", { let t = T([C(1, 1, 2)]); let a = plan(t, gen: 1), b = plan(t, gen: 1), c = plan(t, gen: 2); return "id==\(cid(t) == cid(t)) planEq=\(a == b) planEqNewGen=\(a == c) echo=\(c.presenterEchoRevision)" }())
row("P03", "producer: makePlan twice", { let pr = SubtitlePlanProducer(track: T([C(1, 1, 2)])); let a = try! pr.makePlan(), b = try! pr.makePlan(); return "gen \(a.planRevision.generation),\(b.planRevision.generation) sameContent=\(a.planRevision.contentID == b.planRevision.contentID)" }())
row("P04", "producer: seeded UInt64.max", { let pr = SubtitlePlanProducer(track: T([]), startingGeneration: .max); do { _ = try pr.makePlan(); return "issued" } catch { return "\(error) last=\(pr.lastGeneration)" } }())
row("P05", "producer: seeded max-1 then 2 makePlan", { let pr = SubtitlePlanProducer(track: T([]), startingGeneration: .max - 1); var o: [String] = []; for _ in 0..<2 { do { o.append(String(try pr.makePlan().planRevision.generation)) } catch { o.append("\(error)") } }; return o.joined(separator: " ") }())
row("P06", "producer.updateTrack when generation is exhausted: throws, but is the held track replaced anyway? (Mirror read of the private field)", { func held(_ p: SubtitlePlanProducer) -> Int { let m = Mirror(reflecting: p); for c in m.children where c.label == "track" { return (c.value as! SubtitleTrack.Track).cues.first?.index ?? -1 }; return -2 }
    let pr = SubtitlePlanProducer(track: T([C(1, 1, 2)]), startingGeneration: .max); let before = held(pr); var r = ""; do { _ = try pr.updateTrack(T([C(9, 9, 10)])) } catch { r = "\(error)" }
    return "\(r) heldCueIndexBefore=\(before) after=\(held(pr)) lastGeneration=\(pr.lastGeneration)" }())
row("P07", "A->B->A same contentID new generation", { let a = T([C(1, 1, 2, ["A"])]), b = T([C(1, 1, 2, ["B"])]); let pr = SubtitlePlanProducer(track: a); let p1 = try! pr.makePlan(), p2 = try! pr.updateTrack(b), p3 = try! pr.updateTrack(a); return "ids \(p1.planRevision.contentID == p3.planRevision.contentID) \(p1.planRevision.contentID == p2.planRevision.contentID) gens \(p1.planRevision.generation),\(p2.planRevision.generation),\(p3.planRevision.generation)" }())
row("P08", "contentID: lines [\"ab\"] vs [\"a\",\"b\"]", "\(cid(T([C(1, 1, 2, ["ab"])])) == cid(T([C(1, 1, 2, ["a", "b"])])))")
row("P09", "contentID: lines [] vs [\"\"]", "\(cid(T([C(1, 1, 2, [])])) == cid(T([C(1, 1, 2, [""])])))")
row("P10", "contentID: styleName nil vs \"\"", "\(cid(T([C(1, 1, 2, ["x"], nil)])) == cid(T([C(1, 1, 2, ["x"], "")])))")
row("P11", "contentID: format srt vs ass, same cues", "\(cid(T([C(1, 1, 2)], fmt: "srt")) == cid(T([C(1, 1, 2)], fmt: "ass")))  (format is not hashed; plan equality of the two: \(plan(T([C(1, 1, 2)], fmt: "srt")) == plan(T([C(1, 1, 2)], fmt: "ass"))))")
row("P12", "contentID: cue time 0.0004 vs 0.0 (sub-ms)", "\(cid(T([C(1, 0.0004, 2)])) == cid(T([C(1, 0, 2)])))  (documented ms resolution)")
row("P13", "contentID: -0.0 vs 0.0", "\(cid(T([C(1, -0.0, 2)])) == cid(T([C(1, 0.0, 2)])))")
row("P14", "contentID: NaN vs inf vs -inf vs 1e300 start", { let v = [nan, inf, -inf, 1e300, -1e300].map { cid(T([C(1, $0, 2)])) }; return "distinct=\(Set(v).count)/5" }())
row("P15", "contentID: two different NaN payloads", "\(cid(T([C(1, Double(bitPattern: 0x7ff8000000000001), 2)])) == cid(T([C(1, Double(bitPattern: 0x7ff8000000000002), 2)])))")
row("P16", "contentID: Int.max / Int.min index", { let v = [Int.max, Int.min, 0, -1].map { cid(T([C($0, 1, 2)])) }; return "distinct=\(Set(v).count)/4" }())
// style table has no count prefix, lines have no count prefix: construct a collision
row("P17", "contentID collision: lines [] + 1 empty style vs 4 empty lines? (no count prefix on lines or styles)", { let z = ASSParser.Style(name: "", fontName: "", fontSize: 0, primaryColourARGB: 0)
    let a = T([C(1, 1, 2, [])], styles: [z]); let b = T([C(1, 1, 2, ["", "", "", ""])]); return "equalIDs=\(cid(a) == cid(b)) a=\(hx(cid(a))) b=\(hx(cid(b)))" }())
row("P18", "contentID collision: feedMs marker+bits (start 1e16+ seconds) vs two representable-ms feeds (doc claims the pair can never coincide)", { let base = (1e16 as Double).bitPattern
    for j in 0..<400_000 { let x = Double(bitPattern: base + UInt64(j) << 10); let N = Int64(bitPattern: x.bitPattern); let target = Double(N); var s = (target / 1000).nextDown
        for _ in 0..<8 { if (s * 1000).rounded() == target { let a = T([C(1, x, 0, [])]), b = T([C(1, -0.001, s, [""])]); return "equalIDs=\(cid(a) == cid(b)) a=\(hx(cid(a))) b=\(hx(cid(b))) cueA start=\(x) end=0 lines=[] ; cueB start=-0.001 end=\(s) lines=[\"\"]" }; s = s.nextUp } }
    return "no pair found in range (probe not constructible)" }())
row("P19", "contentID: PlayRes nil vs 0 vs Int.min", { let v = [nil, 0, Int.min].map { cid(T([C(1, 1, 2)], px: $0, py: nil)) }; return "distinct=\(Set(v).count)/3" }())
row("P20", "contentID: style fontSize 0.0 vs -0.0 vs NaN", { func s(_ f: Double) -> UInt64 { cid(T([], styles: [ASSParser.Style(name: "a", fontName: "b", fontSize: f, primaryColourARGB: 1)])) }; return "0/-0 equal=\(s(0) == s(-0.0)) nan!=0=\(s(nan) != s(0))" }())
row("P21", "plan findings: duplicate indices, three cues", { let p = plan(T([C(1, 1, 2), C(1, 3, 4), C(2, 5, 6), C(2, 7, 8), C(3, 9, 10)])); return "\(p.findings)" }())
row("P22", "plan findings: Int.min/Int.max duplicate", "\(plan(T([C(Int.min, 1, 2), C(Int.min, 3, 4), C(Int.max, 5, 6), C(Int.max, 7, 8)])).findings)")
row("P23", "overlay: duplicate index winner/non-winner share index", { let p = plan(T([C(1, 1, 5, ["a"]), C(1, 2, 6, ["b"])])); return ov(p.overlay(at: 3, surfaceIsHDR: false)) + " (documented: non-winner not listed)" }())
row("P24", "overlay: duplicate index, third cue distinct", { let p = plan(T([C(1, 1, 5), C(1, 2, 6), C(2, 0, 9)])); return ov(p.overlay(at: 3, surfaceIsHDR: false)) }())
row("P25", "overlay: equal start tie, track order", { let p = plan(T([C(1, 1, 5, ["first"]), C(2, 1, 5, ["second"])])); return ov(p.overlay(at: 2, surfaceIsHDR: false)) }())
row("P26", "overlay: half-open edges 1.0 / 2.0", { let p = plan(T([C(1, 1, 2)])); return "\(ov(p.overlay(at: 1, surfaceIsHDR: false))) | \(ov(p.overlay(at: 2, surfaceIsHDR: false))) | \(ov(p.overlay(at: 1.9999999, surfaceIsHDR: false)))" }())
row("P27", "overlay: reversed cue (start>end), zero-length", { let p = plan(T([C(1, 5, 2), C(2, 3, 3)])); return "\(ov(p.overlay(at: 3, surfaceIsHDR: false))) | \(ov(p.overlay(at: 4, surfaceIsHDR: false)))" }())
row("P28", "overlay: query NaN / +inf / -inf", { let p = plan(T([C(1, -inf, inf)])); return "\(ov(p.overlay(at: nan, surfaceIsHDR: false))) | \(ov(p.overlay(at: inf, surfaceIsHDR: false))) | \(ov(p.overlay(at: -inf, surfaceIsHDR: false)))" }())
row("P29", "overlay: cue with NaN start or NaN end", { let p = plan(T([C(1, nan, 5), C(2, 1, nan)])); return ov(p.overlay(at: 2, surfaceIsHDR: false)) }())
row("P30", "overlay: HDR true with empty track", ov(plan(T([])).overlay(at: 1, surfaceIsHDR: true)))
row("P31", "overlay: -0.0 query on [0,1)", ov(plan(T([C(1, 0, 1)])).overlay(at: -0.0, surfaceIsHDR: false)))
row("P32", "overlay: nested cues (outer 0-10, inner 3-4), at 3.5 and 5", { let p = plan(T([C(1, 0, 10), C(2, 3, 4)])); return "\(ov(p.overlay(at: 3.5, surfaceIsHDR: false))) | \(ov(p.overlay(at: 5, surfaceIsHDR: false)))" }())
row("P33", "overlay: 50 cues all covering pts, suppressed list sorted", { var cs: [SubtitleCue] = []; for i in 0..<50 { cs.append(C(50 - i, Double(i), 100)) }; return ov(plan(T(cs)).overlay(at: 60, surfaceIsHDR: false)).prefix(80) + "" }())
row("P34", "PlayRes: one axis nil", { let p = plan(T([], px: 1920, py: nil)); return "eff=\(p.effectivePlayResX)x\(p.effectivePlayResY) used=\(p.usedDefaultPlayRes)" }())
row("P35", "PlayRes: 0 and negative", { let p = plan(T([], px: 0, py: -5)); return "eff=\(p.effectivePlayResX)x\(p.effectivePlayResY) used=\(p.usedDefaultPlayRes)" }())
// ---------- schedule issues (used by plan and controller) ----------
row("S01", "schedule issues: reversed order", "\(SubtitleSchedule(cues: [C(1, 9, 10), C(2, 1, 2)]).issues)")
row("S02", "schedule issues: NaN times", "\(SubtitleSchedule(cues: [C(1, nan, nan), C(2, 1, 2), C(3, nan, 5)]).issues)")
row("S03", "schedule issues: inverted cue overlapping", "\(SubtitleSchedule(cues: [C(1, 1, 5), C(2, 4, 2)]).issues)")
row("S04", "schedule issues: infinite cue", "\(SubtitleSchedule(cues: [C(1, -inf, inf), C(2, 1, 2)]).issues)")
row("S05", "schedule.activeCue equal start tie", ac(SubtitleSchedule(cues: [C(1, 1, 5), C(2, 1, 5)]).activeCue(at: 2)))
row("S06", "schedule.activeCue NaN query", ac(SubtitleSchedule(cues: [C(1, 1, 5)]).activeCue(at: nan)))
// ---------- plan vs schedule winner agreement, 3000 random sets ----------
struct R { var s: UInt64; mutating func n() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s >> 33 } }
row("A01", "differential: plan.overlay winner == schedule.activeCue, 3000 random sets, 20 queries each (unique indices)", { var r = R(s: 76); var bad = 0, total = 0
    for _ in 0..<3000 { let n = Int(r.n() % 8); var cs: [SubtitleCue] = []
        for i in 0..<n { let s = Double(r.n() % 12), d = Double(Int(r.n() % 8) - 1); cs.append(C(i + 1, s, s + d)) }
        let p = plan(T(cs)); let sc = SubtitleSchedule(cues: cs)
        for q in 0..<20 { let t = Double(q) * 0.7 - 1; total += 1
            let a: Int? = { if case .cue(let c, _, _) = p.overlay(at: t, surfaceIsHDR: false) { return c.index }; return nil }()
            if a != sc.activeCue(at: t)?.index { bad += 1 } } }
    return "mismatches=\(bad)/\(total)" }())
row("A02", "differential: suppressed list == covering minus winner (unique indices)", { var r = R(s: 77); var bad = 0
    for _ in 0..<3000 { let n = Int(r.n() % 8); var cs: [SubtitleCue] = []
        for i in 0..<n { let s = Double(r.n() % 12); cs.append(C(i + 1, s, s + Double(r.n() % 6))) }
        let p = plan(T(cs)); for q in 0..<12 { let t = Double(q)
            let cov = cs.filter { $0.contains(seconds: t) }
            if case .cue(let w, let sup, _) = p.overlay(at: t, surfaceIsHDR: false) { if sup != cov.map { $0.index }.filter { $0 != w.index }.sorted() { bad += 1 } } else if !cov.isEmpty { bad += 1 } } }
    return "bad=\(bad)" }())
// ---------- SubtitleTrack.load ----------
let dir = NSTemporaryDirectory() + "in2-76-\(getpid())/"
try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
func wr(_ name: String, _ d: Data) -> String { let p = dir + name; FileManager.default.createFile(atPath: p, contents: d); return p }
func ld(_ p: String) -> String { do { let t = try SubtitleTrack.load(path: p); return "OK fmt=\(t.format) cues=\(t.cues.count) idx=\(t.cues.prefix(4).map { $0.index}) styles=\(t.styles.count) res=\(String(describing: t.playResX))x\(String(describing: t.playResY))" } catch { return "ERR \(error)".replacingOccurrences(of: dir, with: "<tmp>/") } }
let srtOK = "1\n00:00:01,000 --> 00:00:02,000\nHi\n\n2\n00:00:03,000 --> 00:00:04,000\nBye\n"
row("L01", "load: plain .srt", ld(wr("a.srt", Data(srtOK.utf8))))
row("L02", "load: upper-case .SRT", ld(wr("b.SRT", Data(srtOK.utf8))))
row("L03", "load: .ssa normalizes to ass", ld(wr("c.ssa", Data("[Script Info]\n\n[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,Hi\n".utf8))))
row("L04", "load: .vtt (VTTParser exists in module)", ld(wr("d.vtt", Data("WEBVTT\n\n00:01.000 --> 00:02.000\nHi\n".utf8))))
row("L05", "load: no extension", ld(wr("e", Data(srtOK.utf8))))
row("L06", "load: hidden file named .srt", ld(wr(".srt", Data(srtOK.utf8))))
row("L07", "load: double extension a.srt.txt", ld(wr("f.srt.txt", Data(srtOK.utf8))))
row("L08", "load: missing file", ld(dir + "nope.srt"))
row("L09", "load: directory named x.srt", { try? FileManager.default.createDirectory(atPath: dir + "x.srt", withIntermediateDirectories: true); return ld(dir + "x.srt") }())
row("L10", "load: empty .srt file", ld(wr("g.srt", Data())))
row("L11", "load: empty .ass file", ld(wr("h.ass", Data())))
row("L12", "load: UTF-8 BOM .srt", ld(wr("i.srt", Data([0xEF, 0xBB, 0xBF]) + Data(srtOK.utf8))))
row("L13", "load: UTF-16LE with BOM .srt (Windows Notepad Unicode)", ld(wr("j.srt", Data([0xFF, 0xFE]) + srtOK.data(using: .utf16LittleEndian)!)))
row("L14", "load: Windows-1254 Turkish text (byte 0xFD) .srt", ld(wr("k.srt", Data("1\n00:00:01,000 --> 00:00:02,000\nH".utf8) + Data([0xFD]) + Data("\n".utf8))))
row("L15", "load: invalid UTF-8 lone 0xFF .srt", ld(wr("l.srt", Data([0xFF, 0x0A]))))
row("L16", "load: NUL bytes in srt text", ld(wr("m.srt", Data("1\n00:00:01,000 --> 00:00:02,000\nA\u{0}B\n".utf8))))
row("L17", "load: path with trailing slash a.srt/", ld(dir + "a.srt/"))
row("L18", "load: empty path", ld(""))
row("L19", "load: path with NUL char", ld(dir + "a\u{0}.srt"))
row("L20", "load: symlink to .srt", { try? FileManager.default.removeItem(atPath: dir + "ln.srt"); try? FileManager.default.createSymbolicLink(atPath: dir + "ln.srt", withDestinationPath: dir + "a.srt"); return ld(dir + "ln.srt") }())
row("L21", "load: symlink loop", { try? FileManager.default.createSymbolicLink(atPath: dir + "loop.srt", withDestinationPath: dir + "loop.srt"); return ld(dir + "loop.srt") }())
row("L22", "load: srt with cue numbers 5,6 (counter renumber)", ld(wr("n.srt", Data("5\n00:00:01,000 --> 00:00:02,000\nA\n\n6\n00:00:03,000 --> 00:00:04,000\nB\n".utf8))))
row("L23", "load: srt reversed time order, extreme hours", ld(wr("o.srt", Data("1\n99999999:00:01,000 --> 99999999:00:02,000\nA\n".utf8))))
row("L24", "load: .ass 3 Dialogue + duplicate times then plan findings", { let p = wr("q.ass", Data("[Script Info]\nPlayResX: 640\nPlayResY: 480\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,20,&H00FFFFFF\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:03.00,Default,,0,0,0,,A\nDialogue: 0,0:00:01.00,0:00:03.00,Default,,0,0,0,,B\nDialogue: 0,0:00:02.00,0:00:04.00,Default,,0,0,0,,C\n".utf8)); let t = try! SubtitleTrack.load(path: p); let pl = plan(t); return "\(ld(p)) findings=\(pl.findings) \(ov(pl.overlay(at: 2.5, surfaceIsHDR: false)))" }())
row("L25", "load twice: same file same contentID", { let p = dir + "a.srt"; return "\(cid(try! SubtitleTrack.load(path: p)) == cid(try! SubtitleTrack.load(path: p)))" }())
row("L26", "load: SRT and equivalent ASS give same contentID?", { let s = try! SubtitleTrack.load(path: dir + "a.srt"); let a = try! SubtitleTrack.load(path: wr("r.ass", Data("[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,Hi\nDialogue: 0:00:03.00,0:00:04.00,Bye\n".utf8))); return "equal=\(cid(s) == cid(a)) srtFmt=\(s.format) assFmt=\(a.format)" }())
// ---------- SubtitleController ----------
let tA = T([C(1, 1, 3, ["A1"]), C(2, 5, 7, ["A2"])]), tB = T([C(1, 2, 4, ["B1"]), C(2, 6, 8, ["B2"])])
row("C01", "controller: fresh, no tracks", { let c = SubtitleController(); return "\(ac(c.activeCue(at: 1, slot: .primary))) \(String(describing: c.activeCueIdentity(at: 1, slot: .primary)))" }())
row("C02", "controller: selectPrimary empty track", { var c = SubtitleController(); c.selectPrimary(T([])); return "\(ac(c.activeCue(at: 1, slot: .primary))) id=\(String(describing: c.activeCueIdentity(at: 1, slot: .primary)))" }())
row("C03", "controller: switch A to B keeps delay, restores visibility", { var c = SubtitleController(); c.selectPrimary(tA); c.setDelay(1, slot: .primary); c.setVisible(false, slot: .primary); c.selectPrimary(tB); return "delay=\(c.primaryDelay) vis=\(c.primaryVisible) at3.5=\(ac(c.activeCue(at: 3.5, slot: .primary)))" }())
row("C04", "controller: identity changes on track switch, same cue index", { var c = SubtitleController(); c.selectPrimary(tA); let a = c.activeCueIdentity(at: 2, slot: .primary); c.selectPrimary(tB); let b = c.activeCueIdentity(at: 2.5, slot: .primary); return "\(a!.cueIndex)==\(b!.cueIndex) contentIDsDiffer=\(a!.trackContentID != b!.trackContentID)" }())
row("C05", "controller: same track in both slots, equal identity", { var c = SubtitleController(); c.selectPrimary(tA); c.selectSecondary(tA); return "\(c.activeCueIdentity(at: 2, slot: .primary) == c.activeCueIdentity(at: 2, slot: .secondary))" }())
row("C06", "controller: reset keeps primary, drops secondary, zeroes delay; primary id kept", { var c = SubtitleController(); c.selectPrimary(tA); c.selectSecondary(tB); c.setDelay(2, slot: .primary); c.setDelay(2, slot: .secondary); c.reset(); return "prim=\(ac(c.activeCue(at: 2, slot: .primary))) sec=\(ac(c.activeCue(at: 2.5, slot: .secondary))) delays=\(c.primaryDelay),\(c.secondaryDelay) secTrackNil=\(c.secondary == nil) idKept=\(c.activeCueIdentity(at: 2, slot: .primary) != nil)" }())
row("C07", "controller: setDelay NaN / inf silently ignored", { var c = SubtitleController(); c.setDelay(1, slot: .primary); c.setDelay(nan, slot: .primary); c.setDelay(inf, slot: .primary); c.setDelay(-inf, slot: .primary); return "delay=\(c.primaryDelay) (no signal of refusal)" }())
row("C08", "controller: huge finite delay 1e308 and query -1e308", { var c = SubtitleController(); c.selectPrimary(T([C(1, -inf, inf)])); c.setDelay(1e308, slot: .primary); return "\(ac(c.activeCue(at: -1e308, slot: .primary))) \(ac(c.activeCue(at: 0, slot: .primary)))" }())
row("C09", "controller: delay 2, boundaries", { var c = SubtitleController(); c.selectPrimary(T([C(1, 1, 2)])); c.setDelay(2, slot: .primary); return "t3=\(ac(c.activeCue(at: 3, slot: .primary))) t4=\(ac(c.activeCue(at: 4, slot: .primary))) t2.99=\(ac(c.activeCue(at: 2.99, slot: .primary)))" }())
row("C10", "controller: query NaN / inf", { var c = SubtitleController(); c.selectPrimary(T([C(1, -inf, inf)])); return "\(ac(c.activeCue(at: nan, slot: .primary))) \(ac(c.activeCue(at: inf, slot: .primary))) \(ac(c.activeCue(at: -inf, slot: .primary)))" }())
row("C11", "controller: duplicate indices give identical identity for two cues", { var c = SubtitleController(); c.selectPrimary(T([C(7, 1, 2, ["a"]), C(7, 3, 4, ["b"])])); return "\(c.activeCueIdentity(at: 1.5, slot: .primary) == c.activeCueIdentity(at: 3.5, slot: .primary))" }())
row("C12", "controller: hidden slot has no cue and no identity", { var c = SubtitleController(); c.selectPrimary(tA); c.setVisible(false, slot: .primary); return "\(ac(c.activeCue(at: 2, slot: .primary))) \(String(describing: c.activeCueIdentity(at: 2, slot: .primary)))" }())
row("C13", "controller: setVisible on an empty slot then select", { var c = SubtitleController(); c.setVisible(false, slot: .secondary); c.selectSecondary(tA); return "vis=\(c.secondaryVisible) cue=\(ac(c.activeCue(at: 2, slot: .secondary)))" }())
row("C14", "controller: Equatable after identical operations", { var a = SubtitleController(), b = SubtitleController(); a.selectPrimary(tA); b.selectPrimary(tA); return "\(a == b)" }())
row("C15", "controller: Equatable after reset on one", { var a = SubtitleController(), b = SubtitleController(); a.selectPrimary(tA); b.selectPrimary(tA); b.selectSecondary(tB); b.reset(); return "\(a == b)" }())
row("C16", "controller: 1000 track switches, identity of last", { var c = SubtitleController(); for i in 0..<1000 { c.selectPrimary(i % 2 == 0 ? tA : tB) }; return "\(c.activeCueIdentity(at: 2.5, slot: .primary)!.cueIndex) id==cid(tB)=\(c.activeCueIdentity(at: 2.5, slot: .primary)!.trackContentID == cid(tB))" }())
row("C17", "controller: plan.overlay vs controller on same track (10 queries)", { var c = SubtitleController(); let t = T([C(1, 0, 5), C(2, 2, 3), C(3, 2, 6)]); c.selectPrimary(t); let p = plan(t); var bad = 0
    for q in 0..<30 { let x = Double(q) * 0.25; let a: Int? = { if case .cue(let w, _, _) = p.overlay(at: x, surfaceIsHDR: false) { return w.index }; return nil }(); if a != c.activeCue(at: x, slot: .primary)?.index { bad += 1 } }; return "mismatch=\(bad)" }())
row("C18", "controller: contentID of controller equals plan contentID", { var c = SubtitleController(); c.selectPrimary(tA); return "\(c.activeCueIdentity(at: 2, slot: .primary)!.trackContentID == cid(tA))" }())
row("C19", "controller: parsed SRT with cue numbers 5,6 then identity indices (counter)", { var c = SubtitleController(); c.selectPrimary(try! SubtitleTrack.load(path: dir + "n.srt")); return "\(c.activeCueIdentity(at: 1.5, slot: .primary)!.cueIndex),\(c.activeCueIdentity(at: 3.5, slot: .primary)!.cueIndex)" }())
row("C20", "controller: cue text with NUL/long line, identity stable", { var c = SubtitleController(); c.selectPrimary(T([C(1, 1, 2, ["a\u{0}b", String(repeating: "z", count: 100_000)])])); return "\(c.activeCueIdentity(at: 1.5, slot: .primary) != nil)" }())
// 5-second class timings in the small range (the big sizes run in separate processes)
tm("T01", "schedule n=3000 overlapping all", { let cs = (0..<3000).map { C($0 + 1, 0, 100) }; return "issues=\(SubtitleSchedule(cues: cs).issues.count)" })
tm("T02", "plan overlay with 3000 covering cues x200", { let cs = (0..<3000).map { C($0 + 1, Double($0), 5000) }; let p = plan(T(cs)); var k = 0; for _ in 0..<200 { if case .cue(_, let s, _) = p.overlay(at: 4000, surfaceIsHDR: false) { k += s.count }; }; return "supp=\(k / 200)" })
tm("T03", "contentID of 1 cue with 10 MB line", { hx(cid(T([C(1, 1, 2, [String(repeating: "q", count: 10_000_000)])]))) })
tm("T04", "Dictionary(grouping) duplicate check, 200000 distinct indices (plan init, schedule excluded impossible)", { "skipped: covered by B02" })
try? FileManager.default.removeItem(atPath: dir)
