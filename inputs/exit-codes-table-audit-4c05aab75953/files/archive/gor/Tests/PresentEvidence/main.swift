import Foundation
var failures: [String] = []
func check(_ n: String, _ ok: Bool) { if !ok { failures.append(n) } }
func id(_ s: UInt64) -> PhotonExportFrameIdentity { PhotonExportFrameIdentity(sessionID: "S", sessionGeneration: 1, sequence: s, surfaceRevision: 1) }
func rec(_ s: UInt64, n: Int64 = 7, d: Int64 = 25, ok: Bool = true) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: id(s), ptsNum: n, ptsDen: d, submitted: true, completed: ok, callbackOK: ok, errored: !ok) }
func mk(records: @escaping () -> [PhotonPresentedFrameRecord]?) -> PhotonExportReadbackHandle {
    PhotonExportReadbackHandle(authorize: { _, _ in nil }, cancelAuthorization: { _ in false }, closeToken: { _ in false }, releasePending: { false }, reserveNextMint: { nil },
        readback: { _, _, _, _, _, _ in fatalError() },
        confirmPresented: { i, p in PhotonPresentedRecordQuery.confirm(records: records() ?? [], identity: i, ptsUs: p) }, presentRecords: records)
}
let def = PhotonExportReadbackHandle(authorize: { _, _ in nil }, cancelAuthorization: { _ in false }, closeToken: { _ in false }, releasePending: { false }, reserveNextMint: { nil }, readback: { _, _, _, _, _, _ in fatalError() })
check("default.nil", def.presentRecords() == nil)           // unreadable, never an empty stand-in
check("default.confirmFalse", !def.confirmPresented(id(1), 280_000))
var table: [PhotonPresentedFrameRecord]? = [rec(1), rec(2, ok: false)]
let h = mk(records: { table })
check("passthrough", h.presentRecords()! == [rec(1), rec(2, ok: false)])
check("same.table.confirm", h.confirmPresented(id(1), 280_000) && !h.confirmPresented(id(2), 280_000))
table = nil
check("unreadable.nil", h.presentRecords() == nil); check("unreadable.noConfirm", !h.confirmPresented(id(1), 280_000))
table = []
check("empty.is.empty", h.presentRecords()! == [])
// the snapshot feeds the receipt-side consumer: records of a run's session confirm, a floor entry does not
let f = PhotonPresentSessionFloor(sessionID: "S", sessionGeneration: 1, lastSequence: 0)
check("floor.value", f == PhotonPresentSessionFloor(sessionID: "S", sessionGeneration: 1, lastSequence: 0) && f != PhotonPresentSessionFloor(sessionID: "S", sessionGeneration: 2, lastSequence: 0))
print(failures.isEmpty ? "PASS" : "FAIL " + failures.joined(separator: ","))
exit(failures.isEmpty ? 0 : 1)
