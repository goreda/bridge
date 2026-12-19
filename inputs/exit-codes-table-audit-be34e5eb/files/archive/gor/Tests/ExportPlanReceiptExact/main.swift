import Foundation
var failures: [String] = []
func check(_ n: String, _ ok: Bool) { if !ok { failures.append(n) } }
let S = "sess", G: UInt64 = 3
func ident(_ seq: UInt64) -> PhotonExportFrameIdentity { PhotonExportFrameIdentity(sessionID: S, sessionGeneration: G, sequence: seq, surfaceRevision: 1) }
/// What the renderer table holds for a presented frame: RecordedPTS-shaped, UNREDUCED (num = ticks, den = time_base.den).
func record(_ seq: UInt64, ticks: Int64, den: Int64) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: ident(seq), ptsNum: ticks, ptsDen: den, submitted: true, completed: true, callbackOK: true, errored: false) }
/// Present every tick in order (as the player would), then take each plan entry's receipt exactly as the lease would: one target per ordinal against the whole table.
func runAll(plan: [ExportPtsPlanEntry], presentedTicks: [Int64], den: Int64, floor: UInt64 = 5) -> (ok: Int, refusals: [ExportPresentRefusal], receipts: [ExportPresentReceipt]) {
    var table: [PhotonPresentedFrameRecord] = []
    var seq = floor
    let book = ExportPresentReceiptBook(runId: "run", exportEpoch: 1, sessionID: S, sessionGeneration: G, floorSequence: floor)
    var refusals: [ExportPresentRefusal] = [], receipts: [ExportPresentReceipt] = []
    for (i, t) in presentedTicks.enumerated() {
        seq += 1; table.append(record(seq, ticks: t, den: den))
        guard i < plan.count else { continue }
        let e = plan[i]
        switch book.receipt(for: ExportPresentTarget(runId: "run", exportEpoch: 1, wireOrdinal: i + 1, ptsNum: e.ptsNum, ptsDen: e.ptsDen), records: table) {
        case .success(let r): receipts.append(r)
        case .failure(let f): refusals.append(f); return (receipts.count, refusals, receipts)
        }
    }
    return (receipts.count, refusals, receipts)
}
do { // mpegts shape: tb 1/90000, start 252000 (2.8 s), 25 fps
    let ticks: [Int64] = (0..<10).map { 252_000 + Int64($0) * 3_600 }
    let p = try! ExportSourcePtsPlan(sortedPts: ticks, tbNum: 1, tbDen: 90_000, startTicks: 252_000)
    check("ts.reduced", p.entries[0].ptsNum == 14 && p.entries[0].ptsDen == 5)          // the plan is reduced
    let r = runAll(plan: p.entries, presentedTicks: ticks, den: 90_000)
    check("ts.allReceipts", r.ok == 10 && r.refusals.isEmpty)
    check("ts.recordUnreduced", r.receipts[0].ptsNum == 252_000 && r.receipts[0].ptsDen == 90_000)   // receipt carries the RECORD's rational
    check("ts.identities", r.receipts.map { $0.identity.sequence } == Array(6...15))
    check("ts.ordinals", r.receipts.map { $0.wireOrdinal } == Array(1...10))
    let tl = try! p.wireTimeline(clock: .rebasedToStart(num: 14, den: 5))
    check("ts.timelineValidates", (try? tl.validate(plan: p.entries)) != nil)
}
do { // one tick off: never accepted
    let ticks: [Int64] = [252_000, 255_600, 259_200]
    let p = try! ExportSourcePtsPlan(sortedPts: ticks, tbNum: 1, tbDen: 90_000)
    let r = runAll(plan: p.entries, presentedTicks: [252_000, 255_601, 259_200], den: 90_000)
    check("tickOff.refused", r.ok == 1 && r.refusals.count == 1)
    if let f = r.refusals.first, case .ptsMismatch = f { } else { check("tickOff.reason", false) }
}
do { // mp4 edit-list shape: packets include pre-roll < 0, presented frames start at 0 (real m_cut.mp4 / g_edit.mp4 pattern), tb 1/12800
    let packets: [Int64] = [-1_280, -768, -256, 0, 512, 1_024, 1_536]
    let presented: [Int64] = [0, 512, 1_024, 1_536]
    let filtered = try! ExportSourcePtsPlan(sortedPts: packets, tbNum: 1, tbDen: 12_800, startTicks: 0)
    let a = runAll(plan: filtered.entries, presentedTicks: presented, den: 12_800)
    check("edit.filtered.ok", a.ok == 4 && a.refusals.isEmpty)
    let raw = try! ExportSourcePtsPlan(sortedPts: packets, tbNum: 1, tbDen: 12_800)
    let b = runAll(plan: raw.entries, presentedTicks: presented, den: 12_800)
    check("edit.raw.refused", b.ok == 0 && b.refusals.count == 1)                          // the unfiltered plan names a frame that is never presented
    if let f = b.refusals.first, case .ptsMismatch = f { } else { check("edit.raw.reason", false) }
    check("edit.anchor", filtered.anchor.num == 0 && raw.anchor.num == -1)
}
do { // time base with num != 1: refused at plan time, before any present
    var refused = false
    do { _ = try ExportSourcePtsPlan(sortedPts: [2, 3, 5], tbNum: 1001, tbDen: 30_000) } catch let e as ExportSourcePtsPlanError { refused = e == .timeBaseNumeratorNotOne } catch {}
    check("num1001.refused", refused)
}
do { // 1/30000 stream (29.97): plan reduced (1001/30000 stays reduced), record unreduced identical
    let ticks: [Int64] = [0, 1_001, 2_002, 3_003]
    let p = try! ExportSourcePtsPlan(sortedPts: ticks, tbNum: 1, tbDen: 30_000)
    check("ntsc.entry1", p.entries[1].ptsNum == 1_001 && p.entries[1].ptsDen == 30_000)
    let r = runAll(plan: p.entries, presentedTicks: ticks, den: 30_000)
    check("ntsc.all", r.ok == 4)
}
do { // record in a different (unreduced, larger) time base than the plan's still matches exactly (24000 vs 30000 never equal; 90000 vs 1/25 equal)
    let p = try! ExportSourcePtsPlan(sortedPts: [0, 1, 2], tbNum: 1, tbDen: 25)
    let r = runAll(plan: p.entries, presentedTicks: [0, 3_600, 7_200], den: 90_000)
    check("rebase.den.equal", r.ok == 3)
    let r2 = runAll(plan: p.entries, presentedTicks: [0, 3_600, 7_201], den: 90_000)
    check("rebase.den.off", r2.ok == 2 && r2.refusals.count == 1)
}
do { // a present from BEFORE the reset (sequence <= floor) with the same pts is never this run's frame
    let p = try! ExportSourcePtsPlan(sortedPts: [0, 3_600], tbNum: 1, tbDen: 90_000)
    let book = ExportPresentReceiptBook(runId: "run", exportEpoch: 1, sessionID: S, sessionGeneration: G, floorSequence: 5)
    let t = ExportPresentTarget(runId: "run", exportEpoch: 1, wireOrdinal: 1, ptsNum: p.entries[0].ptsNum, ptsDen: p.entries[0].ptsDen)
    var reason = "none"
    switch book.receipt(for: t, records: [record(3, ticks: 0, den: 90_000)]) { case .failure(.noPresentedFrame): reason = "noPresentedFrame"; case .failure: reason = "other"; case .success: reason = "success" }
    check("stale.floor", reason == "noPresentedFrame")
}
print(failures.isEmpty ? "PASS" : "FAIL " + failures.joined(separator: ","))
exit(failures.isEmpty ? 0 : 1)
