// original-pts-carry-tests: R9 recorded-PTS carry checks (Linux-portable seam).
// The RecordedPTS gate carries the decoder's ORIGINAL pts ticks + time_base.den exactly (num != 1 /
// den <= 0 / missing pts DECLINED, never rescaled); the PreparedVideoFrameSource remap carries the record
// exactly and a nil record is NEVER inherited from a previously recorded frame; NativeFrameProvenance.admits
// rejects session/pts mismatch (a stale frame is not admitted under another origin). The presenter-side
// mint/copy points (MetalPresenter nextIdentity, SurfaceContract.withSurfaceRevision) are macOS-only
// targets: they consume this same carried record and are parse-verified only - native compile NOT_RUN here.
import Foundation
import GorAVCore
import GorAVPlaybackCore

var pass = 0, fail = 0
func check(_ cond: Bool, _ name: String) {
    if cond { pass += 1; print("PASS \(name)") } else { fail += 1; print("FAIL \(name)") }
}

final class FakeSource: FrameSource, @unchecked Sendable {
    var events: [SourceEvent]
    init(_ events: [SourceEvent]) { self.events = events }
    func nextEvent() async -> SourceEvent {
        events.isEmpty ? .ended(.endOfStream) : events.removeFirst()
    }
}

func frame(pts: Double, ticks: Int64?, den: Int64?) -> SourceFrame {
    SourceFrame(ptsSeconds: pts, durationSeconds: 0.04, digest: "d",
                originalPtsNum: ticks, originalPtsDen: den)
}

// Gate: recorded ticks/time_base carry EXACTLY; num != 1 or den <= 0 or missing pts is declined.
let ok = RecordedPTS(ticks: 25_600, timeBaseNum: 1, timeBaseDen: 12_800)
check(ok?.num == 25_600 && ok?.den == 12_800, "gate.exactCarry")
check(RecordedPTS(ticks: 25_600, timeBaseNum: 2, timeBaseDen: 12_800) == nil, "gate.numNotOneDeclined")
check(RecordedPTS(ticks: 25_600, timeBaseNum: 1, timeBaseDen: 0) == nil, "gate.denNotPositiveDeclined")
check(RecordedPTS(ticks: nil, timeBaseNum: 1, timeBaseDen: 12_800) == nil, "gate.missingTicksDeclined")

// Remap: the record carries exactly through the ptsSeconds remap, and a nil record is never inherited.
let first = frame(pts: 1.0, ticks: 12_800, den: 12_800)
let second = frame(pts: 1.04, ticks: nil, den: nil)
let third = frame(pts: 1.08, ticks: 13_312, den: 12_800)
let source = PreparedVideoFrameSource(source: FakeSource([.frame(second), .frame(third)]),
                                      first: first, sourceStart: 1.0, filmStart: 5.0)
await {
    guard case .frame(let f1) = await source.nextEvent() else { check(false, "remap.first"); return }
    check(abs(f1.ptsSeconds - 5.0) < 1e-9, "remap.ptsShifted")
    check(f1.originalPtsNum == 12_800 && f1.originalPtsDen == 12_800, "remap.recordExact")
    guard case .frame(let f2) = await source.nextEvent() else { check(false, "remap.second"); return }
    check(f2.originalPtsNum == nil && f2.originalPtsDen == nil, "remap.nilNeverInherited")
    guard case .frame(let f3) = await source.nextEvent() else { check(false, "remap.third"); return }
    check(f3.originalPtsNum == 13_312 && f3.originalPtsDen == 12_800, "remap.laterRecordExact")
}()

// Provenance admission guard: a stale/session-mismatched frame is not admitted under another origin.
let origin = SourceSession(session: 7, revision: 1)
let other = SourceSession(session: 8, revision: 1)
let prov = NativeFrameProvenance(source: origin, ptsSeconds: 2.0, durationSeconds: 0.04,
                                 originalPtsNum: 25_600, originalPtsDen: 12_800)
check(prov.admits(source: origin, ptsSeconds: 2.0, durationSeconds: 0.04), "provenance.admitsSameOrigin")
check(!prov.admits(source: other, ptsSeconds: 2.0, durationSeconds: 0.04), "provenance.rejectsOtherSession")
check(!prov.admits(source: origin, ptsSeconds: 2.04, durationSeconds: 0.04), "provenance.rejectsStalePts")
check(prov.originalPtsNum == 25_600 && prov.originalPtsDen == 12_800, "provenance.recordExact")

print("RESULT \(pass)/\(fail)")
