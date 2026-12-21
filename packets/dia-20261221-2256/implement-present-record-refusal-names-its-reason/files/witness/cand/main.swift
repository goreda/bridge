// The witness for implement-present-record-refusal-names-its-reason: it compiles the query region it is given
// (line 437 to the end of the carried file) against the frame-identity stub and prints one PASS/FAIL line per check.
import Foundation

let identity = PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 7, surfaceRevision: 3)
let other = PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 8, surfaceRevision: 3)

func rec(_ id: PhotonExportFrameIdentity, _ n: Int64?, _ d: Int64?, submitted: Bool = true, completed: Bool = true,
         callbackOK: Bool = true, errored: Bool = false) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: id, ptsNum: n, ptsDen: d, submitted: submitted, completed: completed,
                               callbackOK: callbackOK, errored: errored)
}

struct Case { let name: String; let records: [PhotonPresentedFrameRecord]; let ptsUs: Int64; let reason: PhotonPresentedRecordRefusal }

let cases: [Case] = [
    Case(name: "noRecord", records: [], ptsUs: 1_000_000, reason: .noRecord),
    Case(name: "ptsUnrecorded", records: [rec(identity, nil, 1)], ptsUs: 1_000_000, reason: .ptsUnrecorded),
    Case(name: "conflictingPts", records: [rec(identity, 1, 2), rec(identity, 3, 4)], ptsUs: 500_000, reason: .conflictingPts),
    Case(name: "noCompletedRecord", records: [rec(identity, 1, 1, completed: false)], ptsUs: 1_000_000, reason: .noCompletedRecord),
    Case(name: "ptsOverflow", records: [rec(identity, Int64.max, 1)], ptsUs: 1_000_000, reason: .ptsOverflow),
    Case(name: "ptsMismatch", records: [rec(identity, 1, 1)], ptsUs: 2_000_000, reason: .ptsMismatch),
]
let accept = [rec(identity, 1, 1)]
var fails = 0
func line(_ name: String, _ ok: Bool, _ detail: String) {
    if !ok { fails += 1 }
    print("\(ok ? "PASS" : "FAIL") \(name) \(detail)")
}

var wrong: [String] = []
for c in cases {
    let v = PhotonPresentedRecordQuery.verdict(records: c.records, identity: identity, ptsUs: c.ptsUs)
    if v != .refused(c.reason) { wrong.append("\(c.name)=\(v)") }
}
line("adds-refusal-names-its-reason", wrong.isEmpty,
     wrong.isEmpty ? "six refusals, six named reasons" : "wrong reason: \(wrong.joined(separator: ","))")

let va = PhotonPresentedRecordQuery.verdict(records: accept, identity: identity, ptsUs: 1_000_000)
line("adds-accept-is-confirmed", va == .confirmed, "accept verdict \(va)")

let ct = PhotonPresentedRecordQuery.confirm(records: accept, identity: identity, ptsUs: 1_000_000)
line("keeps-confirm-true-on-accept", ct, "confirm(accept)=\(ct)")

var trueOn: [String] = []
for c in cases {
    if PhotonPresentedRecordQuery.confirm(records: c.records, identity: identity, ptsUs: c.ptsUs) { trueOn.append(c.name) }
}
line("keeps-confirm-false-on-every-refusal", trueOn.isEmpty,
     trueOn.isEmpty ? "all six false" : "true on \(trueOn.joined(separator: ","))")

let cross = PhotonPresentedRecordQuery.confirm(records: [rec(other, 1, 1)], identity: identity, ptsUs: 1_000_000)
line("keeps-other-identity-does-not-confirm", cross == false, "confirm(cross)=\(cross)")

exit(fails == 0 ? 0 : 1)
