import Foundation
var failures: [String] = []
func check(_ n: String, _ ok: Bool) { if !ok { failures.append(n) } }
func perr(_ p: [Int64], _ n: Int = 1, _ d: Int = 90_000) -> ExportSourcePtsPlanError? { do { _ = try ExportSourcePtsPlan(sortedPts: p, tbNum: n, tbDen: d); return nil } catch let e as ExportSourcePtsPlanError { return e } catch { return nil } }
func perrEnd(_ p: [Int64], _ end: Int64?, _ n: Int = 1, _ d: Int = 90_000) -> ExportSourcePtsPlanError? { do { _ = try ExportSourcePtsPlan(sortedPts: p, tbNum: n, tbDen: d, sourceEndTicks: end); return nil } catch let e as ExportSourcePtsPlanError { return e } catch { return nil } }
do { // real-shaped lists: mpegts 1/90000 start 2.8 s at 25 fps (3600 ticks)
    let p = try! ExportSourcePtsPlan(sortedPts: [252_000, 255_600, 259_200], tbNum: 1, tbDen: 90_000)
    check("ts.first", p.anchor.num == 14 && p.anchor.den == 5)                               // 2.8 s reduced
    check("ts.entries", p.entries.count == 3 && p.entries[1].ptsNum == 71 && p.entries[1].ptsDen == 25)   // 2.84 s
    check("ts.duration", p.entries[0].durationNum == 1 && p.entries[0].durationDen == 25 && p.entries[2].durationNum == nil && p.entries[2].durationDen == nil)
    try! ExportPtsPlanContract.validate(p.entries)
    let tl = try! p.wireTimeline(clock: .rebasedToStart(num: 14, den: 5))
    check("ts.timeline", tl.originUs == 2_800_000 && tl.resetTiming.ptsUs == 2_800_000)
    check("ts.stepsOK", (try? tl.validate(plan: p.entries)) != nil)
    let a = try! p.wireTimeline(clock: .absolute)
    check("abs.timeline", a.originUs == 0 && a.resetTiming.ptsUs == 2_800_000)
}
do { // mp4 1/12800, negative start, B-frame reorder already sorted by the C call
    let p = try! ExportSourcePtsPlan(sortedPts: [-1_280, 0, 512, 1_024], tbNum: 1, tbDen: 12_800)
    check("neg.first", p.anchor.num == -1 && p.anchor.den == 10)
    check("neg.second", p.entries[1].ptsNum == 0 && p.entries[1].ptsDen == 1)
    check("neg.third", p.entries[2].ptsNum == 1 && p.entries[2].ptsDen == 25)
    let tl = try! p.wireTimeline(clock: .absolute)
    check("neg.reset", tl.resetTiming.ptsUs == -100_000)
}
do { // edit-list file (shape of real m_cut.mp4 / g_edit.mp4: negative pre-roll packets, start_pts 0)
    let all: [Int64] = [-1_280, -768, -256, 0, 512, 1_024]
    let f = try! ExportSourcePtsPlan(sortedPts: all, tbNum: 1, tbDen: 12_800, startTicks: 0)
    check("edit.dropsPreroll", f.entries.count == 3 && f.anchor.num == 0 && f.entries[0].ptsNum == 0)
    let u = try! ExportSourcePtsPlan(sortedPts: all, tbNum: 1, tbDen: 12_800)
    check("edit.unfilteredKeeps", u.entries.count == 6 && u.anchor.num == -1)
    let eq = try! ExportSourcePtsPlan(sortedPts: all, tbNum: 1, tbDen: 12_800, startTicks: -256)
    check("edit.startInclusive", eq.entries.count == 4 && eq.entries[0].ptsNum == -1)
    var empty = false; do { _ = try ExportSourcePtsPlan(sortedPts: all, tbNum: 1, tbDen: 12_800, startTicks: 99_999) } catch let e as ExportSourcePtsPlanError { empty = e == .emptyList } catch {}
    check("edit.allDropped", empty)
    check("edit.dur", f.entries[0].durationNum == 1 && f.entries[0].durationDen == 25)
}
do { // refusals
    check("empty", perr([]) == .emptyList)
    check("tb.num0", perr([1], 0, 90_000) == .timeBaseInvalid)
    check("tb.den0", perr([1], 1, 0) == .timeBaseInvalid)
    check("tb.num2", perr([1], 2, 90_000) == .timeBaseNumeratorNotOne)
    check("tb.num1001", perr([1], 1001, 30_000) == .timeBaseNumeratorNotOne)
    check("tb.neg", perr([1], -1, 90_000) == .timeBaseInvalid)
    check("dup", perr([0, 3600, 3600]) == .notStrictlyIncreasing(index: 2))
    check("unsorted", perr([0, 3600, 100]) == .notStrictlyIncreasing(index: 2))
    check("overflow.pts1", perr([Int64.max], 1, 90_000) == nil)
    check("overflow.min", perr([Int64.min], 1, 90_000) == .ptsOverflow(index: 0))
    check("overflow.span", perr([Int64.min + 1, Int64.max], 1, 90_000) == .ptsOverflow(index: 0))
    check("single", (try? ExportSourcePtsPlan(sortedPts: [7], tbNum: 1, tbDen: 1_000))?.entries.count == 1)
}
do { // the LAST frame's duration from the stream's own end evidence (max packet pts+duration of the same read): mpegts 1/90000, end 262800
    let p = try! ExportSourcePtsPlan(sortedPts: [252_000, 255_600, 259_200], tbNum: 1, tbDen: 90_000, sourceEndTicks: 262_800)
    check("end.lastDuration", p.entries[2].durationNum == 1 && p.entries[2].durationDen == 25)   // (262800-259200)/90000 = 1/25 s, exact and reduced
    check("end.middleKept", p.entries[0].durationNum == 1 && p.entries[0].durationDen == 25)
    try! ExportPtsPlanContract.validate(p.entries)
    let tl = try! p.wireTimeline(clock: .rebasedToStart(num: 14, den: 5))
    check("end.stepsOK", (try? tl.validate(plan: p.entries)) != nil)
    // mp4 1/12800 edit-list shape: the pre-roll filter runs first, the end still names the last PRESENTED frame's duration
    let f = try! ExportSourcePtsPlan(sortedPts: [-1_280, -768, -256, 0, 512, 1_024], tbNum: 1, tbDen: 12_800, startTicks: 0, sourceEndTicks: 1_536)
    check("end.editList", f.entries.count == 3 && f.entries[2].durationNum == 1 && f.entries[2].durationDen == 25)   // (1536-1024)/12800 = 1/25
    // a single-frame film gets its duration from the end alone
    let s = try! ExportSourcePtsPlan(sortedPts: [0], tbNum: 1, tbDen: 1_000, sourceEndTicks: 40)
    check("end.single", s.entries[0].durationNum == 1 && s.entries[0].durationDen == 25)
    // no end evidence: the last entry stays duration-free, as before
    let n = try! ExportSourcePtsPlan(sortedPts: [252_000, 255_600, 259_200], tbNum: 1, tbDen: 90_000)
    check("end.noneKeptNil", n.entries[2].durationNum == nil && n.entries[2].durationDen == nil)
    // refusals: the end must lie past the last presented pts, and the subtraction must not wrap
    check("end.atLastPts", perrEnd([0, 3600], 3_600) == .sourceEndNotAfterLastPts)
    check("end.beforeLastPts", perrEnd([0, 3600], 100) == .sourceEndNotAfterLastPts)
    check("end.wraps", perrEnd([Int64.min + 1], Int64.max) == .sourceEndNotAfterLastPts)
}
do { // a first pts more than 1 s past the anchor-independent plan still validates against its own anchor; a gap > 1 s is a typed step refusal
    let p = try! ExportSourcePtsPlan(sortedPts: [0, 90_000, 270_000], tbNum: 1, tbDen: 90_000)   // 1 s then 2 s gap
    let tl = try! p.wireTimeline(clock: .absolute)
    var bad = false; do { try tl.validate(plan: p.entries) } catch let e as ExportWireTimingError { bad = e == .stepOutOfBounds(index: 2) } catch {}
    check("gap.refused", bad)
}
print(failures.isEmpty ? "PASS" : "FAIL " + failures.joined(separator: ","))
exit(failures.isEmpty ? 0 : 1)
