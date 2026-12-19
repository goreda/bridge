import Foundation
var failures: [String] = []
func check(_ n: String, _ ok: Bool) { if !ok { failures.append(n) } }
func id(_ seq: UInt64, sess: String = "S", gen: UInt64 = 3, rev: UInt64 = 7) -> PhotonExportFrameIdentity {
    PhotonExportFrameIdentity(sessionID: sess, sessionGeneration: gen, sequence: seq, surfaceRevision: rev)
}
func rec(_ seq: UInt64, _ n: Int64?, _ d: Int64? = 1000, sess: String = "S", gen: UInt64 = 3, ok: Bool = true, submitted: Bool = true, completed: Bool = true, cb: Bool = true, err: Bool = false) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: id(seq, sess: sess, gen: gen), ptsNum: n, ptsDen: d, submitted: submitted, completed: completed, callbackOK: cb, errored: err)
}
func tgt(_ ord: Int, _ n: Int64, _ d: Int64 = 1000, run: String = "r1", epoch: Int64 = 4) -> ExportPresentTarget {
    ExportPresentTarget(runId: run, exportEpoch: epoch, wireOrdinal: ord, ptsNum: n, ptsDen: d)
}
func book(floor: UInt64 = 10) -> ExportPresentReceiptBook { ExportPresentReceiptBook(runId: "r1", exportEpoch: 4, sessionID: "S", sessionGeneration: 3, floorSequence: floor) }
func fail(_ r: Result<ExportPresentReceipt, ExportPresentRefusal>) -> ExportPresentRefusal? { if case .failure(let e) = r { return e }; return nil }
func ok(_ r: Result<ExportPresentReceipt, ExportPresentRefusal>) -> ExportPresentReceipt? { if case .success(let v) = r { return v }; return nil }

