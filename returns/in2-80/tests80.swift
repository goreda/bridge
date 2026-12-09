import Foundation
import GorAVSubtitles
// in2-80 tests. PASS/FAIL per check; the exit code is the number of FAILs. Run against the module BEFORE and AFTER the patch.
nonisolated(unsafe) var fails = 0
func check(_ id: String, _ what: String, _ ok: Bool) { print("\(ok ? "PASS" : "FAIL") \(id) \(what)"); if !ok { fails += 1 } }
func C(_ i: Int, _ s: Double, _ e: Double, _ l: [String] = ["x"]) -> SubtitleCue { SubtitleCue(index: i, startSeconds: s, endSeconds: e, lines: l, styleName: nil) }
func T(_ cues: [SubtitleCue], px: Int? = nil, py: Int? = nil) -> SubtitleTrack.Track { SubtitleTrack.Track(format: "srt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: px, playResY: py) }
func cid(_ t: SubtitleTrack.Track) -> UInt64 { SubtitlePlanContentID.compute(cues: t.cues, styles: t.styles, playResX: t.playResX, playResY: t.playResY, unsupportedOverrides: t.unsupportedOverrides, skippedStyles: t.skippedStyles) }
func plan(_ t: SubtitleTrack.Track) -> SubtitlePlan { SubtitlePlan(track: t, revision: SubtitlePlanRevision(contentID: cid(t), generation: 1)) }
func held(_ p: SubtitlePlanProducer) -> Int? { for c in Mirror(reflecting: p).children where c.label == "track" { return (c.value as! SubtitleTrack.Track).cues.first?.index }; return nil }
// (a) F4
do { let pr = SubtitlePlanProducer(track: T([C(1, 1, 2)]), startingGeneration: .max); var threw = false
    do { _ = try pr.updateTrack(T([C(9, 9, 10)])) } catch { threw = (error as? SubtitlePlanProducer.RevisionError) == .generationExhausted }
    check("a1", "updateTrack at exhaustion throws generationExhausted", threw)
    check("a2", "updateTrack at exhaustion leaves the held track unchanged (cue index 1)", held(pr) == 1)
    check("a3", "lastGeneration unchanged after the refused update", pr.lastGeneration == .max) }
do { let pr = SubtitlePlanProducer(track: T([C(1, 1, 2)]), startingGeneration: .max - 1); let p = try! pr.updateTrack(T([C(9, 9, 10)]))
    check("a4", "updateTrack with one generation left succeeds: generation max, new track held", p.planRevision.generation == .max && held(pr) == 9)
    var threw = false; do { _ = try pr.updateTrack(T([C(5, 5, 6)])) } catch { threw = true }
    check("a5", "the next update throws and keeps cue index 9", threw && held(pr) == 9) }
do { let pr = SubtitlePlanProducer(track: T([C(1, 1, 2)])); let a = try! pr.makePlan(), b = try! pr.updateTrack(T([C(2, 3, 4)]))
    check("a6", "normal update: generations 1 then 2, contentID differs", a.planRevision.generation == 1 && b.planRevision.generation == 2 && a.planRevision.contentID != b.planRevision.contentID) }
// (b) F5
do { let p = plan(T([], px: 0, py: 0)); check("b1", "PlayRes 0x0: default 384x288, usedDefault true", p.effectivePlayResX == 384 && p.effectivePlayResY == 288 && p.usedDefaultPlayRes) }
do { let p = plan(T([], px: -5, py: -1)); check("b2", "PlayRes negative: default, usedDefault true", p.effectivePlayResX == 384 && p.effectivePlayResY == 288 && p.usedDefaultPlayRes) }
do { let p = plan(T([], px: 1920, py: 0)); check("b3", "mixed 1920x0: X keeps 1920, Y default 288, usedDefault true", p.effectivePlayResX == 1920 && p.effectivePlayResY == 288 && p.usedDefaultPlayRes) }
do { let p = plan(T([], px: 1920, py: 1080)); check("b4", "valid 1920x1080 unchanged, usedDefault false", p.effectivePlayResX == 1920 && p.effectivePlayResY == 1080 && !p.usedDefaultPlayRes) }
do { let p = plan(T([], px: nil, py: nil)); check("b5", "nil PlayRes unchanged: 384x288 usedDefault true", p.effectivePlayResX == 384 && p.effectivePlayResY == 288 && p.usedDefaultPlayRes) }
do { let p = plan(T([], px: 0, py: -5)); check("b6", "raw playResX/Y properties still report the raw values (0, -5)", p.playResX == 0 && p.playResY == -5) }
do { let p = plan(T([], px: 1, py: 1)); check("b7", "PlayRes 1x1 is valid (not default)", p.effectivePlayResX == 1 && !p.usedDefaultPlayRes) }
do { let a = T([C(1, 1, 2)], px: 0, py: 0), b = T([C(1, 1, 2)], px: nil, py: nil); check("b8", "contentID still distinguishes raw PlayRes 0 from nil (identity unchanged)", cid(a) != cid(b)) }
#if SETDELAY_BOOL
// (c) F7
do { var c = SubtitleController(); let ok = c.setDelay(1.5, slot: .primary); check("c1", "finite delay returns true and applies", ok && c.primaryDelay == 1.5) }
do { var c = SubtitleController(); c.setDelay(2, slot: .secondary); let r = [c.setDelay(.nan, slot: .secondary), c.setDelay(.infinity, slot: .secondary), c.setDelay(-.infinity, slot: .secondary)]
    check("c2", "NaN, +inf, -inf return false and leave delay 2", r == [false, false, false] && c.secondaryDelay == 2) }
do { var c = SubtitleController(); c.setDelay(3, slot: .primary); check("c3", "discardable: call without using the result compiles and applies", c.primaryDelay == 3) }
do { var c = SubtitleController(); let r = c.setDelay(0, slot: .primary); check("c4", "zero is finite: true", r) }
#else
print("SKIP c1-c4 (before the patch setDelay returns Void: these checks do not compile; this is the old API, not a pass)")
#endif
do { var c = SubtitleController(); c.selectPrimary(T([C(1, 1, 3)])); c.setDelay(1, slot: .primary); check("c5", "delay still shifts the cue timeline (cue 1-3 at t 2.5 with delay 1)", c.activeCue(at: 2.5, slot: .primary)?.index == 1 && c.activeCue(at: 0.5, slot: .primary) == nil) }
// contentID invariance table
let tr: [SubtitleTrack.Track] = [T([]), T([C(1, 1, 2)]), T([C(1, 1, 2)], px: 1920, py: 1080), T([C(1, 1, 2)], px: 0, py: -5), T([C(2, .nan, 3, ["a", "b"])]), T([C(1, 0, .infinity)], px: nil, py: 1080)]
for (i, t) in tr.enumerated() { print("CID \(i) \(String(cid(t), radix: 16))") }
print("TOTAL FAIL \(fails)"); exit(Int32(fails))
