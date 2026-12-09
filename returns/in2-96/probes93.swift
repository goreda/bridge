import Foundation
import GorAVSubtitles
// in2-93 probes: readers of SubtitleCue.lines for a cue with no lines (in2-89 hunk 3). Module = snapshots/LATEST + returns/in2-89 after/VTTParser.swift (INPUT). Timing and cue values are INVENTED fixtures.
func row(_ id: String, _ what: String, _ out: String) { print("\(id) | \(what) | \(out)") }
func track(_ cues: [SubtitleCue]) -> SubtitleTrack.Track { SubtitleTrack.Track(format: "vtt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil) }
func cid(_ cues: [SubtitleCue]) -> UInt64 { SubtitlePlanContentID.compute(cues: cues, styles: [], playResX: nil, playResY: nil, unsupportedOverrides: [], skippedStyles: []) }
func C(_ i: Int, _ s: Double, _ e: Double, _ l: [String]) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: l) }
let empty = "WEBVTT\n\n00:00.000 --> 00:01.000\n"
var cues: [SubtitleCue] = []
switch VTTParser.parse(empty) { case .success(let c): cues = c; row("E01", "VTT parse, timing line then end of file (empty payload)", "load ok cues=\(c.count) lines=\(c.first?.lines ?? ["<none>"]) count=\(c.first?.lines.count ?? -1)")
case .failure(let e): row("E01", "VTT parse, empty payload", "refused \(e)") }
switch VTTParser.parse("WEBVTT\n\n00:00.000 --> 00:01.000\n\n00:02.000 --> 00:03.000\nhello\n") { case .success(let c): row("E01b", "empty payload cue followed by a blank line and a text cue", "cues=\(c.count) lines=\(c.map { $0.lines })"); case .failure(let e): row("E01b", "same", "refused \(e)") }
guard let ec = cues.first else { exit(0) }
row("E02", "SubtitleCue.text for lines [] / [\"\"] / [\"a\",\"\"]", "[]->'\(ec.text)' [\"\"]->'\(C(1,0,1,[""]).text)' [a,\"\"]->'\(C(1,0,1,["a",""]).text)'")
let h0 = cid([C(1,0,1,[])]), h1 = cid([C(1,0,1,[""])]), h2 = cid([C(1,0,1,["x"])]), h3 = cid([C(1,0,1,["",""])])
row("E03", "contentID of one cue, lines [] vs [\"\"] vs [\"x\"] vs [\"\",\"\"] (reader: SubtitlePlan.swift:171)", "all four distinct=\(Set([h0,h1,h2,h3]).count == 4) [] vs [\"\"] equal=\(h0 == h1)")
let hc = cid([C(1,0,1,[]), C(2,2,3,["a"])]), hd = cid([C(1,0,1,[]), C(2,2,3,["a"])]); row("E04", "contentID is stable for a track with an empty cue", "stable=\(hc == hd)")
// plan
let p = SubtitlePlan(track: track(cues), revision: SubtitlePlanRevision(contentID: cid(cues), generation: 1))
row("E05", "SubtitlePlan init with one empty cue", "findings=\(p.findings) scheduleIssues=\(p.schedule.issues.count) cues=\(p.schedule.cues.count)")
if case .cue(let c, let sup, _) = p.overlay(at: 0.5, surfaceIsHDR: false) { row("E06", "overlay at 0.5 (inside the empty cue)", "answer=.cue index=\(c.index) lines=\(c.lines) suppressed=\(sup)") } else { row("E06", "overlay at 0.5", "not .cue") }
if case .empty = p.overlay(at: 5, surfaceIsHDR: false) { row("E07", "overlay at 5 (outside)", ".empty") }
// overlay with an earlier text cue covered by a later-starting empty cue
let mix = [C(1, 0, 10, ["visible text"]), C(2, 2, 4, [])]
let pm = SubtitlePlan(track: track(mix), revision: SubtitlePlanRevision(contentID: cid(mix), generation: 1))
if case .cue(let c, let sup, _) = pm.overlay(at: 3, surfaceIsHDR: false) { row("E08", "overlay at 3: text cue 1 (0..10) and empty cue 2 (2..4) both cover", "winner index=\(c.index) lines=\(c.lines) suppressed=\(sup) scheduleIssues=\(pm.schedule.issues)") }
if case .cue(let c, _, _) = pm.overlay(at: 5, surfaceIsHDR: false) { row("E09", "overlay at 5 (empty cue over)", "winner index=\(c.index) lines=\(c.lines)") }
// schedule
let sch = SubtitleSchedule(cues: mix); row("E10", "SubtitleSchedule.activeCue at 3 and 5 for the same cues", "at3=\(sch.activeCue(at: 3).map { "\($0.index) \($0.lines)" } ?? "nil") at5=\(sch.activeCue(at: 5).map { "\($0.index) \($0.lines)" } ?? "nil")")
// controller + output + delivery + consumer
var ctl = SubtitleController(); ctl.selectPrimary(track(cues))
row("E11", "controller activeCue / activeCueIdentity at 0.5", "cue.lines=\(ctl.activeCue(at: 0.5, slot: .primary).map { "\($0.lines)" } ?? "nil") identity=\(ctl.activeCueIdentity(at: 0.5, slot: .primary).map { "idx \($0.cueIndex)" } ?? "nil")")
var prod = SubtitleCueProducer(session: 7); var cons = SubtitleCueConsumer(session: 7)
var out = "no batch"
if let b = prod.sample(session: 7, generation: prod.generation, filmTime: 0.5, controller: ctl) { out = "batch events=\(b.events.count)"; for e in b.events { if case .appeared(_, _, let c) = e { out += " appeared lines=\(c.lines)" } }; out += " consumed=\(cons.consume(b)) primary.cue.lines=\(cons.primary.map { "\($0.cue.lines)" } ?? "nil") text='\(cons.primary?.cue.text ?? "-")'" }
row("E12", "producer.sample at 0.5 then consumer.consume", out)
if let b = prod.sample(session: 7, generation: prod.generation, filmTime: 5, controller: ctl) { _ = cons.consume(b); row("E13", "sample at 5 (after the cue ends)", "disappeared consumed, primary=\(cons.primary == nil ? "nil" : "still set")") } else { row("E13", "sample at 5", "no batch") }
// producer plan
let pp = SubtitlePlanProducer(track: track(cues)); let a = try! pp.makePlan(); let b2 = try! pp.updateTrack(track([C(1,0,1,[""])]))
row("E14", "SubtitlePlanProducer.makePlan then updateTrack to the same cue with lines [\"\"]", "gen \(a.planRevision.generation)->\(b2.planRevision.generation) contentIDChanged=\(a.planRevision.contentID != b2.planRevision.contentID)")
// scale
var big: [SubtitleCue] = []; for i in 0..<20000 { big.append(C(i+1, Double(i), Double(i)+0.5, [])) }
let t = Date(); let hb = cid(big); let sb = SubtitleSchedule(cues: big)
row("E15", "20000 empty cues: contentID + schedule", "issues=\(sb.issues.count) id=\(String(hb, radix: 16)) elapsedUnder1s=\(Date().timeIntervalSince(t) < 1)")
