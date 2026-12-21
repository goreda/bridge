// The base witness: the carried file has no reason to name, so the two added checks are FAIL by construction and
// the three preservation checks are measured on the base's own boolean answer.
import Foundation

let identity = PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 7, surfaceRevision: 3)
let other = PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 8, surfaceRevision: 3)

func rec(_ id: PhotonExportFrameIdentity, _ n: Int64?, _ d: Int64?, submitted: Bool = true, completed: Bool = true,
         callbackOK: Bool = true, errored: Bool = false) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: id, ptsNum: n, ptsDen: d, submitted: submitted, completed: completed,
                               callbackOK: callbackOK, errored: errored)
}

struct Case { let name: String; let records: [PhotonPresentedFrameRecord]; let ptsUs: Int64 }

let cases: [Case] = [
    Case(name: "noRecord", records: [], ptsUs: 1_000_000),
    Case(name: "ptsUnrecorded", records: [rec(identity, nil, 1)], ptsUs: 1_000_000),
    Case(name: "conflictingPts", records: [rec(identity, 1, 2), rec(identity, 3, 4)], ptsUs: 500_000),
    Case(name: "noCompletedRecord", records: [rec(identity, 1, 1, completed: false)], ptsUs: 1_000_000),
    Case(name: "ptsOverflow", records: [rec(identity, Int64.max, 1)], ptsUs: 1_000_000),
    Case(name: "ptsMismatch", records: [rec(identity, 1, 1)], ptsUs: 2_000_000),
]
let accept = [rec(identity, 1, 1)]

print("FAIL adds-refusal-names-its-reason the carried base has no verdict to name a refusal with")
print("FAIL adds-accept-is-confirmed the carried base has no verdict API")

let ct = PhotonPresentedRecordQuery.confirm(records: accept, identity: identity, ptsUs: 1_000_000)
print("\(ct ? "PASS" : "FAIL") keeps-confirm-true-on-accept confirm(accept)=\(ct)")

var trueOn: [String] = []
for c in cases {
    if PhotonPresentedRecordQuery.confirm(records: c.records, identity: identity, ptsUs: c.ptsUs) { trueOn.append(c.name) }
}
print("\(trueOn.isEmpty ? "PASS" : "FAIL") keeps-confirm-false-on-every-refusal \(trueOn.isEmpty ? "all six false" : "true on \(trueOn.joined(separator: ","))")")

let cross = PhotonPresentedRecordQuery.confirm(records: [rec(other, 1, 1)], identity: identity, ptsUs: 1_000_000)
print("\(cross == false ? "PASS" : "FAIL") keeps-other-identity-does-not-confirm confirm(cross)=\(cross)")