do { // success binds the renderer's real identity, equal rational compared cross-multiplied
    let b = book()
    let r = ok(b.receipt(for: tgt(1, 1, 2), records: [rec(11, 2, 4)]))
    check("ok.identity", r?.identity == id(11) && r?.wireOrdinal == 1 && r?.runId == "r1" && r?.exportEpoch == 4)
    check("ok.recordRational", r?.ptsNum == 2 && r?.ptsDen == 4)
}
do { // refusals leave the book usable; each is typed
    let b = book()
    check("den0", fail(b.receipt(for: tgt(1, 1, 0), records: [rec(11, 1)])) == .targetInvalid)
    check("foreign.run", fail(b.receipt(for: tgt(1, 1, run: "r2"), records: [rec(11, 1)])) == .foreignRun)
    check("foreign.epoch", fail(b.receipt(for: tgt(1, 1, epoch: 5), records: [rec(11, 1)])) == .foreignRun)
    check("ordinal.skipped", fail(b.receipt(for: tgt(2, 1), records: [rec(11, 1)])) == .ordinalSkipped(expected: 1))
    check("ordinal.zero", fail(b.receipt(for: tgt(0, 1), records: [rec(11, 1)])) == .ordinalReused(0))
    check("none", fail(b.receipt(for: tgt(1, 1), records: [])) == .noPresentedFrame)
    check("belowFloor", fail(b.receipt(for: tgt(1, 1), records: [rec(10, 1), rec(3, 1)])) == .noPresentedFrame)
    check("wrongSession", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, sess: "X")])) == .wrongSession)
    check("wrongGeneration", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, gen: 2)])) == .wrongSession)
    check("ptsMismatch", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 2), rec(12, 3)])) == .ptsMismatch(newestSequence: 12))
    check("ptsNil", fail(b.receipt(for: tgt(1, 1), records: [rec(11, nil, nil)])) == .ptsMismatch(newestSequence: 11))
    check("ptsDenZero", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, 0)])) == .ptsMismatch(newestSequence: 11))
    check("overflow", fail(b.receipt(for: tgt(1, Int64.max, 2), records: [rec(11, Int64.max, 3)])) == .ptsNotComparable)
    check("ambiguous", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1), rec(12, 1)])) == .ambiguous)
    check("notCompleted.submitted", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, submitted: false)])) == .notCompletedOK(id(11)))
    check("notCompleted.completed", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, completed: false)])) == .notCompletedOK(id(11)))
    check("notCompleted.callback", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, cb: false)])) == .notCompletedOK(id(11)))
    check("notCompleted.errored", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1, err: true)])) == .notCompletedOK(id(11)))
    check("conflict", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1), rec(11, 2)])) == .recordConflict(id(11)))
    // none of the refusals advanced the book: the same ordinal still resolves
    check("retry.afterRefusals", ok(b.receipt(for: tgt(1, 1), records: [rec(11, 1)]))?.identity == id(11))
}
do { // a retry with a record that completes later succeeds (refusal is not consuming)
    let b = book()
    check("late.first", fail(b.receipt(for: tgt(1, 5), records: [rec(11, 5, completed: false)])) == .notCompletedOK(id(11)))
    check("late.second", ok(b.receipt(for: tgt(1, 5), records: [rec(11, 5)]))?.identity == id(11))
}
do { // reuse and ordering after a success
    let b = book()
    _ = b.receipt(for: tgt(1, 1), records: [rec(11, 1)])
    check("reuse.sameIdentityNextOrdinal", fail(b.receipt(for: tgt(2, 1), records: [rec(11, 1)])) == .receiptReused(id(11)))
    check("reuse.sameOrdinal", fail(b.receipt(for: tgt(1, 1), records: [rec(11, 1)])) == .ordinalReused(1))
    check("next.needsNewer", fail(b.receipt(for: tgt(2, 2), records: [rec(11, 1)])) == .noPresentedFrame)
    check("next.ok", ok(b.receipt(for: tgt(2, 2), records: [rec(11, 1), rec(12, 2)]))?.identity == id(12))
    // an older matching record below the settled sequence is never a receipt for a later target
    check("older.neverRebinds", fail(b.receipt(for: tgt(3, 1), records: [rec(11, 1), rec(12, 2), rec(13, 9)])) == .receiptReused(id(11)))
    check("older.pastSequence", fail(b.receipt(for: tgt(3, 7), records: [rec(5, 7), rec(12, 2)])) == .noPresentedFrame)
}
do { // pts plan
    func e(_ n: Int64, _ d: Int64 = 1000) -> ExportPtsPlanEntry { ExportPtsPlanEntry(ptsNum: n, ptsDen: d) }
    func err(_ p: [ExportPtsPlanEntry]) -> ExportPtsPlanError? { do { try ExportPtsPlanContract.validate(p); return nil } catch let x as ExportPtsPlanError { return x } catch { return nil } }
    check("plan.ok", err([e(0), e(40), e(80)]) == nil && err([e(1, 3), e(1, 2)]) == nil)
    check("plan.empty", err([]) == .emptyPlan)
    check("plan.den0", err([e(0), e(1, 0)]) == .ptsInvalid(index: 1))
    check("plan.den0first", err([e(0, 0)]) == .ptsInvalid(index: 0))
    check("plan.equal", err([e(0), e(40), e(40)]) == .notStrictlyIncreasing(index: 2))
    check("plan.back", err([e(1, 2), e(1, 3)]) == .notStrictlyIncreasing(index: 1))
    check("plan.overflowWrap", err([e(4_611_686_018_427_387_904, 1), e(1, 4)]) == .notStrictlyIncreasing(index: 1))
}
do { // wire timeline
    func tl(_ c: ExportFilmClock, _ n: Int64, _ d: Int64, lead: Int64 = 0, step: Int64 = 1_000_000) -> Result<ExportWireTimeline, ExportWireTimingError> {
        Result { try ExportWireTimeline(clock: c, anchorPtsNum: n, anchorPtsDen: d, resetLeadUs: lead, maxStepUs: step) }.mapError { $0 as! ExportWireTimingError }
    }
    func te(_ r: Result<ExportWireTimeline, ExportWireTimingError>) -> ExportWireTimingError? { if case .failure(let e) = r { return e }; return nil }
    func tv(_ r: Result<ExportWireTimeline, ExportWireTimingError>) -> ExportWireTimeline? { if case .success(let v) = r { return v }; return nil }
    let a = tv(tl(.absolute, 3, 2))   // 1.5 s
    check("abs.legs", a?.originUs == 0 && a?.resetPtsUs == 1_500_000 && a?.resetTiming.ptsUs == 1_500_000 && a?.resetTiming.originUs == 0)
    let r = tv(tl(.rebasedToStart(num: 1_400_000, den: 1_000_000), 1_400_040, 1_000_000))   // start 1.4 s, first frame at +40 ms
    check("rebased.origin", r?.originUs == 1_400_000 && r?.resetPtsUs == 1_400_040)
    check("rebased.request", (try? r!.requestTiming(ptsNum: 1_400_080, ptsDen: 1_000_000))?.ptsUs == 1_400_080 && (try? r!.requestTiming(ptsNum: 1_400_080, ptsDen: 1_000_000))?.originUs == 1_400_000)
    let n = tv(tl(.rebasedToStart(num: -1, den: 10), -1, 10))   // negative start -0.1 s, first at -0.1 s
    check("negative.origin", n?.originUs == -100_000 && n?.resetPtsUs == -100_000)
    check("negative.request", (try? n!.requestTiming(ptsNum: -1, ptsDen: 20))?.ptsUs == -50_000)
    check("lead", tv(tl(.absolute, 2, 1, lead: 250_000))?.resetPtsUs == 1_750_000)
    check("lead.neg", te(tl(.absolute, 2, 1, lead: -1)) == .leadOutOfBounds)
    check("lead.over", te(tl(.absolute, 2, 1, lead: 1_000_001)) == .leadOutOfBounds)
    check("lead.max", tv(tl(.absolute, 2, 1, lead: 1_000_000))?.resetPtsUs == 1_000_000)
    check("step.zeroMax", te(tl(.absolute, 2, 1, step: 0)) == .leadOutOfBounds)
    check("notWhole", te(tl(.absolute, 1, 3)) == .notWholeMicroseconds)
    check("notWhole.origin", te(tl(.rebasedToStart(num: 1, den: 3), 1, 1)) == .notWholeMicroseconds)
    check("den0", te(tl(.absolute, 1, 0)) == .denominatorInvalid)
    check("den0.origin", te(tl(.rebasedToStart(num: 1, den: 0), 1, 1)) == .denominatorInvalid)
    check("safe.first", te(tl(.absolute, 9_007_199_254_740_992, 1_000_000)) == .outOfSafeRange)
    check("safe.mulOverflow", te(tl(.absolute, Int64.max, 1)) == .outOfSafeRange)
    check("micros.reducedNoOverflow", tv(tl(.absolute, 8_000_000_000_000_000_000, 8_000_000_000_000))?.resetPtsUs == 1_000_000_000_000)
    check("micros.tb90000", tv(tl(.absolute, 90_000, 90_000))?.resetPtsUs == 1_000_000 && te(tl(.absolute, 1, 90_000)) == .notWholeMicroseconds && tv(tl(.absolute, 9, 90_000))?.resetPtsUs == 100)
    check("safe.rel", te(tl(.rebasedToStart(num: -9_007_199_254_740_991, den: 1_000_000), 9_007_199_254_740_991, 1_000_000)) == .outOfSafeRange)
    check("rel.requestOverflowsSafe", {
        let t3 = tv(tl(.rebasedToStart(num: -9_007_199_254_740_991, den: 1_000_000), 0, 1))!
        do { _ = try t3.requestTiming(ptsNum: 9_007_199_254_740_991, ptsDen: 1_000_000); return false } catch let x as ExportWireTimingError { return x == .outOfSafeRange } catch { return false } }())
    check("safe.atBound", tv(tl(.absolute, 9_007_199_254_740_991, 1_000_000)) != nil)
    let t = tv(tl(.absolute, 0, 1))!
    func ve(_ p: [ExportPtsPlanEntry]) -> ExportWireTimingError? { do { try t.validate(plan: p); return nil } catch let x as ExportWireTimingError { return x } catch { return nil } }
    func e(_ n: Int64, _ d: Int64 = 1000) -> ExportPtsPlanEntry { ExportPtsPlanEntry(ptsNum: n, ptsDen: d) }
    check("steps.ok", ve([e(0), e(40), e(1040)]) == nil)
    check("steps.exactMax", ve([e(1000)]) == nil)
    check("steps.overMax", ve([e(0), e(1001, 1000)]) == .stepOutOfBounds(index: 1) || ve([e(0), e(1001)]) == .stepOutOfBounds(index: 1))
    check("steps.firstAhead", ve([e(1001)]) == .stepOutOfBounds(index: 0))
    check("steps.backward", ve([e(40), e(30)]) == .stepOutOfBounds(index: 1))
    check("steps.firstBehind", { let t2 = tv(tl(.absolute, 5, 1, lead: 0))!; do { try t2.validate(plan: [e(4000)]); return false } catch let x as ExportWireTimingError { return x == .stepOutOfBounds(index: 0) } catch { return false } }())
    check("steps.notWhole", ve([e(1, 3)]) == .notWholeMicroseconds)
}
print(failures.isEmpty ? "PASS" : "FAIL " + failures.joined(separator: ","))
exit(failures.isEmpty ? 0 : 1)
